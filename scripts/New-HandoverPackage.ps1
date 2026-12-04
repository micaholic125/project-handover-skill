#requires -Version 5.1
<#
.SYNOPSIS
    Build a project handover package: full repo copy, git bundle, artifacts,
    file list and SHA256 manifest.

.DESCRIPTION
    This script implements the mechanical part of the project-handover skill.
    It does NOT write the 00-06 handover documents; do that separately with
    references/doc-templates.md.

    The project must be a git repository with a clean working tree (unless
    -AllowDirty is supplied). The script copies tracked files with
    'git checkout-index', copies .git, removes dangling worktree metadata,
    creates a bundle with --all, copies supplied artifact paths, and writes
    file-list.txt + checksums.sha256.txt (excluding .git internals).

.PARAMETER ProjectPath
    Absolute path to the git repository.

.PARAMETER OutputRoot
    Directory under which the handover folder is created.

.PARAMETER ProjectName
    Name used in folder/file names. Defaults to the repo folder name.

.PARAMETER Date
    Date suffix, default yyyy-MM-dd.

.PARAMETER ArtifactPaths
    Files or directories to copy under artifacts/. Each directory keeps its
    leaf name; each file is copied into artifacts/.

.PARAMETER AllowDirty
    Proceed even if the working tree has changes. The changes will NOT be in
    the bundle; they may be lost if the source is wiped.

.PARAMETER SkipBundle
    Do not create the git bundle.

.PARAMETER Force
    Overwrite an existing handover folder with the same name.

.EXAMPLE
    .\New-HandoverPackage.ps1 -ProjectPath D:\work\myapp -OutputRoot "D:\all task" `
        -ArtifactPaths D:\work\myapp\dist\config, D:\work\myapp\logs

.OUTPUTS
    Prints the package path and a summary. Exit code 1 on failure.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectPath,

    [Parameter(Mandatory = $true)]
    [string]$OutputRoot,

    [string]$ProjectName = '',
    [string]$Date = (Get-Date -Format 'yyyy-MM-dd'),
    [string[]]$ArtifactPaths = @(),
    [switch]$AllowDirty,
    [switch]$SkipBundle,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

function Fail([string]$Message) {
    Write-Host ("ERROR: " + $Message) -ForegroundColor Red
    exit 1
}

function Copy-DirectoryContents([string]$Source, [string]$Destination) {
    New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    $items = @(Get-ChildItem -LiteralPath $Source -Force)
    foreach ($item in $items) {
        Copy-Item -LiteralPath $item.FullName -Destination $Destination -Recurse -Force
    }
}

function ConvertTo-SafeName([string]$Name) {
    $invalid = [System.IO.Path]::GetInvalidFileNameChars()
    $result = $Name
    foreach ($c in $invalid) {
        $result = $result.Replace($c, '_')
    }
    return $result
}

# ---------------------------------------------------------------- paths
if (-not (Test-Path -LiteralPath $ProjectPath)) {
    Fail ("ProjectPath does not exist: " + $ProjectPath)
}
$project = (Resolve-Path -LiteralPath $ProjectPath).Path
if (-not (Test-Path -LiteralPath $OutputRoot)) {
    New-Item -ItemType Directory -Force -Path $OutputRoot | Out-Null
}
$output = (Resolve-Path -LiteralPath $OutputRoot).Path

if ([string]::IsNullOrWhiteSpace($ProjectName)) {
    $ProjectName = Split-Path -Leaf $project
}
$ProjectName = ConvertTo-SafeName $ProjectName
$Date = ConvertTo-SafeName $Date

$package = Join-Path $output ("{0}-handover-{1}" -f $ProjectName, $Date)
if ((Test-Path -LiteralPath $package) -and (-not $Force)) {
    Fail ("Package already exists: " + $package + " (use -Force to overwrite)")
}
if (Test-Path -LiteralPath $package) {
    Remove-Item -LiteralPath $package -Recurse -Force
}

# ---------------------------------------------------------------- git checks
$inside = & git -C $project rev-parse --is-inside-work-tree
if (($LASTEXITCODE -ne 0) -or (($inside | Out-String).Trim() -ne 'true')) {
    Fail ("Not a git working tree: " + $project)
}
$status = @(& git -C $project status --porcelain)
if (($status.Count -gt 0) -and (-not $AllowDirty)) {
    Write-Host 'Working tree is not clean:' -ForegroundColor Yellow
    $status | ForEach-Object { Write-Host ("  " + $_) }
    Fail 'Commit or stash first, or pass -AllowDirty (changes will not be in the bundle).'
}

$head = (& git -C $project rev-parse --short HEAD).Trim()
$tree = (& git -C $project rev-parse 'HEAD^{tree}').Trim()
$branch = (& git -C $project rev-parse --abbrev-ref HEAD).Trim()

Write-Host '=== Project handover package ===' -ForegroundColor Cyan
Write-Host ("project : " + $project)
Write-Host ("branch  : " + $branch)
Write-Host ("HEAD    : " + $head)
Write-Host ("package : " + $package)

# ---------------------------------------------------------------- skeleton
New-Item -ItemType Directory -Force -Path $package | Out-Null
$repoRoot = Join-Path $package 'repo'
$artifacts = Join-Path $package 'artifacts'
New-Item -ItemType Directory -Force -Path $repoRoot | Out-Null
New-Item -ItemType Directory -Force -Path $artifacts | Out-Null

# ---------------------------------------------------------------- repo copy
$repoCopy = Join-Path $repoRoot $ProjectName
New-Item -ItemType Directory -Force -Path $repoCopy | Out-Null
$prefix = $repoCopy.Replace('\', '/') + '/'

Write-Host '--- staging tracked files ---' -ForegroundColor Yellow
& git -C $project checkout-index -a --prefix=$prefix
if ($LASTEXITCODE -ne 0) { Fail 'git checkout-index failed' }

Write-Host '--- copying .git ---' -ForegroundColor Yellow
$srcGit = Join-Path $project '.git'
$dstGit = Join-Path $repoCopy '.git'
Copy-Item -LiteralPath $srcGit -Destination $dstGit -Recurse -Force
$dstWorktrees = Join-Path $dstGit 'worktrees'
if (Test-Path -LiteralPath $dstWorktrees) {
    Remove-Item -LiteralPath $dstWorktrees -Recurse -Force
    Write-Host 'removed .git/worktrees (dangling worktree metadata)' -ForegroundColor Yellow
}

# checkout-index writes blobs plus the source index's stat data. With
# autocrlf/smudge filters the staged worktree can look modified even though
# the content matches HEAD. The staged copy has no user edits, so resetting
# to HEAD is safe and makes the index self-consistent.
& git -C $repoCopy reset --hard HEAD | Out-Null
if ($LASTEXITCODE -ne 0) { Fail 'git reset --hard HEAD failed in staged copy' }

$copyStatus = @(& git -C $repoCopy status --porcelain)
if ($copyStatus.Count -gt 0) {
    Write-Host 'Staged repo copy is not clean:' -ForegroundColor Red
    $copyStatus | ForEach-Object { Write-Host ("  " + $_) }
    Fail 'The staged repo copy does not match HEAD.'
}

$copyHead = (& git -C $repoCopy rev-parse --short HEAD).Trim()
$copyTree = (& git -C $repoCopy rev-parse 'HEAD^{tree}').Trim()
if ($copyTree -ne $tree) {
    Fail ("Tree mismatch: source=" + $tree + " copy=" + $copyTree)
}
$branchCount = @(& git -C $repoCopy branch --format='%(refname:short)').Count
$tagCount = @(& git -C $repoCopy tag).Count
Write-Host ("copy ok : HEAD=" + $copyHead + " tree=" + $copyTree + " branches=" + $branchCount + " tags=" + $tagCount) -ForegroundColor Green

# ---------------------------------------------------------------- bundle
$bundleRefs = 0
$bundlePath = $null
if (-not $SkipBundle) {
    Write-Host '--- creating bundle ---' -ForegroundColor Yellow
    $bundleName = "{0}-all-refs-{1}.bundle" -f $ProjectName, $Date
    $bundlePath = Join-Path $repoRoot $bundleName
    & git -C $project bundle create $bundlePath --all
    if ($LASTEXITCODE -ne 0) { Fail 'git bundle create failed' }

    & git -C $project bundle verify $bundlePath | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail 'git bundle verify failed' }

    $refs = @(& git -C $project bundle list-heads $bundlePath)
    $bundleRefs = @($refs | Where-Object { $_.Trim().Length -gt 0 }).Count
    Write-Host ("bundle  : " + $bundlePath + " (" + $bundleRefs + " refs)") -ForegroundColor Green
}

# ---------------------------------------------------------------- artifacts
Write-Host '--- copying artifacts ---' -ForegroundColor Yellow
foreach ($artifact in $ArtifactPaths) {
    if (-not (Test-Path -LiteralPath $artifact)) {
        Write-Host ("skip    : missing " + $artifact) -ForegroundColor Yellow
        continue
    }
    $item = Get-Item -LiteralPath $artifact
    if ($item.PSIsContainer) {
        $dest = Join-Path $artifacts $item.Name
        Copy-DirectoryContents $item.FullName $dest
        Write-Host ("dir     : " + $item.FullName + " -> " + $dest)
    } else {
        Copy-Item -LiteralPath $item.FullName -Destination $artifacts -Force
        Write-Host ("file    : " + $item.FullName + " -> " + $artifacts)
    }
}

# ---------------------------------------------------------------- manifests
Write-Host '--- writing manifests ---' -ForegroundColor Yellow
$checksumsPath = Join-Path $package 'checksums.sha256.txt'
$fileListPath = Join-Path $package 'file-list.txt'
$repoCopyFull = (Resolve-Path -LiteralPath $repoCopy).Path
$gitPrefix = $repoCopyFull + [System.IO.Path]::DirectorySeparatorChar + '.git' + [System.IO.Path]::DirectorySeparatorChar

$files = @(Get-ChildItem -LiteralPath $package -Recurse -File -Force | Where-Object {
    (-not $_.FullName.StartsWith($gitPrefix, [System.StringComparison]::OrdinalIgnoreCase)) -and
    ($_.FullName -ne $checksumsPath) -and
    ($_.FullName -ne $fileListPath)
})

$records = @()
foreach ($f in $files) {
    $rel = $f.FullName.Substring($package.Length).TrimStart([char[]]@('\', '/')).Replace('\', '/')
    $hash = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    $records += [PSCustomObject]@{ Rel = $rel; Size = $f.Length; Hash = $hash }
}
$records = @($records | Sort-Object Rel)

$checksumLines = @()
$fileLines = @()
foreach ($r in $records) {
    $checksumLines += ($r.Hash + '  ' + $r.Rel)
    $fileLines += ('{0,12}  {1}' -f $r.Size, $r.Rel)
}

$utf8 = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllLines($checksumsPath, [string[]]$checksumLines, $utf8)
[System.IO.File]::WriteAllLines($fileListPath, [string[]]$fileLines, $utf8)

# ---------------------------------------------------------------- summary
$totalBytes = ($records | Measure-Object -Property Size -Sum).Sum
$totalMb = [math]::Round(($totalBytes / 1MB), 1)
$allFiles = @(Get-ChildItem -LiteralPath $package -Recurse -File -Force)
$nonGitFiles = @($allFiles | Where-Object {
    -not $_.FullName.StartsWith($gitPrefix, [System.StringComparison]::OrdinalIgnoreCase)
})

Write-Host ''
Write-Host '=== DONE ===' -ForegroundColor Green
Write-Host ("package      : " + $package)
Write-Host ("repo copy    : " + $repoCopy)
Write-Host ("HEAD / tree  : " + $copyHead + " / " + $copyTree)
Write-Host ("branches     : " + $branchCount)
Write-Host ("tags         : " + $tagCount)
if ($null -ne $bundlePath) {
    Write-Host ("bundle refs  : " + $bundleRefs)
}
Write-Host ("files total  : " + $allFiles.Count + " (non-git " + $nonGitFiles.Count + ")")
Write-Host ("size         : " + $totalMb + " MB")
Write-Host ("manifest     : " + $checksumsPath + " (" + $checksumLines.Count + " entries)")
Write-Host ''
Write-Host 'Next: write 00-06 docs (references/doc-templates.md), then run Verify-HandoverPackage.ps1.'
exit 0
