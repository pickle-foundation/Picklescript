# tools/release/release_package.ps1 - deterministic zip for a release tree.
#
# A release archive must hash the same on two clean builds of the same tree.
# `Compress-Archive` stamps every entry with its on-disk time, so the archive
# changes whenever a file is touched. This script writes the zip itself:
#
#   - entries are sorted by their forward-slash path, so the central directory
#     order is stable;
#   - every entry carries the same fixed timestamp, taken from
#     `SOURCE_DATE_EPOCH` when it is set and 1980-01-01 otherwise;
#   - directory entries are not written, only regular files;
#   - executable members are marked 0755 through the Unix mode in the external
#     attributes, so a Linux archive extracts ready to run.
#
# Usage:
#   tools\release\release_package.ps1 -Dir dist\picklescript-0.3.1-win64 -Out dist\picklescript-0.3.1-win64.zip
#   tools\release\release_package.ps1 -Dir staged -Out staged.zip -Executable pklc.exe
#
# Run after `release_manifest.ps1` has written PROVENANCE.txt and the checksum
# files, so the archive carries them.

param(
    [Parameter(Mandatory = $true)][string]$Dir,
    [Parameter(Mandatory = $true)][string]$Out,
    [string[]]$Executable = @(),
    [string]$Timestamp = ""
)

$ErrorActionPreference = "Stop"

function Fail([string]$msg) {
    Write-Output "FAIL package: $msg"
    exit 1
}

if (-not (Test-Path -LiteralPath $Dir -PathType Container)) { Fail "directory not found: $Dir" }
$root = (Resolve-Path -LiteralPath $Dir).Path

# The zip is written beside the tree unless the caller gives a full path; create
# the parent so a fresh dist directory works.
$outFull = [System.IO.Path]::GetFullPath($Out)
$outDir = [System.IO.Path]::GetDirectoryName($outFull)
if ($outDir -and -not (Test-Path -LiteralPath $outDir)) {
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
}

# A fixed instant keeps the DOS date/time fields identical. The zip format
# cannot represent a year before 1980, so that is the floor.
$fixed = [DateTimeOffset]::new(1980, 1, 1, 0, 0, 0, [TimeSpan]::Zero)
if ($Timestamp) {
    $parsed = [DateTimeOffset]::MinValue
    if (-not [DateTimeOffset]::TryParse($Timestamp, [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::AssumeUniversal, [ref]$parsed)) {
        Fail "timestamp not understood: $Timestamp"
    }
    if ($parsed.Year -lt 1980) { Fail "timestamp before 1980 cannot be stored in a zip: $Timestamp" }
    $fixed = $parsed
} elseif ($env:SOURCE_DATE_EPOCH) {
    $epoch = 0L
    if (-not [int64]::TryParse($env:SOURCE_DATE_EPOCH, [ref]$epoch)) { Fail "SOURCE_DATE_EPOCH is not an integer: $env:SOURCE_DATE_EPOCH" }
    $parsed = [DateTimeOffset]::FromUnixTimeSeconds($epoch)
    if ($parsed.Year -lt 1980) { Fail "SOURCE_DATE_EPOCH is before 1980" }
    $fixed = $parsed
}

$execSet = @{}
foreach ($e in $Executable) {
    $execSet[($e -replace '\\', '/').TrimStart('/')] = $true
}

function Get-Relative([string]$full) {
    $full.Substring($root.Length).TrimStart([char[]]@('\', '/')) -replace '\\', '/'
}

$files = @(Get-ChildItem -LiteralPath $root -Recurse -File | Sort-Object FullName)
if ($files.Count -eq 0) { Fail "no files under $root" }

# Sort on the archive name, not the host path, so a case-sensitive Linux run
# orders entries the same way as a Windows one.
$entries = @($files | ForEach-Object {
    [pscustomobject]@{ Name = (Get-Relative $_.FullName); Full = $_.FullName }
} | Sort-Object -Property Name -CaseSensitive)

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$tmp = "$outFull.tmp"
if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
if (Test-Path -LiteralPath $outFull) { Remove-Item -LiteralPath $outFull -Force }

$stream = [System.IO.File]::Open($tmp, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::Write)
try {
    $zip = [System.IO.Compression.ZipArchive]::new($stream, [System.IO.Compression.ZipArchiveMode]::Create, $false)
    try {
        foreach ($entry in $entries) {
            $zipEntry = $zip.CreateEntry($entry.Name, [System.IO.Compression.CompressionLevel]::Optimal)
            $zipEntry.LastWriteTime = $fixed
            # 0100755 in the high sixteen bits marks a regular executable file.
            if ($execSet.ContainsKey($entry.Name)) {
                $zipEntry.ExternalAttributes = [int](0x81ED -shl 16)
            } else {
                $zipEntry.ExternalAttributes = [int](0x81A4 -shl 16)
            }
            $in = [System.IO.File]::OpenRead($entry.Full)
            try {
                $dst = $zipEntry.Open()
                try { $in.CopyTo($dst) } finally { $dst.Dispose() }
            } finally { $in.Dispose() }
        }
    } finally { $zip.Dispose() }
} finally { $stream.Dispose() }

Move-Item -LiteralPath $tmp -Destination $outFull -Force

$hash = (Get-FileHash -LiteralPath $outFull -Algorithm SHA256).Hash.ToLowerInvariant()
$size = (Get-Item -LiteralPath $outFull).Length
Write-Output "packed $($entries.Count) file(s) into $outFull"
Write-Output "sha256: $hash"
Write-Output "size: $size"
Write-Output "timestamp: $($fixed.ToString('yyyy-MM-ddTHH:mm:ssZ'))"
