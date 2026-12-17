[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)]
  [string] $BundleDirectory,
  [Parameter(Mandatory = $true)]
  [string] $ManifestPath,
  [switch] $RequireCalls
)

$ErrorActionPreference = 'Stop'
$bundle = (Resolve-Path -LiteralPath $BundleDirectory).Path
$manifestFile = (Resolve-Path -LiteralPath $ManifestPath).Path
$manifest = Get-Content -LiteralPath $manifestFile -Raw | ConvertFrom-Json
$entries = @($manifest.files)
if ($entries.Count -eq 0) {
  throw "Native DLL manifest contains no files: $manifestFile"
}

$seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($entry in $entries) {
  $name = [string]$entry.name
  $expected = ([string]$entry.sha256).ToLowerInvariant()
  if ($name -notmatch '^[^\\/:]+\.dll$') {
    throw "Invalid DLL name in manifest: $name"
  }
  if (-not $seen.Add($name)) {
    throw "Duplicate DLL entry in manifest: $name"
  }
  if ($expected -notmatch '^[0-9a-f]{64}$') {
    throw "Invalid SHA-256 for $name"
  }

  $path = Join-Path $bundle $name
  if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
    throw "Packaged DLL is missing: $path"
  }
  $actual = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
  if ($actual -ne $expected) {
    throw "SHA-256 mismatch for ${name}: $actual (expected $expected)"
  }

  if ([bool]$entry.requireAuthenticode) {
    $signature = Get-AuthenticodeSignature -LiteralPath $path
    if ($signature.Status -ne 'Valid') {
      throw "Authenticode validation failed for ${name}: $($signature.Status)"
    }
  }
}

$required = @('tdjson.dll')
if ($RequireCalls) { $required += 'tg_calls_native.dll' }
foreach ($name in $required) {
  if (-not $seen.Contains($name)) {
    throw "Native DLL manifest must include $name"
  }
}

Write-Output "Verified $($entries.Count) packaged native DLL hashes: PASS"
