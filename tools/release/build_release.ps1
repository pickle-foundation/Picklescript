# tools/release/build_release.ps1 - assemble the release archives.
#
# One command builds every host compiler from the gate compiler, appends the
# embedded stdlib image, writes the release tree, signs its manifest and packs
# a deterministic zip:
#
#   pklc-<version>-windows-x64.zip
#   pklc-<version>-linux-x86_64.zip
#   pklc-<version>-linux-aarch64.zip
#   pklc-<version>-linux-riscv64.zip
#
# Each tree holds one self-contained compiler, README.md, CHANGELOG.md,
# LICENSE, RELEASE.txt, PROVENANCE.txt, the Ed25519 public key,
# SHA256SUMS.txt and (with -SignKey) SHA256SUMS.txt.sig. The AArch64 and
# riscv64 archives carry a qemu-only evidence label in RELEASE.txt; they never
# claim native speed.
#
# Usage:
#   tools\release\build_release.ps1 -Compiler dist\pklc.exe -SignKey C:\Users\me\.pickle-release\release-ed25519.pem
#
#   # unsigned local dry run, Windows host only
#   tools\release\build_release.ps1 -Compiler dist\pklc.exe -SkipCross
#
# The gate compiler must be built from the pinned seed. One stdlib image built
# from runtime/ and stdlib/ is appended to every host compiler.
# When SOURCE_DATE_EPOCH is absent the commit time is used, so two clean builds
# of the same commit pack the same zip hashes.

param(
    [string]$Compiler = "dist\pklc.exe",
    [string]$OutDir = "dist\release",
    [string]$Version = "",
    [string]$SignKey = "",
    [switch]$SkipWindows,
    [switch]$SkipCross,
    [switch]$SkipPackage,
    [switch]$AllowDirty
)

$ErrorActionPreference = "Stop"
$Root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path

function Fail([string]$msg) {
    Write-Output "FAIL release build: $msg"
    exit 1
}

Set-Location $Root

if (-not $Version) {
    $m = Select-String -LiteralPath "compiler\version.pkl" -Pattern 'VERSION\s*:\s*string\s*=\s*"([^"]+)"'
    if (-not $m -or $m.Matches.Count -eq 0) { Fail "cannot read the version from compiler\version.pkl" }
    $Version = $m.Matches[0].Groups[1].Value
}

$compilerFull = [System.IO.Path]::GetFullPath($Compiler)
if (-not (Test-Path -LiteralPath $compilerFull)) { Fail "compiler not found: $Compiler" }
if (-not (Test-Path -LiteralPath "compiler\version.pkl")) { Fail "not at the repository root" }

$commit = (& git rev-parse HEAD 2>$null)
if ($LASTEXITCODE -ne 0 -or -not $commit) { Fail "not a git checkout" }
$dirty = @(& git status --porcelain --untracked-files=no 2>$null | Where-Object { $_ -ne "" }).Count -gt 0
if ($dirty -and -not $AllowDirty -and $SignKey) { Fail "tracked files are modified; commit them or pass -AllowDirty" }

# A stable epoch makes PROVENANCE.txt and the zip timestamps reproducible. The
# commit time is the natural default for a release tree.
if (-not $env:SOURCE_DATE_EPOCH) {
    $epoch = (& git log -1 --format=%ct 2>$null)
    if ($LASTEXITCODE -eq 0 -and $epoch) { $env:SOURCE_DATE_EPOCH = "$epoch".Trim() }
}

$outFull = [System.IO.Path]::GetFullPath($OutDir)
New-Item -ItemType Directory -Force -Path $outFull | Out-Null

# One stdlib image serves all four targets: lowering happens per build.
$imagePath = Join-Path $outFull ("stdlib-" + $Version + ".img")
$imageLog = & powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release\pklc_image.ps1" -Mode build -Compiler $compilerFull -Out $imagePath 2>&1
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $imagePath)) { Fail ("stdlib image build failed: " + (($imageLog | Out-String).Trim())) }
$imageHash = (Get-FileHash -LiteralPath $imagePath -Algorithm SHA256).Hash.ToLowerInvariant()

$targets = @(
    [pscustomobject]@{ Name = "windows-x64"; Tree = "windows-x64"; Target = "win"; Exe = "pklc.exe"; Cross = $false; Label = "Windows x64"; Evidence = "native" }
    [pscustomobject]@{ Name = "linux-x86_64"; Tree = "linux-x86_64"; Target = "linux"; Exe = "pklc"; Cross = $true; Label = "Linux x86-64"; Evidence = "native" }
    [pscustomobject]@{ Name = "linux-aarch64"; Tree = "linux-aarch64"; Target = "linux-arm64"; Exe = "pklc"; Cross = $true; Label = "Linux AArch64"; Evidence = "qemu-aarch64 output parity only; no native speed claim" }
    [pscustomobject]@{ Name = "linux-riscv64"; Tree = "linux-riscv64"; Target = "linux-riscv64"; Exe = "pklc"; Cross = $true; Label = "Linux riscv64"; Evidence = "qemu-riscv64 output parity only; no native speed claim" }
)

$built = @()
foreach ($t in $targets) {
    if ($t.Name -eq "windows-x64" -and $SkipWindows) { continue }
    if ($t.Cross -and $SkipCross) { continue }

    $tree = Join-Path $outFull ("picklescript-" + $Version + "-" + $t.Tree)
    Remove-Item -LiteralPath $tree -Recurse -Force -ErrorAction SilentlyContinue
    New-Item -ItemType Directory -Force -Path $tree | Out-Null
    $artifact = Join-Path $tree $t.Exe

    if ($t.Name -eq "windows-x64") {
        & powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release\pklc_image.ps1" -Mode append -Image $imagePath -Exe $compilerFull -Out $artifact | Out-Null
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $artifact)) { Fail "Windows image append failed" }
    } else {
        $raw = Join-Path $outFull ("raw-" + $t.Name)
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $raw) | Out-Null
        Remove-Item -LiteralPath $raw -Force -ErrorAction SilentlyContinue
        & $compilerFull build "cli\pklc.pkl" --target $t.Target -o $raw | Out-Null
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $raw)) { Fail "$($t.Label) cross-build failed" }
        $bytes = [System.IO.File]::ReadAllBytes($raw)
        if ($bytes.Length -lt 20 -or $bytes[0] -ne 0x7f -or $bytes[1] -ne 0x45 -or $bytes[2] -ne 0x4c -or $bytes[3] -ne 0x46) {
            Fail "$($t.Label) did not produce an ELF image"
        }
        & powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release\pklc_image.ps1" -Mode append -Image $imagePath -Exe $raw -Out $artifact | Out-Null
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $artifact)) { Fail "$($t.Label) image append failed" }
        Remove-Item -LiteralPath $raw -Force -ErrorAction SilentlyContinue
    }

    & powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release\pklc_image.ps1" -Mode verify -Image $imagePath -Exe $artifact | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "$($t.Label) image footer verification failed" }

    Copy-Item -LiteralPath "README.md" -Destination $tree
    Copy-Item -LiteralPath "CHANGELOG.md" -Destination $tree
    Copy-Item -LiteralPath "LICENSE" -Destination $tree
    Copy-Item -LiteralPath "tools\release\release-ed25519.pub.pem" -Destination $tree

    $releaseText = @(
        "PickleScript $Version for $($t.Label)",
        "",
        "commit: $commit",
        "stdlib-image-sha256: $imageHash",
        "target: $($t.Target)",
        "evidence: $($t.Evidence)",
        "",
        "Usage:",
        "  pklc --version",
        "  pklc run hello.pkl",
        "  pklc build hello.pkl",
        "  pklc test",
        "",
        "On Linux, if the extractor does not preserve the executable bit:",
        "  chmod +x pklc"
    )
    [System.IO.File]::WriteAllLines((Join-Path $tree "RELEASE.txt"), $releaseText, (New-Object System.Text.UTF8Encoding($false)))

    $manifestArgs = @("-Dir", $tree, "-ImageHash", $imageHash)
    if ($SignKey) {
        $manifestArgs += @("-Strict", "-SignKey", $SignKey)
        if ($AllowDirty) { $manifestArgs += "-AllowDirty" }
    } else {
        $manifestArgs += "-AllowDirty"
    }
    & powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release\release_manifest.ps1" @manifestArgs
    if ($LASTEXITCODE -ne 0) { Fail "$($t.Label) manifest failed" }

    if (-not $SkipPackage) {
        $zip = Join-Path $outFull ("pklc-" + $Version + "-" + $t.Name + ".zip")
        & powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release\release_package.ps1" -Dir $tree -Out $zip -Executable $t.Exe
        if ($LASTEXITCODE -ne 0) { Fail "$($t.Label) packaging failed" }
        $built += [pscustomobject]@{ Target = $t.Name; Zip = $zip; Sha256 = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant(); Size = (Get-Item -LiteralPath $zip).Length }
    } else {
        $built += [pscustomobject]@{ Target = $t.Name; Zip = ""; Sha256 = ""; Size = 0 }
    }
}

if ($built.Count -eq 0) { Fail "no targets were built" }

Write-Output ""
Write-Output "PickleScript $Version release archives"
Write-Output "commit: $commit (dirty=$dirty)"
Write-Output "stdlib-image-sha256: $imageHash"
foreach ($b in $built) {
    if ($b.Zip) {
        Write-Output ("{0}  {1} bytes  {2}" -f $b.Sha256, $b.Size, $b.Zip)
    } else {
        Write-Output ("{0}  tree written, not packed" -f $b.Target)
    }
}
exit 0
