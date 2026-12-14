param(
  [string]$Destination = (Join-Path ([Environment]::GetFolderPath("UserProfile")) ".codex\skills")
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$source = Join-Path $repoRoot "skill\oilseed-rape-field-analysis"
$target = Join-Path $Destination "oilseed-rape-field-analysis"

if (-not (Test-Path (Join-Path $source "SKILL.md"))) {
  throw "Skill source not found at $source"
}

New-Item -ItemType Directory -Force -Path $target | Out-Null
Copy-Item -Path (Join-Path $source "*") -Destination $target -Recurse -Force
Write-Output "Installed skill to $target"
