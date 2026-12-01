# Publish the neutral Windows assets for a released go-fuck version.
#
# The gof package exposes the same binary under the short command name gof.
# This script downloads the upstream Windows archives, renames the executable
# to gof.exe, repacks the archives and publishes them as a release in this
# repository, which is the installer source used by the winget manifests.
#
# Usage:
#   pwsh scripts/publish-winget-release.ps1 -Version 4.5.2
#   pwsh scripts/publish-winget-release.ps1 -Version 4.5.2 -DryRun

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Version,

    [string]$UpstreamRepo = 'leafevans/go-fuck',

    [string]$Repo = 'leafevans/gof',

    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

$version = $Version.TrimStart('v')
if ($version -notmatch '^\d+\.\d+\.\d+$') {
    throw "invalid version '$Version': expected X.Y.Z"
}
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    throw 'the GitHub CLI (gh) is required'
}

$work = Join-Path ([IO.Path]::GetTempPath()) "gof-winget-$version"
if (Test-Path -LiteralPath $work) {
    Remove-Item -LiteralPath $work -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $work | Out-Null

Write-Host "downloading v$version Windows archives from $UpstreamRepo"
gh release download "v$version" --repo $UpstreamRepo --pattern "go-fuck_${version}_windows_*.zip" --dir $work
if ($LASTEXITCODE -ne 0) {
    throw 'downloading the upstream archives failed'
}

$archives = @()
foreach ($zip in Get-ChildItem -LiteralPath $work -Filter "go-fuck_${version}_windows_*.zip") {
    if ($zip.Name -match '_(arm64)\.zip$') {
        $arch = 'arm64'
    } elseif ($zip.Name -match '_(amd64)\.zip$') {
        $arch = 'amd64'
    } else {
        throw "cannot determine the architecture of $($zip.Name)"
    }

    $dir = Join-Path $work "pack-$arch"
    Expand-Archive -LiteralPath $zip.FullName -DestinationPath $dir
    Rename-Item -LiteralPath (Join-Path $dir 'go-fuck.exe') -NewName 'gof.exe'
    foreach ($drop in @('README.md', 'CONTRIBUTING.md', 'PORTING.md', 'scripts')) {
        $path = Join-Path $dir $drop
        if (Test-Path -LiteralPath $path) {
            Remove-Item -LiteralPath $path -Recurse -Force
        }
    }

    $out = Join-Path $work "gof_${version}_windows_$arch.zip"
    Compress-Archive -Path (Join-Path $dir '*') -DestinationPath $out -CompressionLevel Optimal
    $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $out).Hash
    $archives += [pscustomobject]@{ Path = $out; Arch = $arch; Hash = $hash }
}

Write-Host 'installer hashes:'
foreach ($archive in $archives) {
    Write-Host ("  {0}: {1}" -f $archive.Arch, $archive.Hash)
}

if ($DryRun) {
    Write-Host "dry run: skipping the release in $Repo"
    return
}

$notes = Join-Path $work 'notes.md'
@"
Windows builds of `gof` $version.

- `gof_${version}_windows_amd64.zip`
- `gof_${version}_windows_arm64.zip`

Each archive contains `gof.exe`, the MIT license and the third-party notices.
"@ | Set-Content -LiteralPath $notes -Encoding utf8

Write-Host "publishing v$version to $Repo"
gh release create "v$version" --repo $Repo --title "gof v$version" --notes-file $notes --target main @($archives | ForEach-Object { $_.Path })
if ($LASTEXITCODE -ne 0) {
    throw 'creating the release failed'
}
Write-Host 'done'
