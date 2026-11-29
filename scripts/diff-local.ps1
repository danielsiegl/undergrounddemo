<#
.SYNOPSIS
    Local run of the Underground diff pipeline: 2-way diff of all *.sysml files, feature vs. target branch.
.EXAMPLE
    ./scripts/diff-local.ps1                  # current branch vs. main
    ./scripts/diff-local.ps1 -Mine feature -Theirs main
#>
param(
    [string]$Mine = 'HEAD',
    [string]$Theirs = 'main',
    [string]$Out = (Join-Path ([IO.Path]::GetTempPath()) 'underground-diff')
)

$ErrorActionPreference = 'Stop'
$root = git rev-parse --show-toplevel
$cli = Join-Path $root 'bin/underground-cli.exe'
if (-not (Test-Path $cli)) { throw "Missing $cli" }

$mineSha = git -C $root rev-parse $Mine
$theirsSha = git -C $root rev-parse $Theirs
$baseSha = git -C $root merge-base $mineSha $theirsSha
if (-not $baseSha) { throw "No merge base between $Mine and $Theirs" }

if (Test-Path $Out) { Remove-Item $Out -Recurse -Force }
New-Item -ItemType Directory $Out | Out-Null

# one folder per side; base is kept for 3-way conflict detection
$folders = [ordered]@{ mine = $mineSha; theirs = $theirsSha; base = $baseSha }
foreach ($name in $folders.Keys) {
    $dir = Join-Path $Out $name
    New-Item -ItemType Directory $dir | Out-Null
    $tarFile = Join-Path $Out "$name.tar"
    git -C $root archive --format=tar -o $tarFile $folders[$name]
    if ($LASTEXITCODE -ne 0) { throw "Export of $name failed" }
    Push-Location $Out; tar -xf "$name.tar" -C $name; $tarExit = $LASTEXITCODE; Pop-Location
    if ($tarExit -ne 0) { throw "Extract of $name failed" }
    Remove-Item $tarFile
    "{0,-7} {1}" -f $name, $folders[$name].Substring(0, 7)
}

$review = Join-Path $Out 'review.md'
$mineDir = Join-Path $Out 'mine'
$theirsDir = Join-Path $Out 'theirs'
& $cli diff "--mine=$mineDir" "--theirs=$theirsDir" "--review=$review" --group=kind
$code = $LASTEXITCODE
if ($code -gt 1 -or $code -lt 0) { throw "underground-cli failed with exit code $code" }

if (Test-Path $review) { & (Join-Path $PSScriptRoot 'filter-review.ps1') $review }
"`nReview: $review"
exit 0
