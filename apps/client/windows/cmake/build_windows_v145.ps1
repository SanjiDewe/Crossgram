[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)]
  [string] $BuildDirectory,

  [Parameter(Mandatory = $true)]
  [string] $TdlibDirectory,

  [string] $CallsNativeDirectory,

  [Parameter(Mandatory = $true)]
  [string] $CallsRuntimeDirectory,

  [Parameter(Mandatory = $true)]
  [string] $WindowsDllManifest,

  [switch] $BuildNativeCalls,

  [string] $CallsSourceDirectory,
  [string] $WebRtcRoot,
  [string] $RnnoiseRoot,
  [string] $ZlibRoot,
  [string] $RnnoiseLibrary,
  [string] $ZlibLibrary
)

$ErrorActionPreference = 'Stop'

function Fail([string] $Message) {
  throw "Windows v145 build validation failed: $Message"
}

function RequireFile([string] $Path, [string] $Description) {
  if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
    Fail "$Description not found: $Path"
  }
}

function Import-VsEnvironment([string] $VsDevCmd) {
  $command = 'call "' + $VsDevCmd + '" -arch=x64 -host_arch=x64 >nul && set'
  $lines = & cmd.exe /d /s /c $command
  if ($LASTEXITCODE -ne 0) {
    Fail "VsDevCmd.bat could not initialize x64 environment ($LASTEXITCODE)"
  }
  foreach ($line in $lines) {
    if ($line -match '^([^=]+)=(.*)$') {
      Set-Item -Path ("Env:{0}" -f $Matches[1]) -Value $Matches[2]
    }
  }
}

$vswhereCandidates = @(
  (Get-Command vswhere.exe -ErrorAction SilentlyContinue).Source,
  'C:\Program Files (x86)\Microsoft Visual Studio\Installer\vswhere.exe'
) | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique
$vswhereCandidates = @($vswhereCandidates)
if ($vswhereCandidates.Count -eq 0) {
  Fail 'vswhere.exe is unavailable'
}

$vswhere = $vswhereCandidates[0]
$installations = & $vswhere -products '*' -format json | ConvertFrom-Json
$vs = $installations |
  Where-Object {
    $_.installationPath -and
    (Test-Path -LiteralPath (Join-Path $_.installationPath 'Common7\Tools\VsDevCmd.bat')) -and
    (Get-ChildItem -LiteralPath (Join-Path $_.installationPath 'VC\Tools\MSVC') -Directory -ErrorAction SilentlyContinue |
      Where-Object { $_.Name -like '14.52.*' } | Select-Object -First 1)
  } |
  Select-Object -First 1
if ($null -eq $vs) {
  Fail 'Visual Studio installation containing MSVC 14.52/v145 was not found'
}

$vsDevCmd = Join-Path $vs.installationPath 'Common7\Tools\VsDevCmd.bat'
Import-VsEnvironment $vsDevCmd

$cl = (Get-Command cl.exe -ErrorAction SilentlyContinue).Source
$link = (Get-Command link.exe -ErrorAction SilentlyContinue).Source
if (-not $cl -or $cl -notlike '*14.52.*\bin\Hostx64\x64\cl.exe') {
  Fail "x64 compiler is not MSVC 14.52: $cl"
}
if (-not $link -or $link -notlike '*14.52.*\bin\Hostx64\x64\link.exe') {
  Fail "x64 linker is not MSVC 14.52: $link"
}
if ($env:VCToolsVersion -notlike '14.52.*') {
  Fail "VCToolsVersion is not 14.52: $env:VCToolsVersion"
}
if ($env:WindowsSdkDir -notlike '*Windows Kits\10\') {
  Fail "Windows SDK environment is not initialized: $env:WindowsSdkDir"
}
if ($env:UniversalCRTSdkDir -notlike '*Windows Kits\10\') {
  Fail "Universal CRT SDK environment is not initialized: $env:UniversalCRTSdkDir"
}

RequireFile (Join-Path $TdlibDirectory 'tdjson.dll') 'TDLib runtime'
RequireFile $WindowsDllManifest 'Windows native DLL hash manifest'
if ($BuildNativeCalls) {
  foreach ($input in @{
      CallsSourceDirectory = $CallsSourceDirectory
      WebRtcRoot = $WebRtcRoot
      RnnoiseRoot = $RnnoiseRoot
      ZlibRoot = $ZlibRoot
      RnnoiseLibrary = $RnnoiseLibrary
      ZlibLibrary = $ZlibLibrary
    }.GetEnumerator()) {
    if (-not $input.Value -or -not [IO.Path]::IsPathRooted($input.Value)) {
      Fail "$($input.Key) is required as an absolute path with -BuildNativeCalls"
    }
  }
  $env:SANOVABASE_BUILD_CALLS_NATIVE = '1'
  $env:SANOVABASE_CALLS_SOURCE_DIR = (Resolve-Path -LiteralPath $CallsSourceDirectory).Path
  $env:SANOVABASE_WEBRTC_ROOT = (Resolve-Path -LiteralPath $WebRtcRoot).Path
  $env:SANOVABASE_RNNOISE_ROOT = (Resolve-Path -LiteralPath $RnnoiseRoot).Path
  $env:SANOVABASE_ZLIB_ROOT = (Resolve-Path -LiteralPath $ZlibRoot).Path
  $env:SANOVABASE_RNNOISE_LIB = (Resolve-Path -LiteralPath $RnnoiseLibrary).Path
  $env:SANOVABASE_ZLIB_LIB = (Resolve-Path -LiteralPath $ZlibLibrary).Path
} else {
  RequireFile (Join-Path $CallsNativeDirectory 'tg_calls_native.dll') 'Calls native DLL'
  $env:SANOVABASE_BUILD_CALLS_NATIVE = '0'
}
foreach ($runtime in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
  RequireFile (Join-Path $CallsRuntimeDirectory $runtime) "MSVC runtime $runtime"
}

$env:SANOVABASE_TDLIB_DIR = (Resolve-Path -LiteralPath $TdlibDirectory).Path
$env:SANOVABASE_CALLS_RUNTIME_DIR = (Resolve-Path -LiteralPath $CallsRuntimeDirectory).Path
$env:SANOVABASE_WINDOWS_DLL_MANIFEST = (Resolve-Path -LiteralPath $WindowsDllManifest).Path
if (-not $BuildNativeCalls) {
  $env:SANOVABASE_CALLS_NATIVE_DIR = (Resolve-Path -LiteralPath $CallsNativeDirectory).Path
}

$buildPath = (Resolve-Path -LiteralPath $BuildDirectory).Path
$cache = Join-Path $buildPath 'CMakeCache.txt'
RequireFile $cache 'configured CMake build tree'
$cacheText = Get-Content -LiteralPath $cache -Raw
if ($cacheText -notmatch 'CMAKE_GENERATOR:INTERNAL=Ninja') {
  Fail 'build tree is not the verified Ninja generator'
}
if ($cacheText -notmatch 'CMAKE_CXX_COMPILER:[^=]+=.*14\.52\..*Hostx64') {
  Fail 'CMake cache does not select the MSVC 14.52 x64 compiler'
}

if ($BuildNativeCalls) {
  $cmakeMatch = Select-String -InputObject $cacheText -Pattern '(?m)^CMAKE_COMMAND:INTERNAL=(.+)$'
  if (-not $cmakeMatch) { Fail 'CMake executable was not recorded in the build cache' }
  $cmake = $cmakeMatch.Matches[0].Groups[1].Value.Trim()
  if (-not (Test-Path -LiteralPath $cmake)) { Fail "CMake executable not found: $cmake" }
  & $cmake -S (Join-Path $PSScriptRoot '..') -B $buildPath -G Ninja -DCMAKE_BUILD_TYPE=Release
  if ($LASTEXITCODE -ne 0) { Fail "CMake reconfiguration failed with exit code $LASTEXITCODE" }
}

$ninjaCandidates = @(
  (Get-Command ninja.exe -ErrorAction SilentlyContinue).Source,
  $installations | ForEach-Object {
    if ($_.installationPath) {
      Join-Path $_.installationPath 'Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja\ninja.exe'
    }
  }
) | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
$ninja = $ninjaCandidates | Select-Object -First 1
if (-not $ninja) {
  Fail 'ninja.exe is not available in the v145 developer environment'
}

Write-Host "Visual Studio: $($vs.installationPath)"
Write-Host "Compiler: $cl"
Write-Host "Linker: $link"
Write-Host "VCToolsVersion: $env:VCToolsVersion"
Write-Host "Windows SDK: $env:WindowsSdkDir"
Write-Host "Build directory: $buildPath"

& $ninja -C $buildPath
if ($LASTEXITCODE -ne 0) {
  Fail "Ninja build failed with exit code $LASTEXITCODE"
}

$bundle = Join-Path $buildPath 'runner'
RequireFile (Join-Path $bundle 'sanovabase_client.exe') 'packaged Windows executable'
RequireFile (Join-Path $bundle 'tg_calls_native.dll') 'packaged Calls DLL'
Write-Host "Build succeeded: $bundle"
