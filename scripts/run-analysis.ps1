param(
  [Parameter(Mandatory = $true)]
  [Alias("Input")]
  [string]$InputFile,
  [string]$Output = (Join-Path (Get-Location) "outputs\analysis"),
  [string]$Encoding = "UTF-8",
  [string]$Treatment = "treatment",
  [string]$Block = "block",
  [string]$Stage = "stage"
)

$ErrorActionPreference = "Stop"

$rscriptCandidates = @(
  "C:\Program Files\R\R-4.6.1\bin\x64\Rscript.exe",
  "C:\Program Files\R\R-4.5.2\bin\x64\Rscript.exe"
)
$rscript = $rscriptCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $rscript) {
  $command = Get-Command Rscript -ErrorAction SilentlyContinue
  if ($command) {
    $rscript = $command.Source
  }
}
if (-not $rscript) {
  throw "Rscript was not found. Install R from https://cran.r-project.org/."
}

$inputPath = (Resolve-Path $InputFile).Path
$repoRoot = Split-Path -Parent $PSScriptRoot
$analysisScript = Join-Path $repoRoot "skill\oilseed-rape-field-analysis\scripts\analyze_trial.R"
$dependencyScript = Join-Path $repoRoot "skill\oilseed-rape-field-analysis\scripts\install_dependencies.R"

if (-not (Test-Path $analysisScript)) {
  throw "Analysis script not found at $analysisScript"
}

New-Item -ItemType Directory -Force -Path $Output | Out-Null

& $rscript $dependencyScript
if ($LASTEXITCODE -ne 0) {
  throw "R dependency installation failed."
}

& $rscript $analysisScript `
  --input $inputPath `
  --out $Output `
  --encoding $Encoding `
  --treatment $Treatment `
  --block $Block `
  --stage $Stage
if ($LASTEXITCODE -ne 0) {
  throw "Analysis failed."
}

Write-Output "Analysis complete: $Output"
