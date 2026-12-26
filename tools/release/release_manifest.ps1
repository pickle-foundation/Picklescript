# tools/release/release_manifest.ps1 - checksum + provenance manifest for a release tree.
#
# A release directory is only distributable if every byte is covered by a
# checksum and the checksum file is signed and tied to the full commit it was
# built from. This script writes (or verifies) three files in the directory:
#
#   PROVENANCE.txt       version, full commit SHA, dirty flag, platform, host,
#                        seed pin, stdlib image hash, tool versions
#   SHA256SUMS.txt       sha256sum-compatible hashes for every regular file
#   SHA256SUMS.txt.sig   detached Ed25519 signature (OpenSSL) over the manifest
#
# The manifest covers PROVENANCE.txt as well, so changing either file breaks the
# signature. The manifest and the signature are the only files not listed.
#
# Usage:
#   tools\release\release_manifest.ps1 -Dir dist\picklescript-0.1.0-win64 -SignKey release-key.pem
#   tools\release\release_manifest.ps1 -Dir dist\picklescript-0.1.0-win64 -Verify -PublicKey release-key.pub -Strict
#
# Strict mode fails closed: a dirty tracked tree, a missing/short commit, an
# unsigned manifest, an unpinned seed, a hash mismatch, or a file the manifest
# does not cover is an error. A non-strict run is a local convenience only; it
# still refuses malformed manifests and unsafe paths.

param(
    [Parameter(Mandatory = $true)][string]$Dir,
    [string]$SignKey,
    [string]$PublicKey,
    [string]$ImageHash = "",
    [switch]$Verify,
    [switch]$Strict,
    [switch]$AllowDirty
)

$ErrorActionPreference = "Stop"
$manifestName = "SHA256SUMS.txt"
$provenanceName = "PROVENANCE.txt"
$signatureName = "$manifestName.sig"
# Git state, the version file, and the seed pin all live in the repository that
# contains this script, not in whatever directory the release is built from.
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path

function Fail([string]$msg) {
    Write-Output "FAIL release: $msg"
    exit 1
}

if (-not (Test-Path -LiteralPath $Dir -PathType Container)) { Fail "directory not found: $Dir" }
$root = (Resolve-Path -LiteralPath $Dir).Path
$manifestPath = Join-Path $root $manifestName
$provenancePath = Join-Path $root $provenanceName
$signaturePath = Join-Path $root $signatureName

function Get-Relative([string]$full) {
    $full.Substring($root.Length).TrimStart([char[]]@('\', '/')) -replace '\\', '/'
}

# Everything that must be hashed: regular files except the manifest and its
# signature. PROVENANCE.txt is included on purpose.
function Get-ReleaseFiles {
    @(Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object {
        $_.FullName -ne $manifestPath -and $_.FullName -ne $signaturePath
    } | Sort-Object FullName)
}

function Get-Commit {
    $c = @(& git -C $repoRoot rev-parse HEAD 2>$null)
    if ($LASTEXITCODE -ne 0 -or $c.Count -eq 0) { return "" }
    ($c[0] -as [string]).Trim()
}

# Tracked modifications only: the distribution directory itself is normally
# untracked, and it is the artifact being described, not a dirty input.
function Get-Dirty {
    $s = @(& git -C $repoRoot status --porcelain --untracked-files=no 2>$null)
    if ($LASTEXITCODE -ne 0) { return $true }
    @($s | Where-Object { $_ -ne "" }).Count -gt 0
}

function Get-Version {
    $v = Join-Path $repoRoot "compiler\version.pkl"
    if (Test-Path -LiteralPath $v) {
        $m = Select-String -LiteralPath $v -Pattern 'VERSION\s*:\s*string\s*=\s*"([^"]+)"'
        if ($m -and $m.Matches.Count -gt 0) { return $m.Matches[0].Groups[1].Value }
    }
    $vt = Join-Path $root "VERSION.txt"
    if (Test-Path -LiteralPath $vt) {
        $line = (Get-Content -LiteralPath $vt -TotalCount 1)
        if ($line -match '\s(\S+)\s*$') { return $Matches[1] }
    }
    "unknown"
}

function Get-Platform {
    $arch = "unknown"
    if ($env:PROCESSOR_ARCHITECTURE) { $arch = $env:PROCESSOR_ARCHITECTURE.ToLowerInvariant() }
    "windows-$arch"
}

function Get-Sha256([string]$path) {
    (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Test-FullCommit([string]$commit) {
    $commit -match '^[0-9a-f]{40}([0-9a-f]{24})?$'
}

# The seed is the compiler that produced the release. A release that cannot name
# a pinned seed is not reproducible from a reviewed bootstrap.
$seedRel = "tools\selfhost\seed.exe"
$seedPath = Join-Path $repoRoot $seedRel
$seedPin = [System.IO.Path]::ChangeExtension($seedPath, ".sha256")
$seedHash = ""
$seedPinned = $false
if (Test-Path -LiteralPath $seedPath) {
    $seedHash = Get-Sha256 $seedPath
    if (Test-Path -LiteralPath $seedPin) {
        $want = ((Get-Content -LiteralPath $seedPin -Raw) -replace '\s', '').ToLowerInvariant()
        $seedPinned = ($want -eq $seedHash)
    }
}

if ($Verify) {
    if (-not (Test-Path -LiteralPath $manifestPath)) { Fail "missing $manifestName" }
    $entries = @{}
    foreach ($line in (Get-Content -LiteralPath $manifestPath)) {
        if ($line -match '^\s*$') { continue }
        if ($line -notmatch '^([0-9a-fA-F]{64})  (.+)$') { Fail "malformed manifest line: $line" }
        $h = $Matches[1].ToLowerInvariant()
        $rel = $Matches[2]
        if ($rel.StartsWith("/") -or $rel -match '^[A-Za-z]:' -or
            $rel -match '(^|/)\.\.(/|$)' -or $rel.Contains("\") -or $rel.Contains("//")) {
            Fail "unsafe manifest path: $rel"
        }
        if ($entries.ContainsKey($rel)) { Fail "duplicate manifest entry: $rel" }
        $entries[$rel] = $h
    }
    foreach ($rel in $entries.Keys) {
        $full = Join-Path $root ($rel -replace '/', '\')
        if (-not (Test-Path -LiteralPath $full -PathType Leaf)) { Fail "missing file: $rel" }
        if ((Get-Sha256 $full) -ne $entries[$rel]) { Fail "hash mismatch: $rel" }
    }
    foreach ($f in (Get-ReleaseFiles)) {
        $rel = Get-Relative $f.FullName
        if (-not $entries.ContainsKey($rel)) { Fail "file not covered by the manifest: $rel" }
    }
    if (Test-Path -LiteralPath $provenancePath) {
        $p = Get-Content -LiteralPath $provenancePath -Raw
        if ($p -notmatch '(?m)^commit: ([0-9a-f]{40}([0-9a-f]{24})?)\r?$') {
            Fail "$provenanceName does not record a full commit SHA"
        }
        if ($Strict -and -not $AllowDirty -and $p -match '(?m)^dirty: true\r?$') {
            Fail "$provenanceName records a dirty tree"
        }
    } elseif ($Strict) {
        Fail "missing $provenanceName"
    }
    if ($Strict) {
        if (-not $PublicKey) { Fail "strict verification requires -PublicKey" }
        if (-not (Test-Path -LiteralPath $signaturePath)) { Fail "missing signature $signatureName" }
        $openssl = Get-Command openssl -ErrorAction SilentlyContinue
        if (-not $openssl) { Fail "openssl not found; cannot verify the signature" }
        & openssl pkeyutl -verify -pubin -inkey $PublicKey -rawin -in $manifestPath -sigfile $signaturePath
        if ($LASTEXITCODE -ne 0) { Fail "signature verification failed" }
    }
    Write-Output "PASS release: $($entries.Count) file(s) verified in $root"
    exit 0
}

$commit = Get-Commit
$dirty = Get-Dirty
if ($Strict) {
    if (-not (Test-FullCommit $commit)) { Fail "strict mode requires a full commit SHA (got '$commit')" }
    if ($dirty -and -not $AllowDirty) { Fail "tracked files are modified; commit them or pass -AllowDirty" }
    if (-not $seedPinned) { Fail "the self-host seed is absent or does not match $seedPin" }
    if (-not $SignKey) { Fail "strict mode requires -SignKey (signed checksums are mandatory)" }
    if (-not (Get-Command openssl -ErrorAction SilentlyContinue)) { Fail "openssl not found; cannot sign" }
}

$version = Get-Version
# A reproducible archive needs a stable PROVENANCE.txt. When SOURCE_DATE_EPOCH
# is set, both the provenance line and the zip timestamps come from that one
# instant; a plain local run keeps the wall clock for readability.
$now = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
if ($env:SOURCE_DATE_EPOCH) {
    $epoch = 0L
    if (-not [int64]::TryParse($env:SOURCE_DATE_EPOCH, [ref]$epoch)) { Fail "SOURCE_DATE_EPOCH is not an integer: $env:SOURCE_DATE_EPOCH" }
    $now = [DateTimeOffset]::FromUnixTimeSeconds($epoch).UtcDateTime.ToString("yyyy-MM-ddTHH:mm:ssZ")
}
$provider = "unknown"
if ($seedPinned) { $provider = "selfhost" }

# The stdlib image hash pins the runtime and stdlib sources the compiler was
# built with. Host and tool versions say what produced the tree. They are
# recorded, not enforced, so an older archive still verifies.
$stdlibImageHash = "$ImageHash".Trim()
$hostArch = $env:PROCESSOR_ARCHITECTURE
if (-not $hostArch) { $hostArch = "unknown" }
$hostOs = "posix"
if ($env:OS -eq "Windows_NT") { $hostOs = "windows" }
$hostLine = "$hostOs-$($hostArch.ToLowerInvariant()) $([System.Environment]::OSVersion.Version)"
$toolParts = @("powershell $($PSVersionTable.PSVersion)")
$gitVersion = ((& git --version 2>$null) -replace '^git version ', '')
if ($gitVersion) { $toolParts += "git $gitVersion" }
if (Get-Command openssl -ErrorAction SilentlyContinue) {
    $opensslLine = ((& openssl version 2>$null) -split '\s+')
    if ($opensslLine.Count -gt 1) { $toolParts += "openssl $($opensslLine[1])" }
}

$buildFlags = @()
foreach ($flag in @("PKL_NO_AUTO_GC", "PKL_STDLIB_SOURCE", "PKL_GC_THRESHOLD", "PKL_X64_REGALLOC", "PKL_A64_REGALLOC", "PKL_RANGE", "PKL_GVN", "PKL_INTRINSIC_RAW_FAST")) {
    $val = [Environment]::GetEnvironmentVariable($flag)
    if ($null -ne $val -and $val -ne "") {
        $buildFlags += "$flag=$val"
    }
}
$buildFlagsText = if ($buildFlags.Count -eq 0) { "none" } else { $buildFlags -join " " }

$prov = @(
    "PickleScript release provenance",
    "version: $version",
    "compiler-version: $version",
    "commit: $commit",
    "dirty: $($dirty.ToString().ToLowerInvariant())",
    "platform: $(Get-Platform)",
    "host: $hostLine",
    "generated-utc: $now",
    "provider: $provider",
    "build-flags: $buildFlagsText",
    "seed: $seedRel",
    "seed-sha256: $seedHash",
    "seed-pinned: $($seedPinned.ToString().ToLowerInvariant())",
    "stdlib-image-sha256: $stdlibImageHash",
    "tools: $($toolParts -join ', ')",
    "manifest: $manifestName",
    "signature: $signatureName (ed25519, openssl)"
)
$sidecars = @(Get-ReleaseFiles | Where-Object { $_.Extension -eq ".pki" -or $_.Extension -eq ".h" } | Sort-Object FullName)
foreach ($s in $sidecars) {
    $prov += "sidecar-sha256: $(Get-Sha256 $s.FullName)  $(Get-Relative $s.FullName)"
}
[System.IO.File]::WriteAllLines($provenancePath, [string[]]$prov, (New-Object System.Text.UTF8Encoding($false)))

$lines = @()
foreach ($f in (Get-ReleaseFiles)) {
    $rel = Get-Relative $f.FullName
    $lines += "$(Get-Sha256 $f.FullName)  $rel"
}
[System.IO.File]::WriteAllLines($manifestPath, [string[]]$lines, (New-Object System.Text.UTF8Encoding($false)))

if ($SignKey) {
    if (-not (Test-Path -LiteralPath $SignKey)) { Fail "signing key not found: $SignKey" }
    if (Test-Path -LiteralPath $signaturePath) { Remove-Item -LiteralPath $signaturePath -Force }
    & openssl pkeyutl -sign -inkey $SignKey -rawin -in $manifestPath -out $signaturePath
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $signaturePath)) { Fail "signing failed" }
    Write-Output "signed: $signatureName"
} elseif ($Strict) {
    Fail "strict mode requires -SignKey"
}

Write-Output "PASS release: wrote $manifestName ($($lines.Count) files), $provenanceName"
Write-Output "release commit: $commit (dirty=$dirty, provider=$provider)"
