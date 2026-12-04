#requires -Version 5.1
<#
.SYNOPSIS
    Verify a project handover package: bundle, repo integrity, checksums, and
    an optional build/test inside a clean clone.

.DESCRIPTION
    Checks:
      1. git bundle verify
      2. git fsck --full on the repo copy (exit code 0; dangling objects are OK)
      3. checksums.sha256.txt (uses sha256sum if available, otherwise Get-FileHash)
      4. clone the bundle to a temp directory, check status/HEAD
      5. optionally run a build/test command inside the clone
      6. remove the temp clone

    The build/test command is supplied by the caller because it is project-specific.
    Example:
      -BuildCommand powershell -BuildArgs '-NoProfile','-ExecutionPolicy','Bypass',
        '-File','build.ps1','-Test','-RunTest'

.PARAMETER PackagePath
    Root of the handover package (the folder containing repo/, artifacts/, etc.).

.PARAMETER RepoName
    Name of the repo copy under repo/. Defaults to the first directory with .git.

.PARAMETER BuildCommand
    Optional build/test command (for example 'powershell' or 'dotnet').
    If omitted, the clone is checked out but not built.

.PARAMETER BuildArgs
    Arguments for BuildCommand.

.PARAMETER SkipBuild
    Skip the build even if BuildCommand is supplied.

.PARAMETER SkipChecksums
    Skip the checksum check.

.PARAMETER KeepClone
    Keep the temporary clone (prints its path).

.OUTPUTS
    Prints a summary. Exit code 0 on success, 1 on failure.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$PackagePath,

    [string]$RepoName = '',
    [string]$BuildCommand = '',
    [string[]]$BuildArgs = @(),
    [switch]$SkipBuild,
    [switch]$SkipChecksums,
    [switch]$KeepClone
)

$ErrorActionPreference = 'Stop'

# When this script is launched through 'powershell -File', an array parameter
# arrives as one comma-separated string. Accept both forms.
if (($BuildArgs.Count -eq 1) -and ($BuildArgs[0] -match ',')) {
    $BuildArgs = @($BuildArgs[0].Split(','))
}

function Fail([string]$Message) {
    Write-Host ("ERROR: " + $Message) -ForegroundColor Red
    exit 1
}

if (-not (Test-Path -LiteralPath $PackagePath)) {
    Fail ("PackagePath does not exist: " + $PackagePath)
}
$package = (Resolve-Path -LiteralPath $PackagePath).Path
$repoRoot = Join-Path $package 'repo'
if (-not (Test-Path -LiteralPath $repoRoot)) {
    Fail ("Missing repo/ under " + $package)
}

# ---------------------------------------------------------------- locate repo
if ([string]::IsNullOrWhiteSpace($RepoName)) {
    $candidates = @(Get-ChildItem -LiteralPath $repoRoot -Directory | Where-Object {
        Test-Path -LiteralPath (Join-Path $_.FullName '.git')
    })
    if ($candidates.Count -eq 0) { Fail 'No directory with .git found under repo/.' }
    $repoCopy = $candidates[0].FullName
} else {
    $repoCopy = Join-Path $repoRoot $RepoName
    if (-not (Test-Path -LiteralPath (Join-Path $repoCopy '.git'))) {
        Fail ("Not a git repo copy: " + $repoCopy)
    }
}

$bundle = @(Get-ChildItem -LiteralPath $repoRoot -File -Filter '*.bundle' | Sort-Object Name)
if ($bundle.Count -eq 0) {
    Write-Host 'WARN: no .bundle found; skipping bundle clone verification.' -ForegroundColor Yellow
    $bundlePath = $null
} else {
    $bundlePath = $bundle[0].FullName
}

Write-Host '=== Handover package verification ===' -ForegroundColor Cyan
Write-Host ("package : " + $package)
Write-Host ("repo    : " + $repoCopy)
if ($null -ne $bundlePath) {
    Write-Host ("bundle  : " + $bundlePath)
}

# ---------------------------------------------------------------- fsck
Write-Host '--- git fsck on repo copy ---' -ForegroundColor Yellow
$fsck = @(& git -C $repoCopy fsck --full)
$fsckCode = $LASTEXITCODE
if ($fsck.Count -gt 0) {
    $fsck | ForEach-Object { Write-Host ("  " + $_) }
}
if ($fsckCode -ne 0) {
    Fail ("git fsck failed with exit code " + $fsckCode)
}
Write-Host 'fsck ok (dangling objects are normal)' -ForegroundColor Green

# ---------------------------------------------------------------- bundle verify
if ($null -ne $bundlePath) {
    Write-Host '--- git bundle verify ---' -ForegroundColor Yellow
    $verify = @(& git -C $repoCopy bundle verify $bundlePath)
    $verifyCode = $LASTEXITCODE
    if ($verifyCode -ne 0) {
        $verify | ForEach-Object { Write-Host ("  " + $_) }
        Fail ("git bundle verify failed with exit code " + $verifyCode)
    }
    Write-Host 'bundle ok' -ForegroundColor Green
}

# ---------------------------------------------------------------- checksums
if (-not $SkipChecksums) {
    $manifest = Join-Path $package 'checksums.sha256.txt'
    if (-not (Test-Path -LiteralPath $manifest)) {
        Fail 'checksums.sha256.txt not found.'
    }
    Write-Host '--- checksums ---' -ForegroundColor Yellow
    $sha = Get-Command sha256sum -ErrorAction SilentlyContinue
    if ($null -ne $sha) {
        Push-Location $package
        $sumOut = @(& sha256sum -c --quiet checksums.sha256.txt)
        $sumCode = $LASTEXITCODE
        Pop-Location
        if ($sumCode -ne 0) {
            $sumOut | ForEach-Object { Write-Host ("  " + $_) }
            Fail ("checksum verification failed with exit code " + $sumCode)
        }
    } else {
        $bad = 0
        $lines = @(Get-Content -LiteralPath $manifest)
        foreach ($line in $lines) {
            if ($line -notmatch '^([0-9a-fA-F]{64})  (.+)$') { continue }
            $expected = $Matches[1].ToLowerInvariant()
            $rel = $Matches[2].Replace('/', '\')
            $target = Join-Path $package $rel
            if (-not (Test-Path -LiteralPath $target)) {
                Write-Host ("MISSING: " + $rel) -ForegroundColor Red
                $bad++
                continue
            }
            $actual = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($actual -ne $expected) {
                Write-Host ("FAILED : " + $rel) -ForegroundColor Red
                $bad++
            }
        }
        if ($bad -gt 0) { Fail ($bad.ToString() + ' checksum(s) failed') }
    }
    Write-Host 'checksums ok' -ForegroundColor Green
}

# ---------------------------------------------------------------- clone + build
$clonePath = $null
if ($null -ne $bundlePath) {
    Write-Host '--- cloning bundle to temp ---' -ForegroundColor Yellow
    $branch = (& git -C $repoCopy rev-parse --abbrev-ref HEAD).Trim()
    $clonePath = Join-Path $env:TEMP ("handover-verify-" + [guid]::NewGuid().ToString('N'))
    if ($branch -eq 'HEAD') {
        & git clone $bundlePath $clonePath
    } else {
        & git clone -b $branch $bundlePath $clonePath
    }
    if ($LASTEXITCODE -ne 0) { Fail 'git clone from bundle failed' }

    $cloneStatus = @(& git -C $clonePath status --porcelain)
    if ($cloneStatus.Count -gt 0) {
        $cloneStatus | ForEach-Object { Write-Host ("  " + $_) }
        Fail 'cloned repo is not clean'
    }
    $cloneHead = (& git -C $clonePath log -1 --format='%h %ci %s').Trim()
    Write-Host ("clone ok: " + $cloneHead) -ForegroundColor Green

    if (-not $SkipBuild -and (-not [string]::IsNullOrWhiteSpace($BuildCommand))) {
        Write-Host '--- build/test inside clone ---' -ForegroundColor Yellow
        $logDir = Join-Path $package 'artifacts\verification'
        New-Item -ItemType Directory -Force -Path $logDir | Out-Null
        $logPath = Join-Path $logDir ("verify-build-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + ".txt")

        Push-Location $clonePath
        try {
            if ($BuildCommand -like '*.ps1') {
                $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $BuildCommand @BuildArgs
            } else {
                $out = & $BuildCommand @BuildArgs
            }
            $buildCode = $LASTEXITCODE
        } finally {
            Pop-Location
        }
        $out | Out-File -FilePath $logPath -Encoding utf8
        $out | Select-Object -Last 20
        Write-Host ("build log: " + $logPath)
        if ($buildCode -ne 0) {
            Fail ("build/test failed with exit code " + $buildCode)
        }
        Write-Host 'build/test ok' -ForegroundColor Green
    } elseif (-not $SkipBuild) {
        Write-Host 'WARN: no BuildCommand supplied; clone checked out but not built.' -ForegroundColor Yellow
    }
} else {
    Write-Host 'WARN: no bundle; clone/build verification skipped.' -ForegroundColor Yellow
}

# ---------------------------------------------------------------- cleanup
if (($null -ne $clonePath) -and (-not $KeepClone)) {
    Remove-Item -LiteralPath $clonePath -Recurse -Force
    Write-Host 'temp clone removed' -ForegroundColor Green
} elseif ($null -ne $clonePath) {
    Write-Host ("temp clone kept: " + $clonePath) -ForegroundColor Yellow
}

Write-Host ''
Write-Host '=== VERIFY DONE ===' -ForegroundColor Green
Write-Host ("package : " + $package)
Write-Host ("repo    : " + $repoCopy)
Write-Host ("HEAD    : " + (& git -C $repoCopy rev-parse --short HEAD).Trim())
exit 0
