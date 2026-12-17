[CmdletBinding()]
param(
  [string] $TelegramApiId,
  [string] $TelegramApiHash,
  [switch] $Clean
)

$ErrorActionPreference = 'Stop'

function Fail([string] $Message) {
  throw "Crossgram Windows launcher failed: $Message"
}

function RequireFile([string] $Path, [string] $Description) {
  if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
    Fail "$Description not found: $Path"
  }
}

function RequireDirectory([string] $Path, [string] $Description) {
  if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
    Fail "$Description not found: $Path"
  }
}

function Import-VsEnvironment([string] $VsDevCmd) {
  $command = 'call "' + $VsDevCmd + '" -arch=x64 -host_arch=x64 >nul && set'
  $lines = & cmd.exe /d /s /c $command
  if ($LASTEXITCODE -ne 0) {
    Fail "Visual Studio developer environment could not be initialized ($LASTEXITCODE)"
  }
  foreach ($line in $lines) {
    if ($line -match '^([^=]+)=(.*)$') {
      Set-Item -Path ("Env:{0}" -f $Matches[1]) -Value $Matches[2]
    }
  }
}

$clientRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$repositoryRoot = (Resolve-Path (Join-Path $clientRoot '..\..')).Path
Set-Location $clientRoot

$tdlibDirectory = if ($env:SANOVABASE_TDLIB_DIR) {
  $env:SANOVABASE_TDLIB_DIR
} else {
  Join-Path $repositoryRoot '.tools\tdlib-windows-x64\tdlib-package'
}
$callsDirectory = if ($env:SANOVABASE_CALLS_NATIVE_DIR) {
  $env:SANOVABASE_CALLS_NATIVE_DIR
} else {
  'F:\TelegramCoreDeps\calls-build-msvc145'
}
$callsRuntimeDirectory = if ($env:SANOVABASE_CALLS_RUNTIME_DIR) {
  $env:SANOVABASE_CALLS_RUNTIME_DIR
} else {
  'F:\TelegramCoreDeps\build-ninja-v145-flutter-debug\runner'
}

RequireFile (Join-Path $tdlibDirectory 'tdjson.dll') 'TDLib runtime'
foreach ($name in 'libssl-3-x64.dll', 'libcrypto-3-x64.dll', 'libz.dll') {
  RequireFile (Join-Path $tdlibDirectory $name) "TDLib dependency $name"
}
RequireFile (Join-Path $callsDirectory 'tg_calls_native.dll') 'Telegram Calls runtime'
foreach ($name in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
  RequireFile (Join-Path $callsRuntimeDirectory $name) "MSVC runtime $name"
}

$env:SANOVABASE_TDLIB_DIR = (Resolve-Path $tdlibDirectory).Path
$env:SANOVABASE_CALLS_NATIVE_DIR = (Resolve-Path $callsDirectory).Path
$env:SANOVABASE_CALLS_RUNTIME_DIR = (Resolve-Path $callsRuntimeDirectory).Path

$vswhereCandidates = @(
  (Get-Command vswhere.exe -ErrorAction SilentlyContinue).Source,
  'C:\Program Files (x86)\Microsoft Visual Studio\Installer\vswhere.exe'
) | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique
$vswhere = $vswhereCandidates | Select-Object -First 1
if (-not $vswhere) {
  Fail 'vswhere.exe is unavailable'
}

$installations = & $vswhere -products '*' -format json | ConvertFrom-Json
$vs = $installations | Where-Object {
  $_.installationPath -and
  (Test-Path (Join-Path $_.installationPath 'Common7\Tools\VsDevCmd.bat')) -and
  (Get-ChildItem (Join-Path $_.installationPath 'VC\Tools\MSVC') -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -like '14.52.*' } | Select-Object -First 1)
} | Select-Object -First 1
if (-not $vs) {
  Fail 'Visual Studio installation with MSVC 14.52/v145 was not found'
}

$cl = (Get-Command cl.exe -ErrorAction SilentlyContinue).Source
if (-not $cl -or $cl -notlike '*14.52.*\bin\Hostx64\x64\cl.exe') {
  Import-VsEnvironment (Join-Path $vs.installationPath 'Common7\Tools\VsDevCmd.bat')
  $cl = (Get-Command cl.exe -ErrorAction SilentlyContinue).Source
}
if (-not $cl -or $cl -notlike '*14.52.*\bin\Hostx64\x64\cl.exe') {
  Fail "MSVC v145 x64 compiler is not active: $cl"
}

$cmakeDirectory = Join-Path $vs.installationPath 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin'
$ninjaDirectory = Join-Path $vs.installationPath 'Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja'
RequireFile (Join-Path $cmakeDirectory 'cmake.exe') 'Visual Studio CMake'
RequireFile (Join-Path $ninjaDirectory 'ninja.exe') 'Visual Studio Ninja'
$env:Path = "$cmakeDirectory;$ninjaDirectory;$env:Path"

$nugetDirectory = Join-Path $repositoryRoot '.tools\nuget'
$nugetPath = Join-Path $nugetDirectory 'nuget.exe'
$nugetHash = '751ee5e79481626a428c1241dc7f94bca2739b32588e669715bc5fb54d8fb8a2'
New-Item -ItemType Directory -Force -Path $nugetDirectory | Out-Null
$currentHash = if (Test-Path $nugetPath) {
  (Get-FileHash $nugetPath -Algorithm SHA256).Hash.ToLowerInvariant()
} else { '' }
if ($currentHash -ne $nugetHash) {
  $cacheBust = [DateTime]::UtcNow.ToString('yyyyMMddHHmmss')
  Invoke-WebRequest `
    -Uri "https://dist.nuget.org/win-x86-commandline/v7.6.0/nuget.exe?cachebust=$cacheBust" `
    -OutFile $nugetPath
  $currentHash = (Get-FileHash $nugetPath -Algorithm SHA256).Hash.ToLowerInvariant()
  if ($currentHash -ne $nugetHash) {
    Fail "NuGet checksum mismatch: $currentHash"
  }
}
$env:Path = "$nugetDirectory;$env:Path"

$cache = Join-Path $clientRoot 'build\windows\x64\CMakeCache.txt'
$mustClean = $Clean
if (Test-Path $cache) {
  $cacheText = Get-Content $cache -Raw
  if ($cacheText -match 'Visual Studio 17 2022' -or
      $cacheText -notmatch 'Visual Studio 18 2026') {
    $mustClean = $true
  }
}
if ($mustClean) {
  & flutter.bat clean
  if ($LASTEXITCODE -ne 0) { Fail "flutter clean failed with exit code $LASTEXITCODE" }
}

if (-not $TelegramApiId) {
  $TelegramApiId = Read-Host 'Telegram API ID'
}
if (-not $TelegramApiHash) {
  $TelegramApiHash = Read-Host 'Telegram API Hash'
}
if ([string]::IsNullOrWhiteSpace($TelegramApiId) -or
    [string]::IsNullOrWhiteSpace($TelegramApiHash)) {
  Fail 'Telegram API ID and API Hash are required'
}

function Add-ManifestEntry(
  [System.Collections.Generic.List[object]] $Entries,
  [string] $Directory,
  [string] $Name
) {
  $path = Join-Path $Directory $Name
  RequireFile $path "Native DLL $Name"
  $Entries.Add([ordered]@{
    name = $Name
    sha256 = (Get-FileHash $path -Algorithm SHA256).Hash.ToLowerInvariant()
  })
}

# CMake validates the manifest during the configure/build step. Generate it
# from the exact source DLLs that the runner copies into the packaged bundle,
# so the regular launcher remains self-contained and does not require a CI
# artifact or a manually prepared environment variable.
$manifestPath = Join-Path $clientRoot 'build\windows-native-dll-manifest.json'
$manifestEntries = [System.Collections.Generic.List[object]]::new()
Add-ManifestEntry $manifestEntries $tdlibDirectory 'tdjson.dll'
Add-ManifestEntry $manifestEntries $tdlibDirectory 'libssl-3-x64.dll'
Add-ManifestEntry $manifestEntries $tdlibDirectory 'libcrypto-3-x64.dll'
Add-ManifestEntry $manifestEntries $tdlibDirectory 'libz.dll'
Add-ManifestEntry $manifestEntries $callsDirectory 'tg_calls_native.dll'
Add-ManifestEntry $manifestEntries $callsRuntimeDirectory 'msvcp140.dll'
Add-ManifestEntry $manifestEntries $callsRuntimeDirectory 'vcruntime140.dll'
Add-ManifestEntry $manifestEntries $callsRuntimeDirectory 'vcruntime140_1.dll'

$manifestDirectory = Split-Path -Parent $manifestPath
New-Item -ItemType Directory -Force -Path $manifestDirectory | Out-Null
([ordered]@{ files = @($manifestEntries) } | ConvertTo-Json -Depth 4) |
  Set-Content -LiteralPath $manifestPath -Encoding UTF8
$env:SANOVABASE_WINDOWS_DLL_MANIFEST = (Resolve-Path $manifestPath).Path

& flutter.bat pub get --enforce-lockfile
if ($LASTEXITCODE -ne 0) { Fail "flutter pub get failed with exit code $LASTEXITCODE" }

& flutter.bat run -d windows `
  --dart-define=SANOVABASE_BACKEND_URL=https://tg.sanovabase.com `
  --dart-define=SANOVABASE_CLIENT_ENVIRONMENT=production `
  --dart-define="SANOVABASE_TELEGRAM_API_ID=$TelegramApiId" `
  --dart-define="SANOVABASE_TELEGRAM_API_HASH=$TelegramApiHash"
exit $LASTEXITCODE
