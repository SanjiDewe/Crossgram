param(
  [Parameter(Mandatory = $true)]
  [string]$DllPath,
  [Parameter(Mandatory = $true)]
  [string]$DependencyDirectory,
  [switch]$RequireX64,
  [string[]]$RequiredExport = @()
)

$ErrorActionPreference = 'Stop'
$RequiredExport = @($RequiredExport | ForEach-Object { $_ -split ',' } | Where-Object { $_ })

if (-not (Test-Path -LiteralPath $DllPath -PathType Leaf)) {
  throw "TDLib DLL not found: $DllPath"
}
if (-not (Test-Path -LiteralPath $DependencyDirectory -PathType Container)) {
  throw "TDLib dependency directory not found: $DependencyDirectory"
}

function Read-UInt16LE([byte[]]$Bytes, [int]$Offset) {
  return [BitConverter]::ToUInt16($Bytes, $Offset)
}

function Read-UInt32LE([byte[]]$Bytes, [int]$Offset) {
  return [BitConverter]::ToUInt32($Bytes, $Offset)
}

function Convert-RvaToFileOffset(
  [byte[]]$Bytes,
  [int]$PeOffset,
  [int]$SectionCount,
  [int]$OptionalHeaderSize,
  [uint32]$Rva
) {
  $sectionTable = $PeOffset + 24 + $OptionalHeaderSize
  for ($i = 0; $i -lt $SectionCount; $i++) {
    $section = $sectionTable + (40 * $i)
    $virtualSize = Read-UInt32LE $Bytes ($section + 8)
    $virtualAddress = Read-UInt32LE $Bytes ($section + 12)
    $rawSize = Read-UInt32LE $Bytes ($section + 16)
    $rawPointer = Read-UInt32LE $Bytes ($section + 20)
    $rangeSize = [Math]::Max($virtualSize, $rawSize)
    if ($Rva -ge $virtualAddress -and $Rva -lt ($virtualAddress + $rangeSize)) {
      return [int]($rawPointer + ($Rva - $virtualAddress))
    }
  }
  throw "RVA 0x$($Rva.ToString('X')) is not mapped to a PE section"
}

function Read-AnsiString([byte[]]$Bytes, [int]$Offset) {
  $end = $Offset
  while ($end -lt $Bytes.Length -and $Bytes[$end] -ne 0) { $end++ }
  return [Text.Encoding]::ASCII.GetString($Bytes, $Offset, $end - $Offset)
}

$peBytes = [IO.File]::ReadAllBytes($DllPath)
if ($peBytes.Length -lt 64 -or $peBytes[0] -ne 0x4D -or $peBytes[1] -ne 0x5A) {
  throw "TDLib artifact is not a valid PE file: $DllPath"
}
$peOffset = [int](Read-UInt32LE $peBytes 0x3C)
if ($peOffset -lt 0 -or $peOffset + 24 -gt $peBytes.Length -or
    $peBytes[$peOffset] -ne 0x50 -or $peBytes[$peOffset + 1] -ne 0x45 -or
    $peBytes[$peOffset + 2] -ne 0 -or $peBytes[$peOffset + 3] -ne 0) {
  throw "TDLib artifact has an invalid PE signature: $DllPath"
}
$machine = Read-UInt16LE $peBytes ($peOffset + 4)
if ($RequireX64 -and $machine -ne 0x8664) {
  throw "TDLib artifact is not x64 (machine 0x$($machine.ToString('X4'))): $DllPath"
}

$sectionCount = Read-UInt16LE $peBytes ($peOffset + 6)
$optionalHeaderSize = Read-UInt16LE $peBytes ($peOffset + 20)
$optionalHeader = $peOffset + 24
$optionalMagic = Read-UInt16LE $peBytes $optionalHeader
if ($optionalMagic -ne 0x20B) {
  throw "TDLib artifact is not a PE32+ DLL: $DllPath"
}
$exportDirectory = $optionalHeader + 112
$exportRva = Read-UInt32LE $peBytes $exportDirectory
$exportSize = Read-UInt32LE $peBytes ($exportDirectory + 4)
if ($exportRva -eq 0 -or $exportSize -eq 0) {
  throw "TDLib artifact has no export directory: $DllPath"
}
$exportOffset = Convert-RvaToFileOffset $peBytes $peOffset $sectionCount $optionalHeaderSize $exportRva
$numberOfNames = Read-UInt32LE $peBytes ($exportOffset + 24)
$addressOfNamesRva = Read-UInt32LE $peBytes ($exportOffset + 32)
$addressOfNamesOffset = Convert-RvaToFileOffset $peBytes $peOffset $sectionCount $optionalHeaderSize $addressOfNamesRva
$exports = [Collections.Generic.HashSet[string]]::new()
for ($i = 0; $i -lt $numberOfNames; $i++) {
  $nameRva = Read-UInt32LE $peBytes ($addressOfNamesOffset + (4 * $i))
  $nameOffset = Convert-RvaToFileOffset $peBytes $peOffset $sectionCount $optionalHeaderSize $nameRva
  [void]$exports.Add((Read-AnsiString $peBytes $nameOffset))
}
foreach ($required in $RequiredExport) {
  if (-not $exports.Contains($required)) {
    throw "TDLib export is missing: $required"
  }
}

Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;

public static class SanovabaseNativeLoader {
  [DllImport("kernel32", SetLastError = true, CharSet = CharSet.Unicode)]
  public static extern bool SetDllDirectory(string lpPathName);

  [DllImport("kernel32", SetLastError = true, CharSet = CharSet.Unicode)]
  public static extern IntPtr LoadLibrary(string lpFileName);

  [DllImport("kernel32", SetLastError = true)]
  public static extern bool FreeLibrary(IntPtr hModule);

  public static string LastError() {
    return new Win32Exception(Marshal.GetLastWin32Error()).Message;
  }
}
'@

if (-not [SanovabaseNativeLoader]::SetDllDirectory($DependencyDirectory)) {
  throw "SetDllDirectory failed: $([SanovabaseNativeLoader]::LastError())"
}

$handle = [SanovabaseNativeLoader]::LoadLibrary($DllPath)
if ($handle -eq [IntPtr]::Zero) {
  throw "LoadLibrary failed for ${DllPath}: $([SanovabaseNativeLoader]::LastError())"
}

if (-not [SanovabaseNativeLoader]::FreeLibrary($handle)) {
  throw "FreeLibrary failed: $([SanovabaseNativeLoader]::LastError())"
}

[void][SanovabaseNativeLoader]::SetDllDirectory($null)
Write-Output "TDLib native loader validation passed: $DllPath"
