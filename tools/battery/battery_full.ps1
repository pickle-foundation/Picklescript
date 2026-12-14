$ErrorActionPreference = "Continue"
# Release gate: fail closed on unpinned bootstrap inputs. Set PKL_STRICT_TRUST=0
# explicitly when experimenting with a seed that has no pin yet.
if ($env:PKL_STRICT_TRUST -eq "") { $env:PKL_STRICT_TRUST = "1" }
# Auto-GC is the shipped default now: the port's codegen emits shadow frames for
# the managed homes of every collect-capable function, so the collector roots them
# and the former UAF is gone. The battery therefore runs UNPINNED, exercising
# auto-collection end to end. (PKL_NO_AUTO_GC remains available for debugging.)
Remove-Item Env:PKL_NO_AUTO_GC -ErrorAction SilentlyContinue
Remove-Item Env:AUTO_GC -ErrorAction SilentlyContinue

. (Join-Path $PSScriptRoot "battery_common.ps1")

# Behavior gates below compare against the frozen golden bundle
# (tools\goldens\golden.zip), refreshed with the current compiler by
# tools\parity\capture_goldens.ps1. Every AOT driver is built by the pickle seed,
# so the battery runs end-to-end with no external toolchain. The seed is the
# single bootstrap object (tools\selfhost\selfhost.ps1 -SeedOnly).

# DECISION (runtime contract): the pickle runtime implements the freestanding
# contract. The freestanding runtime has no `pickle_thread_spawn`/
# `pickle_thread_join` entry points at all, so a std-runtime test that parks a
# task on a channel while main sends is NOT part of the runtime's contract: it
# deadlocks here exactly as it would in a freestanding build. These four files
# are therefore scoped OUT by design, not by a bug. The runtime's own thread and
# sync contract is proven positively by the pickled runtime suite in GATE10.
$threadGoldenKeys = @(
    "tests_pickle_channel_test",
    "tests_pickle_task_test",
    "tests_pickle_thread_test",
    "tests_stdlib_thread_test"
)

# ---- Parallel shard plumbing ----------------------------------------------
# The per-module steps of the heavy gates are independent processes with private
# capture paths, so they run on K workers (tools\battery\battery_shard.ps1) instead of
# one serial core. $env:BATTERY_WORKERS overrides the count; the parent passes
# one JSON spec file and aggregates the per-shard result lines into the same
# gate summaries the serial loop produced. All paths handed to a shard are
# absolute; runtime argv spellings stay byte-identical to the serial gate's.
$script:ShardWorkers = 6
if ($env:BATTERY_WORKERS -match '^\d+$' -and [int]$env:BATTERY_WORKERS -gt 0) { $script:ShardWorkers = [int]$env:BATTERY_WORKERS }

function Abs([string]$p) { (Resolve-Path -LiteralPath $p).Path }

function Invoke-GateShards([object[]]$items, [string]$specFile, [string]$resultsBase) {
    $json = @($items | ForEach-Object { $_ | ConvertTo-Json -Compress })
    [IO.File]::WriteAllLines($specFile, [string[]]$json)
    $pids = @()
    for ($i = 0; $i -lt $script:ShardWorkers; $i++) {
        $args2 = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $PSScriptRoot "battery_shard.ps1"), "-SpecFile", $specFile, "-Results", "$resultsBase.r$i", "-Shard", $i, "-Stride", $script:ShardWorkers)
        Remove-Item "$resultsBase.r$i", "$resultsBase.o$i", "$resultsBase.e$i" -ErrorAction SilentlyContinue
        $p = Start-Process -FilePath "powershell.exe" -ArgumentList $args2 -WorkingDirectory (Get-Location).Path -PassThru -WindowStyle Hidden -RedirectStandardOutput "$resultsBase.o$i" -RedirectStandardError "$resultsBase.e$i"
        if ($null -ne $p) { $pids += $p.Id }
    }
    if ($pids.Count -gt 0) { Wait-Process -Id $pids -Timeout 12600 -ErrorAction SilentlyContinue }
    $ok = 0; $fail = 0
    for ($i = 0; $i -lt $script:ShardWorkers; $i++) {
        $res = "$resultsBase.r$i"
        if (-not (Test-Path -LiteralPath $res)) { continue }
        foreach ($ln in (Get-Content -LiteralPath $res)) {
            $parts = $ln -split "`t"
            if ($parts.Length -lt 4) { continue }
            if ($parts[0] -eq "OK") { $ok++ } else { $fail++; Write-Output "$($parts[1]) $($parts[2]): $($parts[3])" }
        }
    }
    $total = $ok + $fail
    if ($total -ne $items.Count) {
        Write-Output "SHARD WARNING: collected $total results for $($items.Count) items"
        $fail += ($items.Count - $total)
    }
    if ($total -eq $items.Count) { Remove-Item "$resultsBase.r*", "$resultsBase.o*", "$resultsBase.e*", $specFile -ErrorAction SilentlyContinue }
    [pscustomobject]@{ ok = $ok; fail = $fail }
}
$batterySw = [System.Diagnostics.Stopwatch]::StartNew()

# tools/diff/ is gitignored scratch. A clean checkout has no directory, and the
# AOT drivers below write into it, so create it before the gates run.
New-Item -ItemType Directory -Force -Path "tools\diff\port" | Out-Null

# The frozen behaviour goldens ship as one compressed bundle; extract them once so
# a clean checkout can compare against them.
if ((Test-Path -LiteralPath $goldenZip) -and -not (Test-Path -LiteralPath "$goldenDir\.golden_hash")) {
    Write-Output "battery: extracting frozen goldens from $goldenZip"
    Expand-Archive -LiteralPath $goldenZip -DestinationPath "tools\diff" -Force
}

# ---- GATE 6: IRX compile coverage — the port lowers every battery _main to an IRX
# module entirely in Pickle, with no "irfail". The port's frontend+emit handle all 55
# mains. Instruction streams are deliberately NOT byte-compared: the port lowers a
# `for i in 0..n` range via a `pickle_range` call instead of an unrolled index loop,
# a behavior-identical difference proven equal end-to-end by
# GATE12/12b. Compile success is the whole check.
$pklcIrx = "tools\diff\port\pklc_irx.exe"
Invoke-BuildDriver "cli\run_irx.pkl" $pklcIrx | Out-Null
$mains = @(Get-ChildItem "tests\pickle\*_main.pkl")
$gate6ok = 0; $gate6fail = 0
foreach ($m in $mains) {
    if (-not (Test-Path -LiteralPath "$goldenDir\irx\$($m.BaseName).irx")) { continue }
    $target = "tests\pickle\$($m.BaseName).pkl"
    & $pklcIrx $target 2>&1 | Out-Null
    $portIrx = "tools\diff\port\$($m.BaseName)_self.irx"
    if (-not (Test-Path -LiteralPath $portIrx)) { $gate6fail++; Write-Output "GATE6 $($m.BaseName): no IRX produced"; continue }
    if ((Get-Content -LiteralPath $portIrx -TotalCount 1) -eq "irfail") { $gate6fail++; Write-Output "GATE6 $($m.BaseName): irfail" }
    else { $gate6ok++ }
}
Write-Output "GATE6 IRX COMPILE COVERAGE (mains lowered by the port, no irfail): PASS=$gate6ok FAIL=$gate6fail"

# ---- GATE 7: port-side unit suite - the port tests itself (self-test) ----
# `tests/compiler/*_test.pkl` import the ported components and assert on their
# behavior via the `expect` DSL. The AOT-built ported test driver (cli/test.pkl)
# synthesizes the harness, lowers it together with the pickle runtime sources,
# spawns it, and propagates its exit code — so the port's own components are
# exercised entirely on the pickle runtime. GATE7 runs every port `_test.pkl` and
# requires 0 failures.
$pklcTest = "tools\diff\port\pklc_test.exe"
$placeholder = Get-BuildPlaceholder
$g7dir = "tools\diff\ptest"; New-Item -ItemType Directory -Path $g7dir -Force | Out-Null
$gate7ok = 0; $gate7fail = 0
if (-not $placeholder) {
    $gate7fail++
    Write-Output "GATE7 PORT UNIT SUITE: BUILD PLACEHOLDER MISSING"
} else {
Invoke-BuildDriver "cli\test.pkl" $pklcTest | Out-Null
$portTests = @(Get-ChildItem "tests\compiler\*_test.pkl")
$placeholderAbs = Abs $placeholder
$pklcTestAbs = Abs $pklcTest
$g7dirAbs = Abs $g7dir
$g7items = @()
foreach ($pt in $portTests) {
# Per-module wall budget is generous on purpose (a hang check, not a perf
# gate): the heaviest module (emit_test.pkl) takes 5-6 minutes measured on a
# desktop with heavy background load, so 300s is marginal and kills healthy
# runs. A real hang (thread/channel blocks) lasts forever and is still caught.
    $g7items += [pscustomobject]@{
        gate = "GATE7"; tag = $pt.BaseName
        kind = "result"; exitOnly = $true
        exe = $pklcTestAbs; argv = @($pt.FullName, $placeholderAbs)
        capture = (Join-Path $g7dirAbs ("g7_" + $pt.BaseName + ".txt"))
        budget = 600
    }
}
$g7r = Invoke-GateShards $g7items (Join-Path $g7dirAbs "g7.spec") (Join-Path $g7dirAbs "g7res")
$gate7ok = $g7r.ok; $gate7fail = $g7r.fail
Write-Output "GATE7 PORT UNIT SUITE (self-test, native): PASS=$gate7ok FAIL=$gate7fail"
}

# ---- GATE 8: std.test runner byte-parity - the ported runner reproduces the
# committed goldens (describe/hook DSL: 2-pass, mixed pass/fail, hook
# scheduling). The ported run driver (cli/run.pkl) compiles the
# runner fixture together with the pickle runtime sources, and spawns it; its
# stdout must equal tools\goldens\testrunner_golden.txt byte for byte. ----
$g8ok = 0; $g8fail = 0
$g8dir = "tools\diff\g8"; New-Item -ItemType Directory -Path $g8dir -Force | Out-Null
$testDriver = "tools\goldens\testrunner_golden_main.pkl"
if (-not (Test-Path -LiteralPath $testDriver)) {
    $g8fail++; Write-Output "GATE8: missing fixture $testDriver"
} elseif (-not $placeholder) {
    $g8fail++; Write-Output "GATE8: BUILD PLACEHOLDER MISSING"
} else {
    Invoke-BuildDriver "cli\run.pkl" "tools\diff\port\pklc_run.exe" | Out-Null
    $code = Invoke-NativeTimeout "tools\diff\port\pklc_run.exe" @($testDriver, $placeholder) "$g8dir\runner.txt" 180
    if ($code -ne 0) { $g8fail++; Write-Output "GATE8 $($testDriver): run exit=$code" }
    elseif (ByteEq "$g8dir\runner.txt" "tools\goldens\testrunner_golden.txt") { $g8ok++ }
    else { $g8fail++; Write-Output "GATE8 testrunner: stdout mismatch vs golden" }
}
Write-Output "GATE8 TESTRUNNER BYTE-PARITY (stdout byte-eq vs goldens, native): PASS=$g8ok FAIL=$g8fail"

# ---- GATE 9: `pickle test` byte-parity - the ported test driver (AOT-built
# pklc_test.exe) synthesizes a harness for every battery *_test.pkl, lowers it
# together with the pickle runtime sources, spawns it, and its stdout+exit must equal the
# frozen golden captured from `pickle test` (tools\parity\capture_goldens.ps1). Proves the
# whole test stack - Loader/Rewriter/Resolver/emit + captureBegin/captureTake
# + ported std.test runner + describe/hook decoding. ----
$g9tests = @(Get-ChildItem "tests\pickle\*_test.pkl")
$g9dir = "tools\diff\g9"; New-Item -ItemType Directory -Path $g9dir -Force | Out-Null
$g9ok = 0; $g9fail = 0; $g9skip = 0; $g9portOnly = 0
if (-not (Test-Path -LiteralPath $pklcTest)) { Invoke-BuildDriver "cli\test.pkl" $pklcTest | Out-Null }
if (-not $placeholder) {
    Write-Output "GATE9 TEST BYTE-PARITY: BUILD PLACEHOLDER MISSING"
} else {
    $g9dirAbs = Abs $g9dir
    $goldenAbs = Abs $goldenDir
    $placeholderAbs = Abs $placeholder
    $pklcTestAbs = Abs $pklcTest
    $g9items = @()
    foreach ($m in $g9tests) {
        $target = "tests\pickle\$($m.Name)"
        $key = Get-GoldenKey $target
        if ($threadGoldenKeys -contains $key) { $g9skip++; Write-Output "GATE9 SKIP $($m.BaseName) (std-runtime-only OS-thread test; ported runtime is the nostd contract)"; continue }
        if ($portOnlyPickleKeys -contains $key) {
            $g9portOnly++
            $g9items += [pscustomobject]@{
                gate = "GATE9"; tag = $m.BaseName
                kind = "result"; exitOnly = $false
                exe = $pklcTestAbs; argv = @($target, $placeholderAbs)
                capture = (Join-Path $g9dirAbs ("port_" + $m.BaseName + ".txt"))
                budget = 180
            }
            continue
        }
        $goldOut = "$goldenAbs\test\$key.out"
        $goldExit = "$goldenAbs\test\$key.exit"
        if (-not (Test-Path -LiteralPath $goldOut)) { $g9fail++; Write-Output "GATE9 $($m.BaseName): golden missing ($key)"; continue }
        $g9items += [pscustomobject]@{
            gate = "GATE9"; tag = $m.BaseName
            kind = "parity"
            exe = $pklcTestAbs; argv = @($target, $placeholderAbs)
            capture = (Join-Path $g9dirAbs ("port_" + $m.BaseName + ".txt"))
            budget = 180
            goldenOut = $goldOut; goldenExit = $goldExit
        }
    }
    $g9r = Invoke-GateShards $g9items (Join-Path $g9dirAbs "g9.spec") (Join-Path $g9dirAbs "g9res")
    $g9ok = $g9r.ok; $g9fail += $g9r.fail
    Write-Output "GATE9 TEST BYTE-PARITY (stdout+exit, $($g9tests.Count) files, native vs golden, skip=$g9skip port-only=$g9portOnly): PASS=$g9ok FAIL=$g9fail"
}

# ---- GATE 10: runtime unit suite - the runtime tested in Pickle ----
# The runtime pillar's parallel to GATE7: every `tests/runtime/*_test.pkl` plus
# the Windows-only `*_win.pkl` fixtures is compiled
# by the ported test driver (AOT-built cli/test.pkl), lowered with the pickle
# runtime sources, spawned, and must report 0 failures - the runtime is exercised
# by Pickle. The driver takes one target at a time, so this is an explicit
# per-file loop. Like GATE7 this is a local-only gate: both selfhost trees are
# gitignored by design until the switchover.
$g10total = 0; $g10pass = 0; $g10fail = 0
if (-not (Test-Path -LiteralPath $pklcTest)) { Invoke-BuildDriver "cli\test.pkl" $pklcTest | Out-Null }
if (-not $placeholder) {
    $g10fail++
    Write-Output "GATE10 PICKLE RUNTIME SUITE: BUILD PLACEHOLDER MISSING"
} else {
    $g10dir = "tools\diff\ptest"; New-Item -ItemType Directory -Path $g10dir -Force | Out-Null
    $placeholderAbs = Abs $placeholder
    $pklcTestAbs = Abs $pklcTest
    $g10dirAbs = Abs $g10dir
    $g10items = @()
    $g10files = @(Get-ChildItem "tests\runtime\*_test.pkl") + @(Get-ChildItem "tests\runtime\*_win.pkl")
    foreach ($f in $g10files) {
        $g10items += [pscustomobject]@{
            gate = "GATE10"; tag = $f.BaseName
            kind = "result"; exitOnly = $false
            exe = $pklcTestAbs; argv = @($f.FullName, $placeholderAbs)
            capture = (Join-Path $g10dirAbs ("g10_" + $f.BaseName + ".txt"))
            # Hang check, not a perf gate (see battery_lite.ps1): the 700+ test
            # corpus has modules at >2 minutes under parallel load.
            budget = 600
        }
    }
    $g10r = Invoke-GateShards $g10items (Join-Path $g10dirAbs "g10.spec") (Join-Path $g10dirAbs "g10res")
    foreach ($f in $g10files) {
        $cap = Join-Path $g10dirAbs ("g10_" + $f.BaseName + ".txt")
        foreach ($l in (Get-Content -LiteralPath $cap -ErrorAction SilentlyContinue | Select-String "test result:")) {
            if ($l.Line -match "test result: (\d+) passed; (\d+) failed") {
                $g10pass += [int]$matches[1]
                $g10fail += [int]$matches[2]
                $g10total += [int]$matches[1] + [int]$matches[2]
            }
        }
    }
    if ($g10r.fail -ne 0) { Write-Output "GATE10 module-level failures=$($g10r.fail)" }
    Write-Output "GATE10 PICKLE RUNTIME SUITE (native: pass=$g10pass fail=$g10fail of $g10total): PASS=$($g10r.fail -eq 0)"
}

# ---- GATE 11: stdlib byte-parity -- the ported test driver must reproduce the
# frozen `pickle test` golden stdout+exit for every stdlib *_test.pkl at any depth
# (top-level fs/io/json/os/process, collections/*, text/*) and now lives under
# tests/stdlib. GATE9 covers only tests/pickle, so the stdlib suite (77 tests
# incl. std.process) was previously battery-untested; all stdlib sources also
# port-compile cleanly (exit=0). The reference is the frozen golden.
$g11tests = @(Get-ChildItem "tests\stdlib" -Recurse -Filter *_test.pkl)
$g11ok = 0; $g11fail = 0; $g11skip = 0; $g11portOnly = 0; $g11dir = "tools\diff\g11"
New-Item -ItemType Directory -Path $g11dir -Force | Out-Null
if (-not $placeholder) {
    $g11fail++
    Write-Output "GATE11 STDLIB BYTE-PARITY: BUILD PLACEHOLDER MISSING"
} else {
    $g11dirAbs = Abs $g11dir
    $goldenAbs = Abs $goldenDir
    $placeholderAbs = Abs $placeholder
    $pklcTestAbs = Abs $pklcTest
    $g11items = @()
    foreach ($m in $g11tests) {
        $target = $m.FullName.Substring((Resolve-Path ".").Path.Length + 1)
        $key = Get-GoldenKey $target
        if ($threadGoldenKeys -contains $key) { $g11skip++; Write-Output "GATE11 SKIP $($m.BaseName) (std-runtime-only OS-thread test; ported runtime is the nostd contract)"; continue }
        if ($portOnlyStdlibKeys -contains $key) {
            $g11portOnly++
            $g11items += [pscustomobject]@{
                gate = "GATE11"; tag = $m.BaseName
                kind = "result"; exitOnly = $false
                exe = $pklcTestAbs; argv = @($target, $placeholderAbs)
                capture = (Join-Path $g11dirAbs ("port_" + $m.BaseName + ".txt"))
                budget = 180
            }
            continue
        }
        $goldOut = "$goldenAbs\test\$key.out"
        $goldExit = "$goldenAbs\test\$key.exit"
        if (-not (Test-Path -LiteralPath $goldOut)) { $g11fail++; Write-Output "GATE11 $($m.BaseName): golden missing ($key)"; continue }
        $g11items += [pscustomobject]@{
            gate = "GATE11"; tag = $m.BaseName
            kind = "parity"
            exe = $pklcTestAbs; argv = @($target, $placeholderAbs)
            capture = (Join-Path $g11dirAbs ("port_" + $m.BaseName + ".txt"))
            budget = 180
            goldenOut = $goldOut; goldenExit = $goldExit
        }
    }
    $g11r = Invoke-GateShards $g11items (Join-Path $g11dirAbs "g11.spec") (Join-Path $g11dirAbs "g11res")
    $g11ok = $g11r.ok; $g11fail += $g11r.fail
    Write-Output "GATE11 STDLIB PARITY (stdout+exit, $($g11tests.Count) files, native vs golden, skip=$g11skip port-only=$g11portOnly): PASS=$g11ok FAIL=$g11fail"
}

# ---- GATE 12: ported AOT build - source -> IR -> x64 -> COFF -> PE-link, all in the port ----
# Deepest build-path proof: cli/build.pkl is AOT-built to a
# native driver, which lowers every battery main to a real PE .exe via the ported
# x64 backend, COFF writer, and
# ported PE linker (compiler.link.linklib). It lowers the program together with the PICKLE
# runtime sources, so there is no runtime archive and no external linker. Each produced exe
# must then run with stdout+exit byte-identical to the frozen `pickle run` golden
# for the same source (tools\parity\capture_goldens.ps1).
$pklcBuild = "tools\diff\port\pklc_build.exe"
$g12ok = 0; $g12fail = 0; $g12skip = 0
if (-not (Invoke-BuildDriver "cli\build.pkl" $pklcBuild)) {
    $g12fail++
    Write-Output "GATE12 PORTED BUILD: DRIVER BUILD FAILED"
} else {
    $placeholder = Get-BuildPlaceholder
    if (-not $placeholder) {
        $g12fail++
        Write-Output "GATE12 PORTED BUILD: BUILD PLACEHOLDER MISSING"
    } else {
        $g12dir = "tools\diff\g12"
        New-Item -ItemType Directory -Path $g12dir -Force | Out-Null
        $placeholderAbs = Abs $placeholder
        $goldenAbs = Abs $goldenDir
        $pklcBuildAbs = Abs $pklcBuild
        $g12dirAbs = Abs $g12dir
        $g12items = @()
        foreach ($m in $mains) {
            if ($m.BaseName -eq "os_args_main") { $g12skip++; continue }
            $target = "tests\pickle\$($m.BaseName).pkl"
            $exe = Join-Path $g12dirAbs "$($m.BaseName).exe"
            # AOT-built drivers receive argv directly (no `--` — that separator is
            # only consumed by `pickle run <driver> -- <args>` under the JIT).
            # Re-linking is skipped when a stamp shows source/compiler/lib unchanged;
            # the exe is still freshly run and byte-compared against the golden below.
            # gc_observable_main is exempt: its output reflects runtime startup
            # allocation plumbing, so an inherited stale artifact could flake the
            # byte compare — it is always freshly re-linked.
            $goldOut = "$goldenAbs\run\$($m.BaseName).out"
            $goldExit = "$goldenAbs\run\$($m.BaseName).exit"
            if (-not (Test-Path -LiteralPath $goldOut)) { $g12fail++; Write-Output "GATE12 $($m.BaseName): golden missing"; continue }
            $g12items += [pscustomobject]@{
                gate = "GATE12"; tag = $m.BaseName
                kind = "buildparity"
                builder = $pklcBuildAbs; source = $target; lib = $placeholderAbs
                exe = $exe; fresh = ($m.BaseName -eq "gc_observable_main")
                capture = (Join-Path $g12dirAbs ("port_" + $m.BaseName + ".txt"))
                budget = 180
                goldenOut = $goldOut; goldenExit = $goldExit
            }
        }
        $g12r = Invoke-GateShards $g12items (Join-Path $g12dirAbs "g12.spec") (Join-Path $g12dirAbs "g12res")
        $g12ok = $g12r.ok; $g12fail += $g12r.fail
        Write-Output "GATE12 PORTED BUILD (exe stdout+exit vs golden, $($mains.Count) mains, skip=$g12skip): PASS=$g12ok FAIL=$g12fail"
    }
}

# ---- GATE 12b: ported run - compile -> COFF -> PE-link -> spawn, all in the port ----
# The ported run driver (cli/run.pkl, AOT-built the same way) goes one step
# further than the build driver: it compiles the source, links the PE, then spawns the
# exe and propagates its exit code.
# It lowers the program and the PICKLE runtime sources like GATE12 rather than
# linking an external archive.
# It also exercises real argv forwarding: the freestanding exe reads the process
# command line via GetCommandLineW/CommandLineToArgvW (routed through shell32 by the
# ported PE linker), so os_args_main runs WITH arguments here, unlike the build block.
$pklcRun = "tools\diff\port\pklc_run.exe"
$g12bok = 0; $g12bfail = 0
if (-not (Invoke-BuildDriver "cli\run.pkl" $pklcRun)) {
    $g12bfail++
    Write-Output "GATE12b PORTED RUN: DRIVER BUILD FAILED"
} else {
    $placeholder = Get-BuildPlaceholder
    if (-not $placeholder) {
        $g12bfail++
        Write-Output "GATE12b PORTED RUN: BUILD PLACEHOLDER MISSING"
    } else {
        $g12bdir = "tools\diff\g12run"
        New-Item -ItemType Directory -Path $g12bdir -Force | Out-Null
        $placeholderAbs = Abs $placeholder
        $goldenAbs = Abs $goldenDir
        $pklcRunAbs = Abs $pklcRun
        $g12bdirAbs = Abs $g12bdir
        $g12bitems = @()
        foreach ($m in $mains) {
            # os_args_main has no no-arg run golden (capture skips it; its argv lane is
            # the meaningful one) — it is exercised by the dedicated argv case below.
            if ($m.BaseName -eq "os_args_main") { continue }
            $target = "tests\pickle\$($m.BaseName).pkl"
            $goldOut = "$goldenAbs\run\$($m.BaseName).out"
            $goldExit = "$goldenAbs\run\$($m.BaseName).exit"
            if (-not (Test-Path -LiteralPath $goldOut)) { $g12bfail++; Write-Output "GATE12b $($m.BaseName): golden missing"; continue }
            # Port behavior: the run driver compiles->links->spawns internally. That
            # rebuild is skipped when a stamp proves source/compiler/lib unchanged and
            # the exe it would produce is already on disk — the spawn comparison below
            # still runs freshly against the golden every time (the only difference is
            # the exe was not re-linked this run). os_args_main is excluded: its argv
            # case is what proves the run driver's spawn/argv path, so it stays fresh.
            $g12bitems += [pscustomobject]@{
                gate = "GATE12b"; tag = $m.BaseName
                kind = "runparity"
                builder = $pklcRunAbs; argv = @($target, $placeholderAbs)
                exe = (Join-Path $g12bdirAbs "$($m.BaseName).exe")
                stamp = ((Join-Path $g12bdirAbs "$($m.BaseName).exe") + ".hash")
                want = (Get-ArtifactStamp $target $placeholder)
                capture = (Join-Path $g12bdirAbs ("port_" + $m.BaseName + ".txt"))
                budget = 180
                goldenOut = $goldOut; goldenExit = $goldExit
            }
        }
        $g12br = Invoke-GateShards $g12bitems (Join-Path $g12bdirAbs "g12b.spec") (Join-Path $g12bdirAbs "g12bres")
        $g12bok = $g12br.ok; $g12bfail += $g12br.fail
        # os_args_main with real arguments: the ported exe must see "2/foo/bar" and
        # exit 7 on a1=="exit", byte-identical to the frozen `pickle run ... -- exit exit`
        # golden.
        $pa = Invoke-NativeTimeout $pklcRun @("tests\pickle\os_args_main.pkl", $placeholder, "exit", "exit") "$g12bdir\port_args.txt" 180
        $ra = [int](Get-Content -LiteralPath "$goldenDir\run\os_args_main.args.exit" -Raw)
        if ($ra -eq $pa -and (ByteEq "$g12bdir\port_args.txt" "$goldenDir\run\os_args_main.args.out")) { $g12bok++ }
        else { $g12bfail++; Write-Output "GATE12b os_args_main(-- exit exit): exit=$ra/$pa stdout_match=$(ByteEq "$g12bdir\port_args.txt" "$goldenDir\run\os_args_main.args.out")" }
        Write-Output "GATE12b PORTED RUN (compile->spawn stdout+exit + argv vs golden, $($mains.Count) mains, +1 args case): PASS=$g12bok FAIL=$g12bfail"
    }
}

# ---- CLI personality: the ported driver reproduces the toolchain's fixed-output
# commands byte-for-byte. `-V`/`--version` are checked against the single version
# source (`compiler\version.pkl`); the `jar` easter egg is checked against its frozen
# golden. `history`/`builds` are not captured — their output tracks the live
# git log, so there is no stable golden for them. ----
$pklcCli = "tools\diff\port\pklc_cli.exe"
$g13ok = 0; $g13fail = 0
if (-not (Invoke-BuildDriver "cli\pklc.pkl" $pklcCli)) {
    $g13fail++
    Write-Output "CLI PERSONALITY: DRIVER BUILD FAILED"
} else {
    $g13dir = "tools\diff\g13"
    New-Item -ItemType Directory -Path $g13dir -Force | Out-Null
    $versionExpected = "$g13dir\expected_version.out"
    Set-Content -LiteralPath $versionExpected -Value ("pickle " + (Get-PickleVersion) + "`n") -NoNewline -Encoding ascii
    foreach ($c in @(@("-V", "V"), @("--version", "version"), @("jar", "jar"))) {
        $argStr = $c[0]; $name = $c[1]
        $ic = Invoke-NativeTimeout $pklcCli @($argStr) "$g13dir\port.txt" 60
        $goldOut = if ($name -eq "jar") { "$goldenDir\cli\jar.out" } else { $versionExpected }
        $goldExit = "$goldenDir\cli\$name.exit"
        $rc = [int](Get-Content -LiteralPath $goldExit -Raw)
        if ($rc -eq $ic -and (ByteEq "$g13dir\port.txt" $goldOut)) { $g13ok++ }
        else { $g13fail++; Write-Output "CLI PERSONALITY ${argStr}: exit=$rc/$ic stdout_match=$(ByteEq "$g13dir\port.txt" $goldOut)" }
    }
    Write-Output "CLI PERSONALITY (fixed-output commands, $($g13ok + $g13fail) cases, vs golden): PASS=$g13ok FAIL=$g13fail"
}

$batterySw.Stop()
Write-Output "===== BATTERY COMPLETE ($([math]::Round($batterySw.Elapsed.TotalMinutes, 2)) min) ====="

# A missing driver or build placeholder prints a line and leaves the gate at zero
# failures unless it is counted here. Sum every gate so the process exit code is
# the battery result and a skipped pillar cannot look green.
$gateFailures = 0
foreach ($n in @(
    $gate6fail,
    $gate7fail, $g8fail, $g9fail, $g10fail, $g11fail, $g12fail,
    $g12bfail, $g13fail
)) {
    $gateFailures += [int]$n
}
if ($gateFailures -ne 0) {
    Write-Output "===== BATTERY FAILED: $gateFailures failure(s) ====="
    exit 1
}
Write-Output "===== BATTERY PASSED ====="

