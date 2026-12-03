# build.ps1 - build the self-hosted PickleScript CLI from the committed seed.
#
# The toolchain is self-hosted: there is no cargo build here. This script asks
# the committed seed build driver (tools\diff\selfhost\seed.exe) to compile
# cli\pklc.pkl and its imports into a Windows x86-64 CLI at dist\pklc.exe. The
# seed's middle argument is a historical placeholder and is ignored: the
# compiler lowers the whole import closure into one image, so there is no
# runtime archive.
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
# Compiling the compiler does not need the automatic collector, and running it
# here spends most of the build in mark/sweep. Match tools\selfhost.ps1 so the
# normal build path and the self-host path measure the same compiler work.
$env:PKL_NO_AUTO_GC = "1"
Remove-Item Env:AUTO_GC -ErrorAction SilentlyContinue
$Root = $PSScriptRoot

trap {
    Write-Output ("BUILD FAIL: {0}" -f $_.Exception.Message)
    exit 1
}

function Resolve-RepoPath([string]$Path) {
    if ([IO.Path]::IsPathRooted($Path)) { return $Path }
    return (Join-Path $Root $Path)
}

function Invoke-SeedBuild([string]$Exe, [string[]]$Argv, [string]$WorkDir) {
    $argLine = ($Argv | ForEach-Object { '"' + ($_ -replace '"', '\"') + '"' }) -join ' '
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $spin = @('|', '/', '-', '\')
    $tick = 0
    $lastLine = -1
    $code = 1
    $proc = $null
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = $argLine
    $psi.WorkingDirectory = $WorkDir
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    try {
        $proc = New-Object System.Diagnostics.Process
        $proc.StartInfo = $psi
        [void]$proc.Start()
        # Read both pipes concurrently so a chatty child cannot fill one and
        # deadlock while this loop waits for exit.
        $outTask = $proc.StandardOutput.ReadToEndAsync()
        $errTask = $proc.StandardError.ReadToEndAsync()
        while (-not $proc.HasExited) {
            Start-Sleep -Milliseconds 250
            $tick = $tick + 1
            $elapsed = [int]$sw.Elapsed.TotalSeconds
            $pct = [Math]::Min(95, [int](100 * $sw.Elapsed.TotalSeconds / 240))
            Write-Progress -Activity "Building pklc.exe" -Status ("{0} elapsed {1:mm\:ss} (estimated)" -f $spin[$tick % 4], $sw.Elapsed) -PercentComplete $pct
            if ($elapsed -ge 30 -and ($elapsed % 30) -eq 0 -and $elapsed -ne $lastLine) {
                Write-Host ("BUILD running {0:mm\:ss} ..." -f $sw.Elapsed)
                $lastLine = $elapsed
            }
        }
        $proc.WaitForExit()
        $code = $proc.ExitCode
        $outText = $outTask.Result
        $errText = $errTask.Result
        if ($outText) { Write-Host $outText.TrimEnd() }
        if ($errText) { Write-Host $errText.TrimEnd() }
    }
    finally {
        Write-Progress -Activity "Building pklc.exe" -Completed
        $sw.Stop()
        if ($null -ne $proc) { $proc.Dispose() }
    }
    [pscustomobject]@{ ExitCode = $code; Elapsed = $sw.Elapsed }
}

$seedPath = Resolve-RepoPath $Seed
$srcPath = Resolve-RepoPath $Source
$outDirPath = Resolve-RepoPath $OutDir
$outPath = Join-Path $outDirPath "pklc.exe"
$placeholderPath = Join-Path $Root "picklescript.toml"

if (-not (Test-Path -LiteralPath $seedPath)) {
    throw "seed not found: $seedPath"
}
if (-not (Test-Path -LiteralPath $srcPath)) {
    throw "source not found: $srcPath"
}
if (-not (Test-Path -LiteralPath $placeholderPath)) {
    throw "build placeholder not found: $placeholderPath"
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

$result = Invoke-SeedBuild -Exe $seedPath -Argv @($srcPath, $placeholderPath, $outPath) -WorkDir $Root
$code = $result.ExitCode
$elapsed = $result.Elapsed

if ($code -ne 0) {
    throw "build failed (exit $code)"
}
if (-not (Test-Path -LiteralPath $outPath)) {
    throw "build failed: no output at $outPath"
}

$size = (Get-Item -LiteralPath $outPath).Length
Write-Output ("BUILD OK {0} ({1:N0} bytes, {2:F1}s)" -f $outPath, $size, $elapsed.TotalSeconds)

if (-not $NoVerify) {
    $version = & $outPath --version 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "built pklc failed to run --version (exit $LASTEXITCODE)"
    }
    Write-Output ("BUILD verified: {0}" -f (($version | Out-String).Trim()))
}
