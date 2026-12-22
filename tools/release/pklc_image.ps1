# pklc_image.ps1 - build and append the embedded stdlib image.
#
# The release compiler carries an internal stdlib image appended after its own
# executable image, followed by a 48-byte footer:
#   [sha256 32][length 8 LE][magic 8 "PKLIMG01"]
#
# Usage:
#   # build an image from runtime/ and stdlib/ using a compiler that supports `pklc image`
#   powershell -NoProfile -File tools\release\pklc_image.ps1 -Mode build -Compiler dist\pklc.exe -Out dist\stdlib.img
#
#   # append the image to a raw compiler executable
#   powershell -NoProfile -File tools\release\pklc_image.ps1 -Mode append -Image dist\stdlib.img -Exe dist\pklc.exe -Out out\pklc.exe
#
#   # verify the footer against the image
#   powershell -NoProfile -File tools\release\pklc_image.ps1 -Mode verify -Image dist\stdlib.img -Exe out\pklc.exe

param(
    [ValidateSet("build", "append", "verify")]
    [string]$Mode = "build",
    [string]$Compiler = "dist\pklc.exe",
    [string]$Out = "",
    [string]$Image = "",
    [string]$Exe = ""
)

$ErrorActionPreference = "Stop"
$Root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path

function Resolve-RepoPath([string]$p) {
    if (-not $p) { return "" }
    if ([IO.Path]::IsPathRooted($p)) { return $p }
    return (Join-Path $Root $p)
}

function Get-Sha256Bytes([byte[]]$data) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return $sha.ComputeHash($data) }
    finally { $sha.Dispose() }
}

function Get-Sha256Hex([byte[]]$data) {
    -join ((Get-Sha256Bytes $data) | ForEach-Object { $_.ToString("x2") })
}

function Get-FileBytes([string]$path) {
    [IO.File]::ReadAllBytes($path)
}

function Get-Footer([byte[]]$hash, [uint64]$length) {
    $footer = New-Object byte[] 48
    [Array]::Copy($hash, 0, $footer, 0, 32)
    $lenBytes = [BitConverter]::GetBytes([uint64]$length)
    [Array]::Copy($lenBytes, 0, $footer, 32, 8)
    [Text.Encoding]::ASCII.GetBytes("PKLIMG01").CopyTo($footer, 40)
    $footer
}

if ($Mode -eq "build") {
    if (-not $Out) { throw "-Out is required for -Mode build" }
    $compilerPath = Resolve-RepoPath $Compiler
    if (-not (Test-Path -LiteralPath $compilerPath)) { throw "compiler not found: $compilerPath" }
    $outFull = Resolve-RepoPath $Out
    $outDir = [IO.Path]::GetDirectoryName($outFull)
    if ($outDir -and -not (Test-Path -LiteralPath $outDir)) {
        New-Item -ItemType Directory -Force -Path $outDir | Out-Null
    }
    $log = & $compilerPath image -o $outFull $Root 2>&1
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $outFull)) {
        throw ("stdlib image build failed: " + (($log | Out-String).Trim()))
    }
    $bytes = Get-FileBytes $outFull
    $hash = Get-Sha256Hex $bytes
    Write-Output ("built {0} bytes sha256 {1}" -f $bytes.Length, $hash)
    return
}

if ($Mode -eq "verify") {
    if (-not $Exe) { throw "-Exe is required for -Mode verify" }
    $exeFull = Resolve-RepoPath $Exe
    if (-not (Test-Path -LiteralPath $exeFull)) { throw "executable not found: $exeFull" }
    $bytes = Get-FileBytes $exeFull
    if ($bytes.Length -lt 48) { throw "image too short: $exeFull" }
    $magic = [Text.Encoding]::ASCII.GetString($bytes, $bytes.Length - 8, 8)
    if ($magic -ne "PKLIMG01") { throw "missing PKLIMG01 footer: $exeFull" }
    $footer = $bytes[($bytes.Length - 48)..($bytes.Length - 1)]
    $wantHash = $footer[0..31]
    $len = 0
    for ($j = 7; $j -ge 0; $j--) {
        $len = $len * 256 + [int]$footer[32 + $j]
    }
    if ($len -le 0 -or $len -gt ($bytes.Length - 48)) { throw "invalid image length $len in $exeFull" }
    $start = $bytes.Length - 48 - $len
    $blob = New-Object byte[] $len
    [Array]::Copy($bytes, $start, $blob, 0, $len)
    $actualHash = Get-Sha256Bytes $blob
    for ($i = 0; $i -lt 32; $i++) {
        if ($wantHash[$i] -ne $actualHash[$i]) { throw "footer hash does not match the embedded image: $exeFull" }
    }
    if ($Image) {
        $imageFull = Resolve-RepoPath $Image
        if (-not (Test-Path -LiteralPath $imageFull)) { throw "image file not found: $imageFull" }
        $imageBytes = Get-FileBytes $imageFull
        if ($imageBytes.Length -ne $len) { throw "footer length $len does not match image file $($imageBytes.Length): $exeFull" }
        $imageHash = Get-Sha256Bytes $imageBytes
        for ($i = 0; $i -lt 32; $i++) {
            if ($imageHash[$i] -ne $actualHash[$i]) { throw "embedded image does not match $imageFull`: $exeFull" }
        }
    }
    Write-Output ("ok {0} {1} bytes" -f (Get-Sha256Hex $blob), $len)
    return
}

if ($Mode -eq "append") {
    if (-not $Image) { throw "-Image is required for -Mode append" }
    if (-not $Exe) { throw "-Exe is required for -Mode append" }
    if (-not $Out) { throw "-Out is required for -Mode append" }
    $imageFull = Resolve-RepoPath $Image
    $exeFull = Resolve-RepoPath $Exe
    $outFull = Resolve-RepoPath $Out
    if (-not (Test-Path -LiteralPath $imageFull)) { throw "image not found: $imageFull" }
    if (-not (Test-Path -LiteralPath $exeFull)) { throw "executable not found: $exeFull" }
    $blob = Get-FileBytes $imageFull
    $exeBytes = Get-FileBytes $exeFull
    $hash = Get-Sha256Bytes $blob
    $footer = Get-Footer $hash $blob.Length
    $tmp = $outFull + ".tmp"
    $fs = [IO.File]::Create($tmp)
    try {
        $fs.Write($exeBytes, 0, $exeBytes.Length)
        $fs.Write($blob, 0, $blob.Length)
        $fs.Write($footer, 0, $footer.Length)
    } finally { $fs.Dispose() }
    Move-Item -LiteralPath $tmp -Destination $outFull -Force
    Write-Output ("appended {0} bytes, sha256 {1}" -f $blob.Length, (Get-Sha256Hex $blob))
    return
}
