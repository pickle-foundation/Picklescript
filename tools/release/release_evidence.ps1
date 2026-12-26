# tools/release/release_evidence.ps1 - one command for the release gate.
#
# Runs the checks the release checklist names and writes a single EVIDENCE.txt
# beside the artifacts:
#
#   seed pin          tools/selfhost/seed.exe matches seed.sha256
#   windows build     build.ps1 builds the compiler from the pinned seed
#   fixed point       two compiler generations are byte-identical
#   suites            compiler and runtime lanes (tools/battery/battery_lite.ps1)
#   pickle lane       tests/pickle through pklc test
#   cross-build       linux x86-64, AArch64 and riscv64 from the same compiler
#   remote run        each cross-built host compiler builds and runs hello,
#                     with qemu-aarch64 and qemu-riscv64 for the non-native ones
#   benchmark parity  local bench/ runner, when it is present
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\release\release_evidence.ps1
#
#   # gate an existing compiler and skip the seed build
#   ... -Compiler dist\pklc.exe -SkipBuild
#
#   # run the non-native host compilers on a separate Linux machine
#   ... -RemoteHost <user@host> -RemoteKey <ssh-key>
#
# This is a maintainer tool; it does not ship and users never need it. The
# remote step is optional. On a Linux builder the cross-built compilers run
# locally and qemu-aarch64/qemu-riscv64 provide the emulated targets, so no
# SSH is involved. On Windows the remote step is skipped unless -RemoteHost
# is given.
#
# The command fails closed: the first failing step stops the run, EVIDENCE.txt
# records RESULT: FAIL, and the exit code is 1. qemu proves output parity only;
# the evidence file never claims native speed for the emulated targets.

param(
    [string]$Compiler = "",
    [string]$OutDir = "dist\evidence",
    [switch]$SkipBuild,
    [switch]$SkipFixedPoint,
    [switch]$SkipSuites,
    [switch]$SkipPickle,
    [switch]$SkipCross,
    [switch]$SkipBench,
    [string]$RemoteHost = "",
    [string]$RemoteKey = "",
    [int]$Workers = 6,
    [int]$Reps = 3
)

$ErrorActionPreference = "Stop"
$Root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Push-Location $Root
try {
    $work = [System.IO.Path]::GetFullPath($OutDir)
    New-Item -ItemType Directory -Force -Path $work | Out-Null
    $evidencePath = Join-Path $work "EVIDENCE.txt"
    $lines = New-Object System.Collections.Generic.List[string]

    function Add-Line([string]$text) {
        $lines.Add($text)
        Write-Output $text
    }

    function Fail([string]$reason) {
        Add-Line "RESULT: FAIL $reason"
        [System.IO.File]::WriteAllLines($evidencePath, $lines.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        exit 1
    }

    function Get-Sha256([string]$path) {
        (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
    }

    function Invoke-Step([string]$name, [scriptblock]$body) {
        Write-Output "EVIDENCE $name ..."
        try {
            $result = & $body
            Add-Line "step ${name}: PASS $result"
        } catch {
            Fail "$name ($($_.Exception.Message))"
        }
    }

    function Get-Version {
        $m = Select-String -LiteralPath "compiler\version.pkl" -Pattern 'VERSION\s*:\s*string\s*=\s*"([^"]+)"'
        if ($m -and $m.Matches.Count -gt 0) { return $m.Matches[0].Groups[1].Value }
        "unknown"
    }

    # Facts that identify the tree and the tools, recorded once at the top.
    $commit = (& git rev-parse HEAD 2>$null)
    if ($LASTEXITCODE -ne 0 -or -not $commit) { Fail "not a git checkout" }
    $dirty = @(& git status --porcelain --untracked-files=no 2>$null | Where-Object { $_ -ne "" }).Count -gt 0
    $version = Get-Version
    $arch = $env:PROCESSOR_ARCHITECTURE
    if (-not $arch) { $arch = "unknown" }
    $osVersion = [System.Environment]::OSVersion.Version.ToString()
    $psVersion = $PSVersionTable.PSVersion.ToString()
    $gitVersion = ((& git --version 2>$null) -replace '^git version ', '')
    $opensslVersion = ""
    if (Get-Command openssl -ErrorAction SilentlyContinue) {
        $opensslVersion = ((& openssl version 2>$null) -split '\s+')[1]
    }

    Add-Line "PickleScript release evidence"
    Add-Line "version: $version"
    Add-Line "commit: $commit"
    Add-Line "dirty: $($dirty.ToString().ToLowerInvariant())"
    Add-Line "host: windows-$arch $osVersion"
    Add-Line "tools: powershell $psVersion, git $gitVersion, openssl $opensslVersion"

    # The seed pin is the root of trust: without it the Windows build below is
    # not reproducible from a reviewed bootstrap.
    $seedRel = "tools\selfhost\seed.exe"
    $seedPath = Join-Path $Root $seedRel
    if (-not (Test-Path -LiteralPath $seedPath)) { Fail "missing $seedRel" }
    $seedHash = Get-Sha256 $seedPath
    $pinPath = [System.IO.Path]::ChangeExtension($seedPath, ".sha256")
    if (-not (Test-Path -LiteralPath $pinPath)) { Fail "missing seed.sha256" }
    $pinned = ((Get-Content -LiteralPath $pinPath -Raw).Trim() -split '\s+')[0].ToLowerInvariant()
    if ($pinned -ne $seedHash) { Fail "seed pin mismatch: expected $pinned got $seedHash" }
    Add-Line "seed: $seedRel sha256 $seedHash (pinned)"

    if (-not $Compiler) {
        if ($SkipBuild) {
            $Compiler = "dist\pklc.exe"
        } elseif ($env:OS -eq "Windows_NT") {
            $Compiler = Join-Path $work "seedbuild\pklc.exe"
        } else {
            Fail "on a POSIX builder pass -Compiler <native pklc> with -SkipBuild; the committed seed is a Windows executable"
        }
    }
    $Compiler = [System.IO.Path]::GetFullPath($Compiler)

    if (-not $SkipBuild) {
        Invoke-Step "windows-build" {
            $buildOut = Split-Path -Parent $Compiler
            $log = & powershell -NoProfile -ExecutionPolicy Bypass -File "build.ps1" -OutDir $buildOut 2>&1
            $logText = ($log | Out-String).Trim()
            if ($LASTEXITCODE -ne 0) { throw "build.ps1 exit $LASTEXITCODE`n$logText" }
            $buildLine = @($log | Where-Object { $_ -like "BUILD OK*" } | Select-Object -Last 1)
            if ($buildLine.Count -eq 0) { throw "no BUILD OK line`n$logText" }
            "$($buildLine[0]) sha256 $(Get-Sha256 $Compiler)"
        }
    }
    if (-not (Test-Path -LiteralPath $Compiler)) { Fail "compiler not found: $Compiler" }
    $compilerHash = Get-Sha256 $Compiler
    $compilerSize = (Get-Item -LiteralPath $Compiler).Length
    $compilerVersion = (& $Compiler --version 2>&1 | Out-String).Trim()
    if ($LASTEXITCODE -ne 0) { Fail "compiler --version failed: $Compiler" }
    Add-Line "compiler: $Compiler sha256 $compilerHash size $compilerSize"
    Add-Line "compiler-version: $compilerVersion"

    $imagePath = Join-Path $work "stdlib.img"
    Invoke-Step "stdlib-image" {
        $imageLog = & powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release\pklc_image.ps1" -Mode build -Compiler $Compiler -Out $imagePath 2>&1
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $imagePath)) { throw ("image build failed: " + (($imageLog | Out-String).Trim())) }
        $imageHash = Get-Sha256 $imagePath
        "$((Get-Item -LiteralPath $imagePath).Length) bytes sha256 $imageHash"
    }
    Add-Line "stdlib-image-sha256: $(Get-Sha256 $imagePath)"

    Invoke-Step "reproducible-package" {
        $stageA = Join-Path $work "repro\a"
        $stageB = Join-Path $work "repro\b"
        foreach ($dir in @($stageA, $stageB)) {
            New-Item -ItemType Directory -Force -Path (Join-Path $dir "sub") | Out-Null
            [System.IO.File]::WriteAllText((Join-Path $dir "pklc.exe"), "binary-placeholder`n", (New-Object System.Text.UTF8Encoding($false)))
            [System.IO.File]::WriteAllText((Join-Path $dir "README.md"), "reproducible tree`n", (New-Object System.Text.UTF8Encoding($false)))
            [System.IO.File]::WriteAllText((Join-Path $dir "sub\data.txt"), "same bytes`n", (New-Object System.Text.UTF8Encoding($false)))
        }
        (Get-Item (Join-Path $stageA "pklc.exe")).LastWriteTimeUtc = [DateTime]::new(2020, 1, 2, 3, 4, 5, [DateTimeKind]::Utc)
        (Get-Item (Join-Path $stageB "pklc.exe")).LastWriteTimeUtc = [DateTime]::new(2025, 6, 7, 8, 9, 10, [DateTimeKind]::Utc)
        (Get-Item (Join-Path $stageB "README.md")).LastWriteTimeUtc = [DateTime]::new(2021, 2, 3, 4, 5, 6, [DateTimeKind]::Utc)
        $zipA = Join-Path $work "repro\a.zip"
        $zipB = Join-Path $work "repro\b.zip"
        $logA = & powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release\release_package.ps1" -Dir $stageA -Out $zipA -Executable "pklc.exe" -Timestamp "2026-01-01T00:00:00Z" 2>&1
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $zipA)) { throw "package A failed: $($logA -join ' ')" }
        $logB = & powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release\release_package.ps1" -Dir $stageB -Out $zipB -Executable "pklc.exe" -Timestamp "2026-01-01T00:00:00Z" 2>&1
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $zipB)) { throw "package B failed: $($logB -join ' ')" }
        $hA = Get-Sha256 $zipA
        $hB = Get-Sha256 $zipB
        if ($hA -ne $hB) { throw "archive hashes differ across clean trees: $hA vs $hB" }
        "sha256 $hA, identical across different mtimes"
    }

    if (-not $SkipFixedPoint) {
        Invoke-Step "fixed-point" {
            $gen1 = Join-Path $work "fp1\pklc.exe"
            $raw1 = Join-Path $work "fp1\pklc-raw.exe"
            $gen2 = Join-Path $work "fp2\pklc.exe"
            $raw2 = Join-Path $work "fp2\pklc-raw.exe"
            $gen3 = Join-Path $work "fp3\pklc.exe"
            $raw3 = Join-Path $work "fp3\pklc-raw.exe"
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $gen1) | Out-Null
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $gen2) | Out-Null
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $gen3) | Out-Null
            & $Compiler build "cli\pklc.pkl" -o $raw1 | Out-Null
            if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $raw1)) { throw "generation 1 build failed" }
            & powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release\pklc_image.ps1" -Mode append -Image $imagePath -Exe $raw1 -Out $gen1 | Out-Null
            if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $gen1)) { throw "generation 1 image append failed" }
            & $gen1 build "cli\pklc.pkl" -o $raw2 | Out-Null
            if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $raw2)) { throw "generation 2 build failed" }
            & powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release\pklc_image.ps1" -Mode append -Image $imagePath -Exe $raw2 -Out $gen2 | Out-Null
            if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $gen2)) { throw "generation 2 image append failed" }
            & $gen2 build "cli\pklc.pkl" -o $raw3 | Out-Null
            if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $raw3)) { throw "generation 3 build failed" }
            & powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release\pklc_image.ps1" -Mode append -Image $imagePath -Exe $raw3 -Out $gen3 | Out-Null
            if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $gen3)) { throw "generation 3 image append failed" }
            $h1 = Get-Sha256 $gen1
            $h2 = Get-Sha256 $gen2
            $h3 = Get-Sha256 $gen3
            if ($h2 -ne $h3) { throw "source-free generations differ: $h2 vs $h3" }
            "sha256 $h2 size $((Get-Item -LiteralPath $gen3).Length) source-free generations 2 and 3 identical (gen1 $h1)"
        }
    }

    if (-not $SkipSuites) {
        Invoke-Step "suites" {
            $log = & powershell -NoProfile -ExecutionPolicy Bypass -File "tools\battery\battery_lite.ps1" -Workers $Workers 2>&1
            $logText = ($log | Out-String).Trim()
            if ($LASTEXITCODE -ne 0) { throw "battery_lite exit $LASTEXITCODE`n$logText" }
            $compilerLine = @($log | Where-Object { $_ -like "LITE GATE7 COMPILER SUITE:*" } | Select-Object -Last 1)
            $runtimeLine = @($log | Where-Object { $_ -like "LITE GATE10 RUNTIME SUITE*" } | Select-Object -Last 1)
            if ($compilerLine.Count -eq 0) { throw "no compiler lane summary" }
            "$($compilerLine[0]); $($runtimeLine[0])"
        }
    }

    if (-not $SkipPickle) {
        Invoke-Step "pickle-lane" {
            $log = & $Compiler test "tests\pickle" 2>&1
            $logText = ($log | Out-String).Trim()
            if ($LASTEXITCODE -ne 0) { throw "pickle lane exit $LASTEXITCODE`n$logText" }
            $summary = @($log | Where-Object { $_ -like "pklc test:*" } | Select-Object -Last 1)
            if ($summary.Count -eq 0) { throw "no pickle lane summary" }
            $summary[0]
        }
    }

    $crossHosts = New-Object System.Collections.Generic.List[object]
    if (-not $SkipCross) {
        Invoke-Step "cross-build" {
            $targets = @(
                @{ name = "linux"; target = "linux"; machine = 62 },
                @{ name = "linux-arm64"; target = "linux-arm64"; machine = 183 },
                @{ name = "linux-riscv64"; target = "linux-riscv64"; machine = 243 }
            )
            $parts = New-Object System.Collections.Generic.List[string]
            foreach ($t in $targets) {
                $out = Join-Path $work ("handoff\" + $t.name + "\pklc-" + $t.name)
                New-Item -ItemType Directory -Force -Path (Split-Path -Parent $out) | Out-Null
                & $Compiler build "cli\pklc.pkl" --target $t.target -o $out | Out-Null
                if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $out)) { throw "$($t.name) build failed" }
                $bytes = [System.IO.File]::ReadAllBytes($out)
                if ($bytes.Length -lt 20 -or $bytes[0] -ne 0x7f -or $bytes[1] -ne 0x45 -or $bytes[2] -ne 0x4c -or $bytes[3] -ne 0x46) {
                    throw "$($t.name) is not an ELF image"
                }
                $machine = [int]$bytes[18] + ([int]$bytes[19] -shl 8)
                if ($machine -ne $t.machine) { throw "$($t.name) e_machine $machine, expected $($t.machine)" }
                $crossHosts.Add([pscustomobject]@{ Name = $t.name; Path = $out })
                $parts.Add("$($t.name) $((Get-Item -LiteralPath $out).Length) bytes sha256 $(Get-Sha256 $out)")
            }
            $parts -join "; "
        }
    }

    if ($RemoteHost) {
        Invoke-Step "remote-host" {
            if (-not $RemoteKey) { throw "-RemoteKey is required with -RemoteHost" }
            if ($crossHosts.Count -eq 0) { throw "the cross-build step produced no host compilers" }
            $remoteDir = "/tmp/ps-evidence"
            $remoteFiles = New-Object System.Collections.Generic.List[string]
            foreach ($h in $crossHosts) {
                $bundled = $h.Path + "-bundled"
                Remove-Item -LiteralPath $bundled -Force -ErrorAction SilentlyContinue
                & powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release\pklc_image.ps1" -Mode append -Image $imagePath -Exe $h.Path -Out $bundled | Out-Null
                if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $bundled)) { throw "image append failed for $($h.Name)" }
                $remoteFiles.Add($bundled)
            }
            $hello = Join-Path $work "hello.pkl"
            $helloSource = "fn main() {`n    println(`"evidence hello`")`n}`n"
            [System.IO.File]::WriteAllText($hello, $helloSource, (New-Object System.Text.UTF8Encoding($false)))

            $sshBase = @("-i", $RemoteKey, "-o", "StrictHostKeyChecking=accept-new")
            & ssh @sshBase $RemoteHost "rm -rf $remoteDir && mkdir -p $remoteDir" | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "ssh setup failed" }
            foreach ($f in $remoteFiles) {
                & scp @sshBase $f "${RemoteHost}:${remoteDir}/" | Out-Null
                if ($LASTEXITCODE -ne 0) { throw "scp failed: $f" }
            }
            & scp @sshBase $hello "${RemoteHost}:${remoteDir}/hello.pkl" | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "scp hello failed" }

            # Run each image-carrying host compiler in its own empty directory
            # so it cannot resolve runtime or stdlib from a checkout.
            $targets = @(
                @{ runner = "$remoteDir/pklc-linux-bundled"; qemu = ""; label = "linux-x64" },
                @{ runner = "$remoteDir/pklc-linux-arm64-bundled"; qemu = "qemu-aarch64"; label = "linux-arm64-qemu" },
                @{ runner = "$remoteDir/pklc-linux-riscv64-bundled"; qemu = "qemu-riscv64"; label = "linux-riscv64-qemu" }
            )
            $runs = New-Object System.Collections.Generic.List[string]
            foreach ($t in $targets) {
                $run = if ($t.qemu) { "$($t.qemu) $($t.runner)" } else { $t.runner }
                $out = (& ssh @sshBase $RemoteHost "cd $remoteDir && chmod +x $(Split-Path -Leaf $t.runner) && rm -rf empty-$($t.label) && mkdir empty-$($t.label) && cp hello.pkl empty-$($t.label)/ && cd empty-$($t.label) && $run run hello.pkl" 2>&1 | Out-String).Trim()
                if ($LASTEXITCODE -ne 0) { throw "$($t.label) run failed: $out" }
                if ($out -ne "evidence hello") { throw "$($t.label) printed '$out', expected 'evidence hello'" }
                $runs.Add("$($t.label) ok")
            }
            $runs -join "; "
        }
    } elseif ($env:OS -ne "Windows_NT") {
        Invoke-Step "local-host" {
            if ($crossHosts.Count -eq 0) { throw "the cross-build step produced no host compilers" }
            $hello = Join-Path $work "hello.pkl"
            $helloSource = "fn main() {`n    println(`"evidence hello`")`n}`n"
            [System.IO.File]::WriteAllText($hello, $helloSource, (New-Object System.Text.UTF8Encoding($false)))
            $targets = @(
                @{ name = "linux"; qemu = ""; label = "linux-x64" },
                @{ name = "linux-arm64"; qemu = "qemu-aarch64"; label = "linux-arm64-qemu" },
                @{ name = "linux-riscv64"; qemu = "qemu-riscv64"; label = "linux-riscv64-qemu" }
            )
            $runs = New-Object System.Collections.Generic.List[string]
            foreach ($t in $targets) {
                $host = @($crossHosts | Where-Object { $_.Name -eq $t.name })[0]
                if (-not $host) { throw "no cross-built compiler for $($t.name)" }
                if ($t.qemu -and -not (Get-Command $t.qemu -ErrorAction SilentlyContinue)) {
                    throw "$($t.qemu) is not installed; qemu is the emulated-target runner"
                }
                $bundled = $host.Path + "-bundled"
                Remove-Item -LiteralPath $bundled -Force -ErrorAction SilentlyContinue
                & powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release\pklc_image.ps1" -Mode append -Image $imagePath -Exe $host.Path -Out $bundled | Out-Null
                if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $bundled)) { throw "image append failed for $($t.name)" }
                $empty = Join-Path $work ("run-" + $t.label)
                Remove-Item -LiteralPath $empty -Recurse -Force -ErrorAction SilentlyContinue
                New-Item -ItemType Directory -Force -Path $empty | Out-Null
                Copy-Item -LiteralPath $hello -Destination (Join-Path $empty "hello.pkl")
                Push-Location $empty
                try {
                    if ($t.qemu) {
                        $out = (& $t.qemu $bundled run hello.pkl 2>&1 | Out-String).Trim()
                    } else {
                        $out = (& $bundled run hello.pkl 2>&1 | Out-String).Trim()
                    }
                } finally {
                    Pop-Location
                }
                if ($LASTEXITCODE -ne 0) { throw "$($t.label) run failed: $out" }
                if ($out -ne "evidence hello") { throw "$($t.label) printed '$out', expected 'evidence hello'" }
                $runs.Add("$($t.label) ok")
            }
            $runs -join "; "
        }
    } else {
        Add-Line "step remote-host: SKIP (no -RemoteHost; qemu parity not run)"
    }

    if (-not $SkipBench) {
        Invoke-Step "benchmark" {
            if (-not (Test-Path -LiteralPath "bench\run_bench_next.ps1")) {
                throw "bench/ runner not present in this checkout"
            }
            # The local runner hardcodes distjoin\pklc.exe. Stage the gate
            # compiler there and restore the previous file afterwards.
            $staged = "distjoin\pklc.exe"
            $backup = "distjoin\pklc.exe.evidence-backup"
            New-Item -ItemType Directory -Force -Path "distjoin" | Out-Null
            $hadStaged = Test-Path -LiteralPath $staged
            if ($hadStaged) { Copy-Item -LiteralPath $staged -Destination $backup -Force }
            try {
                Copy-Item -LiteralPath $Compiler -Destination $staged -Force
                $log = & powershell -NoProfile -ExecutionPolicy Bypass -File "bench\run_bench_next.ps1" $Reps 2>&1
                $logText = ($log | Out-String).Trim()
                if ($LASTEXITCODE -ne 0) { throw "bench exit $LASTEXITCODE`n$logText" }
                $verify = @($log | Where-Object { $_ -like "verify *:*" })
                $mismatch = @($log | Where-Object { $_ -like "OUTPUT MISMATCH*" -or $_ -eq "VERIFY FAILED" })
                if ($mismatch.Count -ne 0) { throw "benchmark output mismatch" }
                if ($verify.Count -eq 0) { throw "no verify lines" }
                "$($verify.Count) verify lines, 0 mismatches"
            } finally {
                if ($hadStaged) { Move-Item -LiteralPath $backup -Destination $staged -Force }
                else { Remove-Item -LiteralPath $staged -Force -ErrorAction SilentlyContinue }
            }
        }
    } else {
        Add-Line "step benchmark: SKIP (-SkipBench)"
    }

    Add-Line "RESULT: PASS"
    [System.IO.File]::WriteAllLines($evidencePath, $lines.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
    Write-Output "EVIDENCE written to $evidencePath"
    exit 0
} finally {
    Pop-Location
}
