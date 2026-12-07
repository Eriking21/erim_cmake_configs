param(
    [switch]$Pinned,
    [string]$RepoDir = "",
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Paths
)

$ErrorActionPreference = "Stop"

if (-not $RepoDir) {
    $RepoDir = (git rev-parse --show-toplevel 2>$null)
    if ($LASTEXITCODE -ne 0 -or -not $RepoDir) {
        $RepoDir = (Get-Location).Path
    }
}
$RepoDir = (Resolve-Path $RepoDir).Path

Write-Host "[submodules] Repo: $RepoDir"

git -C $RepoDir submodule sync --recursive
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$gitArgs = @("-C", $RepoDir, "submodule", "update", "--init", "--recursive", "--depth", "1")
if (-not $Pinned) {
    $gitArgs += "--remote"
}
if ($Paths -and $Paths.Count -gt 0) {
    $gitArgs += "--"
    $gitArgs += $Paths
}

Write-Host "[submodules] git $($gitArgs -join ' ')"
& git @gitArgs
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[submodules] Status atual:"
git -C $RepoDir submodule status --recursive
