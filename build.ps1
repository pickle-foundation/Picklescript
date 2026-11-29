# build.ps1 - build the self-hosted PickleScript CLI from the committed seed.
#
# The toolchain is self-hosted: there is no cargo build here. This script asks
# the committed seed build driver (tools\diff\selfhost\seed.exe) to compile
# cli\pklc.pkl and its imports into a standalone dist\pklc.exe.
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File build.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File build.ps1 -OutDir out
#
# Requirements: Windows x64 and PowerShell. No Rust toolchain, no network.

param(
    [string]$OutDir = "dist",
    [string]$Seed = "tools\diff\selfhost\seed.exe",
    [string]$Source = "cli\pklc.pkl",
    [switch]$NoVerify,
    [switch]$SkipPin
)

$ErrorActionPreference = "Stop"
$Root = $PSScriptRoot

trap {
    Write-Output ("BUILD FAIL: {0}" -f $_.Exception.Message)
    exit 1
}

function Resolve-RepoPath([string]$Path) {
    if ([IO.Path]::IsPathRooted($Path)) { return $Path }
    return (Join-Path $Root $Path)
}

$seedPath = Resolve-RepoPath $Seed
$srcPath = Resolve-RepoPath $Source
$outDirPath = Resolve-RepoPath $OutDir
$outPath = Join-Path $outDirPath "pklc.exe"
$rtlibPath = Join-Path $Root "tools\diff\rtlib.ar"

if (-not (Test-Path -LiteralPath $seedPath)) {
    throw "seed not found: $seedPath"
}
if (-not (Test-Path -LiteralPath $srcPath)) {
    throw "source not found: $srcPath"
}
if (-not (Test-Path -LiteralPath $rtlibPath)) {
    throw "runtime archive not found: $rtlibPath"
}

if (-not $SkipPin) {
    $pinPath = [IO.Path]::ChangeExtension($seedPath, ".sha256")
    if (Test-Path -LiteralPath $pinPath) {
        $want = ((Get-Content -LiteralPath $pinPath -Raw).Trim() -split '\s+')[0].ToLowerInvariant()
        $got = (Get-FileHash -LiteralPath $seedPath -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($want -ne $got) {
            throw "seed pin mismatch: $seedPath`nexpected $want`ngot      $got"
        }
    }
}

New-Item -ItemType Directory -Force -Path $outDirPath | Out-Null

Write-Output "BUILD seed:   $seedPath"
Write-Output "BUILD source: $srcPath"
Write-Output "BUILD output: $outPath"

$sw = [Diagnostics.Stopwatch]::StartNew()
Push-Location $Root
try {
    & $seedPath $srcPath $rtlibPath $outPath
    $code = $LASTEXITCODE
}
finally {
    Pop-Location
}
$sw.Stop()

if ($code -ne 0) {
    throw "build failed (exit $code)"
}
if (-not (Test-Path -LiteralPath $outPath)) {
    throw "build failed: no output at $outPath"
}

$size = (Get-Item -LiteralPath $outPath).Length
Write-Output ("BUILD OK {0} ({1:N0} bytes, {2:F1}s)" -f $outPath, $size, $sw.Elapsed.TotalSeconds)

if (-not $NoVerify) {
    $version = & $outPath --version 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "built pklc failed to run --version (exit $LASTEXITCODE)"
    }
    Write-Output ("BUILD verified: {0}" -f (($version | Out-String).Trim()))
}
