# pklc_bundle.ps1 - build and append the embedded source bundle.
#
# The release compiler carries a `PKLSRCB1` blob of `picklescript.toml`,
# `runtime/`, and `stdlib/` after its own image, followed by a 48-byte
# `PKLSRC01` footer: `[sha256 32][length 8 LE][magic 8]`. The driver extracts
# the blob once to a content-addressed cache and points the frontend at it, so
# a release archive can be a single executable.
#
# Usage:
#   # print the bundle hash
#   powershell -NoProfile -File tools\release\pklc_bundle.ps1
#
#   # rewrite the compiled-in constant in the drivers
#   powershell -NoProfile -File tools\release\pklc_bundle.ps1 -UpdateSource cli\pklc.pkl,cli\main.pkl
#
#   # append the blob to a built executable
#   powershell -NoProfile -File tools\release\pklc_bundle.ps1 -Mode append -Exe dist\pklc.exe -Out out\pklc.exe
#
#   # check an executable's footer against the tree
#   powershell -NoProfile -File tools\release\pklc_bundle.ps1 -Mode verify -Exe out\pklc.exe

param(
    [ValidateSet("hash", "append", "verify")]
    [string]$Mode = "hash",
    [string]$Exe = "",
    [string]$Out = "",
    [string[]]$UpdateSource = @(),
    [string[]]$CheckSource = @()
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)

# `powershell -File` passes `a,b` as one literal argument rather than an array.
$UpdateSource = @($UpdateSource | ForEach-Object { $_ -split "," } | Where-Object { $_ -ne "" })
$CheckSource = @($CheckSource | ForEach-Object { $_ -split "," } | Where-Object { $_ -ne "" })

function Get-RelativeBundlePath([string]$Full) {
    $rel = $Full.Substring($Root.Length)
    $rel = $rel.TrimStart([char[]]@('\', '/'))
    $rel -replace '\\', '/'
}

function Test-BundlePath([string]$Rel) {
    if ($Rel -eq "") { return $false }
    foreach ($part in ($Rel -split '/')) {
        if ($part -eq "" -or $part -eq "." -or $part -eq "..") { return $false }
        if ($part -match '[:]') { return $false }
        foreach ($c in $part.ToCharArray()) {
            if ([int]$c -lt 32 -or [int]$c -eq 127) { return $false }
        }
    }
    $true
}

function Get-Bundle {
    # The extracted tree holds only runtime/ and stdlib/. Its manifest must not
    # name the checkout-only crates: the frontend lets the bundle map win, so a
    # `cli` or `compiler` entry here would shadow the checkout's real sources.
    $manifest = "[workspace]`nmembers = [`n    { name = `"runtime`", path = `"runtime`" },`n    { name = `"std`", path = `"stdlib`" },`n]`n"
    $rels = New-Object System.Collections.Generic.List[string]
    $byRel = @{}
    $byRel["picklescript.toml"] = [Text.Encoding]::UTF8.GetBytes($manifest)
    $rels.Add("picklescript.toml")

    foreach ($tree in @("runtime", "stdlib")) {
        $dir = Join-Path $Root $tree
        Get-ChildItem -LiteralPath $dir -Recurse -File | ForEach-Object {
            $rel = Get-RelativeBundlePath $_.FullName
            if (-not (Test-BundlePath $rel)) {
                throw "unsafe bundle path: $rel"
            }
            if ($byRel.ContainsKey($rel)) {
                throw "duplicate bundle path: $rel"
            }
            $byRel[$rel] = [IO.File]::ReadAllBytes($_.FullName)
            $rels.Add($rel)
        }
    }

    $sorted = $rels.ToArray()
    [Array]::Sort($sorted, [System.StringComparer]::Ordinal)

    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)
    try {
        $bw.Write([Text.Encoding]::ASCII.GetBytes("PKLSRCB1"))
        $bw.Write([uint32]$sorted.Length)
        foreach ($rel in $sorted) {
            $data = $byRel[$rel]
            $pathBytes = [Text.Encoding]::UTF8.GetBytes($rel)
            $bw.Write([uint32]$pathBytes.Length)
            $bw.Write([uint32]$data.Length)
            $bw.Write($pathBytes)
            $bw.Write($data)
        }
        $bw.Flush()
        $ms.ToArray()
    }
    finally {
        $bw.Dispose()
        $ms.Dispose()
    }
}

function Get-BundleHash([byte[]]$Blob) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $digest = $sha.ComputeHash($Blob)
    }
    finally {
        $sha.Dispose()
    }
    $hex = -join ($digest | ForEach-Object { $_.ToString("x2") })
    [pscustomobject]@{ Digest = $digest; Hex = $hex }
}

$blob = Get-Bundle
$info = Get-BundleHash $blob

foreach ($path in $UpdateSource) {
    $full = $path
    if (-not [IO.Path]::IsPathRooted($full)) { $full = Join-Path $Root $path }
    $text = [IO.File]::ReadAllText($full)
    $pattern = 'const SRC_BUNDLE_SHA: string = "[0-9a-f]{64}"'
    if ($text -notmatch $pattern) {
        throw "no SRC_BUNDLE_SHA constant in $path"
    }
    $text = [regex]::Replace($text, $pattern, 'const SRC_BUNDLE_SHA: string = "' + $info.Hex + '"')
    [IO.File]::WriteAllText($full, $text, (New-Object Text.UTF8Encoding($false)))
}

foreach ($path in $CheckSource) {
    $full = $path
    if (-not [IO.Path]::IsPathRooted($full)) { $full = Join-Path $Root $path }
    $text = [IO.File]::ReadAllText($full)
    $m = [regex]::Match($text, 'const SRC_BUNDLE_SHA: string = "([0-9a-f]{64})"')
    if (-not $m.Success) {
        throw "no SRC_BUNDLE_SHA constant in $path"
    }
    if ($m.Groups[1].Value -ne $info.Hex) {
        throw "stale SRC_BUNDLE_SHA in $path`: expected $($info.Hex), got $($m.Groups[1].Value)"
    }
}

if ($Mode -eq "hash") {
    Write-Output $info.Hex
    return
}

if ($Exe -eq "") {
    throw "-Exe is required for -Mode $Mode"
}
$exeFull = $Exe
if (-not [IO.Path]::IsPathRooted($exeFull)) { $exeFull = Join-Path $Root $Exe }

if ($Mode -eq "verify") {
    $bytes = [IO.File]::ReadAllBytes($exeFull)
    if ($bytes.Length -lt 48) {
        throw "image too short: $exeFull"
    }
    $magic = [Text.Encoding]::ASCII.GetString($bytes, $bytes.Length - 8, 8)
    if ($magic -ne "PKLSRC01") {
        throw "missing PKLSRC01 footer: $exeFull"
    }
    $footer = $bytes[($bytes.Length - 48)..($bytes.Length - 1)]
    $want = $info.Digest
    for ($i = 0; $i -lt 32; $i++) {
        if ($footer[$i] -ne $want[$i]) {
            throw "footer hash does not match the tree: $exeFull"
        }
    }
    $len = 0
    for ($j = 7; $j -ge 0; $j--) {
        $len = $len * 256 + [int]$footer[32 + $j]
    }
    if ($len -ne $blob.Length) {
        throw "footer length $len does not match the bundle $($blob.Length): $exeFull"
    }
    Write-Output ("ok {0} {1} bytes" -f $info.Hex, $len)
    return
}

if ($Out -eq "") {
    throw "-Out is required for -Mode append"
}
$outFull = $Out
if (-not [IO.Path]::IsPathRooted($outFull)) { $outFull = Join-Path $Root $Out }

$image = [IO.File]::ReadAllBytes($exeFull)
$footerBytes = New-Object byte[] 48
[Array]::Copy($info.Digest, 0, $footerBytes, 0, 32)
$lenBytes = [BitConverter]::GetBytes([uint64]$blob.Length)
[Array]::Copy($lenBytes, 0, $footerBytes, 32, 8)
[Text.Encoding]::ASCII.GetBytes("PKLSRC01").CopyTo($footerBytes, 40)

$tmp = $outFull + ".tmp"
$fs = [IO.File]::Create($tmp)
try {
    $fs.Write($image, 0, $image.Length)
    $fs.Write($blob, 0, $blob.Length)
    $fs.Write($footerBytes, 0, $footerBytes.Length)
}
finally {
    $fs.Dispose()
}
Move-Item -LiteralPath $tmp -Destination $outFull -Force
Write-Output ("appended {0} bytes, sha256 {1}" -f $blob.Length, $info.Hex)
