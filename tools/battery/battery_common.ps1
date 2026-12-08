# Shared helpers for tools/battery/battery_full.ps1 and tools/battery/battery_prep.ps1.
#
# Fast byte-equality via SHA256, content-hash stamps for incremental driver
# rebuilds and oracle regeneration, and the reseeding logic both scripts use.

# The Rust cli is the bootstrap/genesis tool and the behaviour oracle. It is not
# required once a pickle seed exists and the oracles are frozen, so a missing cli
# is not an error here; callers that truly need it check Test-Path themselves.
$batteryCommonCli = "target\debug\pickle-cli.exe"
if (Test-Path -LiteralPath $batteryCommonCli) { $batteryCommonCli = (Resolve-Path $batteryCommonCli).Path }

# Pickle self-host seed: a pickled `build` driver (cli\build.pkl compiled by
# the pickle toolchain, so it runs on the PICKLE runtime). Every program object
# already carries its whole import closure, including the runtime prelude, so
# there is no runtime archive to build or link. When the seed exists, every AOT
# driver below is built by the seed instead of the Rust cli, so Rust leaves the
# driver loop. Create the seed once with `tools\selfhost\selfhost.ps1` (genesis); delete
# it to fall back to the Rust cli. Absence of the seed keeps the old behaviour.
$selfhostSeed = "tools\selfhost\seed.exe"
# The seed is a checked-in executable that the battery runs. A swapped seed would
# silently become the compiler for every driver, so its SHA-256 is pinned in a
# tracked file beside it and checked before the first use. `PKL_STRICT_TRUST=1`
# (set by battery_full.ps1) turns a missing seed or pin into a failure; without
# it a missing seed still selects the Rust provider, but a seed that is present
# must match its pin.
$selfhostSeedPin = [System.IO.Path]::ChangeExtension($selfhostSeed, ".sha256")
$script:TrustStrict = ($env:PKL_STRICT_TRUST -eq "1")
# The drivers keep the historical second argv slot for the gate scripts, but
# the runtime prelude is embedded now, so the value is never read.
$ignoredRuntimeArg = "none"

function Get-FileSha256([string]$path) {
    if (Test-Path -LiteralPath $path) { (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant() } else { "" }
}

# Verify a pinned executable before it is run. Returns $false only when the file
# exists and the pin is present but the bytes differ (or the pin is malformed);
# a missing file is the caller's policy decision, signalled as $true.
function Test-PinnedInput([string]$path, [string]$pin, [string]$label) {
    if (-not (Test-Path -LiteralPath $path)) { return $true }
    if (-not (Test-Path -LiteralPath $pin)) {
        if ($script:TrustStrict) {
            Write-Host "FAIL trust: no pin for $label ($pin); strict mode refuses unpinned executables"
            return $false
        }
        Write-Host "WARN trust: no pin for $label; run tools\selfhost\selfhost.ps1 -PinSeed to record one"
        return $true
    }
    $want = ((Get-Content -LiteralPath $pin -Raw) -replace '\s', '').ToLowerInvariant()
    if ($want -notmatch '^[0-9a-f]{64}$') {
        Write-Host "FAIL trust: malformed pin for $label ($pin)"
        return $false
    }
    $got = Get-FileSha256 $path
    if ($got -ne $want) {
        Write-Host "FAIL trust: $label hash $got does not match pinned $want"
        return $false
    }
    $true
}

function Test-SelfHostSeed {
    if (-not (Test-Path -LiteralPath $selfhostSeed)) {
        if ($script:TrustStrict) {
            Write-Host "FAIL trust: no self-host seed and strict mode requires one"
            throw "selfhost seed absent in strict mode"
        }
        return $false
    }
    if (-not (Test-PinnedInput $selfhostSeed $selfhostSeedPin "self-host seed")) {
        throw "self-host seed failed its pinned-hash check; refusing to run it"
    }
    $true
}

# Run a native command with its output discarded, leaving the caller's
# $ErrorActionPreference untouched. Under "Stop" a native stderr line forwarded via
# 2>&1 would otherwise become a terminating error record before the exit code is seen.
function Invoke-NativeQuiet([string]$exe, [string[]]$argv) {
    $saved = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & $exe @argv 2>&1 | Out-Null
    $code = $LASTEXITCODE
    $ErrorActionPreference = $saved
    $code
}

# Run a native exe to completion or until `timeoutSec` elapses, writing its stdout
# VERBATIM (raw bytes, no re-encoding) to `outPath` and discarding stderr. On timeout
# the WHOLE process tree is killed (the AOT run/test drivers spawn a linked child that
# would otherwise be orphaned and keep the pipe open) and the sentinel 124 is returned.
#
# This exists because a mis-compiled or contract-divergent program can hang: e.g. the
# ported runtime implements the nostd single-thread contract, so a program that blocks
# on a channel from an inline `thread_spawn` body never wakes. Without a bound, that
# stalls the entire battery.
$script:NativeTimeoutExit = 124
function Invoke-NativeTimeout([string]$exe, [string[]]$argv, [string]$outPath, [int]$timeoutSec) {
    # The capture file must be absolute: [IO.File]::Create resolves relative paths
    # against [Environment]::CurrentDirectory, which Set-Location (and any launcher
    # script) leaves untouched, so a battery started from another tree would silently
    # write every capture out of repo and ByteEq would fail everywhere.
    if (-not [System.IO.Path]::IsPathRooted($outPath)) { $outPath = Join-Path (Get-Location).Path $outPath }
    if (Test-Path -LiteralPath $outPath) { Remove-Item -LiteralPath $outPath -Force }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = (Resolve-Path -LiteralPath $exe).Path
    $psi.Arguments = (($argv | ForEach-Object { '"' + ($_ -replace '"', '\"') + '"' }) -join " ")
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.WorkingDirectory = (Get-Location).Path
    $proc = [System.Diagnostics.Process]::Start($psi)
    $outFs = [System.IO.File]::Create($outPath)
    # Keep stderr beside the capture. Fatal runtime paths (raw-allocation OOM,
    # shadow out-of-order pop) write there and then exit 1 with an empty stdout,
    # which used to be indistinguishable from a lowering failure. Byte-compare
    # gates still read only $outPath, so the extra file is inert on success.
    $errFs = [System.IO.File]::Create("$outPath.stderr")
    $copyOut = $proc.StandardOutput.BaseStream.CopyToAsync($outFs)
    $copyErr = $proc.StandardError.BaseStream.CopyToAsync($errFs)
    $timedOut = -not $proc.WaitForExit($timeoutSec * 1000)
    if ($timedOut) {
        & taskkill /PID $proc.Id /T /F 2>&1 | Out-Null
        $proc.WaitForExit(5000) | Out-Null
    }
    try { $copyOut.Wait(5000) | Out-Null } catch { }
    try { $copyErr.Wait(5000) | Out-Null } catch { }
    $code = if ($timedOut) { $script:NativeTimeoutExit } else { $proc.ExitCode }
    $outFs.Dispose()
    $errFs.Dispose()
    $proc.Dispose()
    $code
}

# Byte equality without the old per-byte PowerShell loop: cheap length check
# first, then a SHA256 over each file's bytes.
function ByteEq([string]$a, [string]$b) {
    if (-not (Test-Path -LiteralPath $a)) { return $false }
    if (-not (Test-Path -LiteralPath $b)) { return $false }
    $fa = Get-Item -LiteralPath $a
    $fb = Get-Item -LiteralPath $b
    if ($fa.Length -ne $fb.Length) { return $false }
    (Get-FileHash -LiteralPath $a -Algorithm SHA256).Hash -ieq (Get-FileHash -LiteralPath $b -Algorithm SHA256).Hash
}

# The toolchain version has exactly one source of truth: compiler\version.pkl.
# Gates that check `-V` build their expected bytes from it instead of pinning a
# second copy of the version in PowerShell.
function Get-PickleVersion {
    $path = Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) "compiler\version.pkl"
    $src = Get-Content -LiteralPath $path -Raw
    if ($src -notmatch 'const\s+VERSION:\s*string\s*=\s*"([^"]+)"') {
        throw "cannot read VERSION from $path"
    }
    $Matches[1]
}

# Incremental SHA256 over a set of files, sorted by relative path so the result
# is stable across runs on the same tree content. The Rust cli is deliberately NOT
# folded in: these hashes gate driver/artifact rebuilds and must be identical whether
# or not a Rust toolchain is present (a Rust-free checkout with a pickle seed reuses
# the same stamps). Provider identity is folded in explicitly where it matters.
function Get-TreeHash([string[]]$dirs) {
    # Hash only git-tracked *.pkl under $dirs. Untracked scratch (editor dumps, debug
    # probes) left in a source tree must not perturb the stamp, and the tracked set is
    # exactly what a clean checkout has. Line endings are normalised too: git stores LF
    # but a Windows working tree is CRLF, and both must hash the same.
    $root = (Resolve-Path ".").Path
    $pairs = @()
    foreach ($f in (git ls-files -- "*.pkl")) {
        $norm = $f -replace '/', '\'
        foreach ($d in $dirs) {
            $dn = $d.TrimEnd('\')
            if ($norm.StartsWith($dn + '\')) { $pairs += $norm; break }
        }
    }
    $hasher = [System.Security.Cryptography.SHA256]::Create()
    foreach ($rel in ($pairs | Sort-Object -Unique)) {
        $full = Join-Path $root $rel
        if (Test-Path -LiteralPath $full) {
            $text = [System.IO.File]::ReadAllText($full).Replace("`r`n", "`n")
            $bytes = [System.Text.Encoding]::UTF8.GetBytes($text)
            $null = $hasher.TransformBlock($bytes, 0, $bytes.Length, $null, 0)
        }
    }
    $null = $hasher.TransformFinalBlock([byte[]]@(), 0, 0)
    [BitConverter]::ToString($hasher.Hash).Replace("-", "").ToLowerInvariant()
}

# Content hash that gates oracle regeneration in tools/battery/battery_prep.ps1: every
# input the oracles are derived from (the self trees, the battery, the stdlib the
# ported drivers import, and the Rust compiler binary that produces the oracles).
$batteryPrepDirs = @("compiler", "cli", "runtime", "stdlib", "tests\pickle")

# Source trees embedded in the AOT drivers (compiler + cli + runtime + stdlib
# imports). The runtime prelude is compiled into every driver, so a runtime edit
# must invalidate the driver stamp; omitting it reused a driver from before the
# collector fix and timed the behavior lane out on the old collector.
$batteryDriverDirs = @("compiler", "cli", "runtime", "stdlib")

function Get-PrepHash { Get-TreeHash $batteryPrepDirs }

function Get-DriverHash { Get-TreeHash $batteryDriverDirs }

# Inputs the frozen IR/IRX/lex oracles are derived from: the 13 self targets
# (compiler + cli) and the battery sources the lex oracles cover.
# runtime is included: cli/main (a self target) imports runtime.* sources,
# so those modules are compiled into its IR - a runtime edit shifts its fn indices
# and must regenerate the oracle. stdlib stays excluded: no oracle depends on it.
$batteryOracleDirs = @("compiler", "cli", "runtime", "tests\pickle")

function Get-OracleHash { Get-TreeHash $batteryOracleDirs }

# Frozen BEHAVIOUR goldens (run/test/irx/cli) committed as tools\goldens\golden.zip and
# captured by tools\parity\capture_goldens.ps1. They are keyed by the sources they are taken
# from (the battery mains and the stdlib test suite), NOT by the Rust cli: once frozen
# they let the battery compare port behaviour without a Rust toolchain.
$batteryGoldenDirs = @("tests\pickle", "stdlib", "tests\stdlib", "tests\uncaught")
$goldenDir = "tools\diff\golden"
$goldenZip = "tools\goldens\golden.zip"

function Get-GoldenHash { Get-TreeHash $batteryGoldenDirs }

# Stable filesystem key for a golden's target path: `tests\pickle\foo_test.pkl`
# becomes `tests_pickle_foo_test`. The `test` goldens embed the very path string
# they were keyed on, so callers must pass the same spelling used at capture.
function Get-GoldenKey([string]$path) {
    $p = $path -replace '\\', '/'
    if ($p.EndsWith(".pkl")) { $p = $p.Substring(0, $p.Length - 4) }
    if ($p.StartsWith("./")) { $p = $p.Substring(2) }
    ($p -replace '[/:]', '_')
}

# Stdlib tests the Rust oracle cannot compile: the port's stdlib has diverged
# (optional-member access, port-only crypto/tls/http helpers). GATE11 runs these
# as behavior checks (exit 0 + 0 failed) instead of byte parity, and
# capture_goldens.ps1 leaves them out.
$portOnlyStdlibKeys = @(
    "tests_stdlib_cli_test",
    "tests_stdlib_crypto_test",
    "tests_stdlib_net_test",
    "tests_stdlib_time_test",
    "tests_stdlib_tls_test",
    "tests_stdlib_net_http_test",
    "tests_stdlib_net_websocket_test"
)

# Battery tests the Rust 0.1.0 oracle cannot compile: they exercise language
# features the port has added since the oracle was frozen (default arguments,
# list/string/option methods, spread and tuple writes). GATE9 runs these as
# behavior checks (exit 0 and zero failures) instead of byte parity, and
# capture_goldens.ps1 leaves them out.
$portOnlyPickleKeys = @(
    "tests_pickle_default_args_test",
    "tests_pickle_empty_literal_test",
    "tests_pickle_fs_paths_test",
    "tests_pickle_generic_property_test",
    "tests_pickle_iface_property_test",
    "tests_pickle_iteration_wildcard_test",
    "tests_pickle_len_borrow_test",
    "tests_pickle_list_access_test",
    "tests_pickle_list_aggregate_test",
    "tests_pickle_list_contains_test",
    "tests_pickle_list_enumerate_zip_test",
    "tests_pickle_list_find_index_partition_test",
    "tests_pickle_list_fold_test",
    "tests_pickle_list_intersperse_dedup_test",
    "tests_pickle_list_join_test",
    "tests_pickle_list_map_filter_test",
    "tests_pickle_list_produce_test",
    "tests_pickle_list_query_test",
    "tests_pickle_list_reduce_test",
    "tests_pickle_list_slice_test",
    "tests_pickle_list_transform_test",
    "tests_pickle_list_while_test",
    "tests_pickle_map_clear_test",
    "tests_pickle_map_merge_test",
    "tests_pickle_option_expect_test",
    "tests_pickle_option_filter_tolist_test",
    "tests_pickle_option_map_or_test",
    "tests_pickle_option_methods_test",
    "tests_pickle_spread_ctor_test",
    "tests_pickle_spread_more_test",
    "tests_pickle_string_compare_test",
    "tests_pickle_string_format_test",
    "tests_pickle_string_methods_test",
    "tests_pickle_string_replace_first_test",
    "tests_pickle_string_split_whitespace_test",
    "tests_pickle_string_strip_test",
    "tests_pickle_string_trim_lines_test",
    "tests_pickle_tuple_index_test",
    "tests_pickle_tuple_write_test"
)

# Build an AOT driver unless a stamp next to it proves the embedded sources are
# unchanged since it was last built. Returns $true when the exe exists afterwards.
# The stamp folds in the build provider (self-host seed vs Rust cli), so switching
# between them invalidates stale drivers instead of reusing the wrong runtime.
function Invoke-BuildDriver([string]$src, [string]$out) {
    $stamp = "$out.hash"
    if (Test-SelfHostSeed) {
        # The seed's own bytes are an input too: a compiler change rebuilds the
        # seed, and omitting it here would pin drivers built by the previous one.
        $want = (Get-DriverHash) + "|selfhost:" + (Get-FileHash -LiteralPath $selfhostSeed -Algorithm SHA256).Hash
    } else {
        $provider = ""
        if (Test-Path -LiteralPath $batteryCommonCli) { $provider = "|rust:" + (Get-FileHash -LiteralPath $batteryCommonCli -Algorithm SHA256).Hash }
        $want = (Get-DriverHash) + $provider
    }
    if ((Test-Path -LiteralPath $out) -and (Test-Path -LiteralPath $stamp) -and ((Get-Content -LiteralPath $stamp -Raw).Trim() -eq $want)) {
        return $true
    }
    # Remove any previous artefact first: a build tool can exit 0 having written
    # nothing (mis-typed target, unresolved import), and stamping over a stale exe
    # would then silently pin the WRONG driver for every later gate. With the exe
    # gone a failed build returns $false and is retried instead of masked.
    if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Force }
    if (Test-SelfHostSeed) {
        $null = Invoke-NativeQuiet $selfhostSeed @($src, $ignoredRuntimeArg, $out)
    } else {
        $null = Invoke-NativeQuiet $batteryCommonCli @("build", $src, "-o", $out)
    }
    if (Test-Path -LiteralPath $out) {
        Set-Content -LiteralPath $stamp -Value $want -NoNewline
        return $true
    }
    return $false
}

# Stamp for a ported-build artifact (an exe produced by pklc_build / pklc_run):
# the ported compiler tree hash plus hashes of the belt-and-suspenders inputs the
# artifact is derived from (the .pkl source and the runtime link archive). When the
# stamp matches, the exe on disk is byte-stable from last run, so the expensive
# compile+link can be skipped and only the run-vs-oracle comparison repeated.
function Get-ArtifactStamp([string]$source, [string]$lib) {
    $h = @()
    $h += Get-DriverHash
    if (Test-Path -LiteralPath $source) { $h += (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash }
    if (Test-Path -LiteralPath $lib) { $h += (Get-FileHash -LiteralPath $lib -Algorithm SHA256).Hash }
    ($h -join "|")
}

# Builds $out from $source against $lib via $builder ($pklc_build or $pklc_run)
# unless a stamp shows the inputs unchanged. Returns $true when $out exists.
function Invoke-Artifact([string]$builder, [string]$source, [string]$lib, [string]$out) {
    $stamp = "$out.hash"
    $want = Get-ArtifactStamp $source $lib
    if ((Test-Path -LiteralPath $out) -and (Test-Path -LiteralPath $stamp) -and ((Get-Content -LiteralPath $stamp -Raw).Trim() -eq $want)) {
        return $true
    }
    $rc = Invoke-NativeQuiet $builder @($source, $lib, $out)
    if ($rc -eq 0 -and (Test-Path -LiteralPath $out)) {
        Set-Content -LiteralPath $stamp -Value $want -NoNewline
        return $true
    }
    return $false
}

# The runtime prelude is embedded in every program object, so there is no
# archive to build. The drivers keep the historical second argv slot for the
# gate scripts, but it is never read. Returning an existing file keeps the
# battery's `Abs` calls and artifact stamps working without inventing a
# zero-byte artefact.
function Get-BuildPlaceholder([string]$Platform = "win") {
    "picklescript.toml"
}
