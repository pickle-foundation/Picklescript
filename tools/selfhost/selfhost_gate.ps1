# tools/selfhost/selfhost_gate.ps1 - battery gate: the pickle toolchain self-hosts.
#
# Proves the property that makes Rust a seed-only dependency: FIXED POINT, the
# pickle seed (a `build` driver on the pickle runtime) rebuilds cli\build.pkl
# byte-identically to itself. The runtime prelude is embedded in every program
# object, so there is no separate runtime archive to regenerate.
#
# The seed is an executable the gate runs, so it must match the SHA-256 pinned in
# seed.sha256 before it is used. There is no pass path without a seed: a tree that
# still needs the Rust provider has not proven self-hosting, and the gate fails.
# The fixed point is always re-run; a stamp file is mutable and cannot substitute
# for the property it claims to cache.

$ErrorActionPreference = "Continue"
# No seed, no pin, or a seed whose bytes differ from the pin all fail the gate.
$env:PKL_STRICT_TRUST = "1"
# UNPINNED: the port's shadow frames make the automatic collector safe here.
Remove-Item Env:PKL_NO_AUTO_GC -ErrorAction SilentlyContinue
. (Join-Path $PSScriptRoot "..\battery\battery_common.ps1")

if (-not (Test-SelfHostSeed)) {
    Write-Output "FAIL selfhost: no pickle seed (run tools\selfhost\selfhost.ps1 -SeedOnly and pin it with -PinSeed)"
    exit 1
}

$port = "tools\diff\port"
$work = "tools\diff\selfhost"
$buildDrv = Join-Path $port "pklc_build.exe"

if (-not (Invoke-BuildDriver "cli\build.pkl" $buildDrv)) { Write-Output "FAIL selfhost: pklc_build driver build failed"; exit 1 }

New-Item -ItemType Directory -Path $work -Force | Out-Null
$ok = $true

# Fixed point: the seed compiles the build driver and gets itself back.
$fp = Join-Path $work "gate_build.exe"
$null = Invoke-NativeQuiet $selfhostSeed @("cli\build.pkl", $ignoredRuntimeArg, $fp)
if (ByteEq $fp $selfhostSeed) {
    Write-Output "PASS selfhost fixed-point: seed rebuilds cli\build.pkl byte-identically"
} else {
    $ok = $false
    Write-Output "FAIL selfhost fixed-point: seed != rebuild of cli\build.pkl"
}

if ($ok) { exit 0 }
exit 1
