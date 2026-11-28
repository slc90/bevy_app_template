#Requires -Version 7.0
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

$destination = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'destination.txt'), [Text.Encoding]::UTF8)

# The post hook runs before cargo-generate copies files and initializes Git.
if (-not (Test-Path -LiteralPath $destination -PathType Container) -or
    (Get-ChildItem -LiteralPath $destination -Force | Select-Object -First 1)) {
    throw "Refusing to install Git hooks outside an empty project directory: '$destination'."
}

# Do not let repository-specific variables inherited from Git redirect writes to another repo.
$localGitVariables = git rev-parse --local-env-vars
if ($LASTEXITCODE -ne 0) { throw "Could not query Git environment variables (exit code $LASTEXITCODE)." }
foreach ($name in $localGitVariables) {
    $variablePath = "Env:$name"
    if (Test-Path -LiteralPath $variablePath) {
        Remove-Item -LiteralPath $variablePath
    }
}

git -C $destination init --quiet
if ($LASTEXITCODE -ne 0) { throw "Could not initialize '$destination' (exit code $LASTEXITCODE)." }
if (-not (Test-Path -LiteralPath (Join-Path $destination '.git/config') -PathType Leaf)) {
    throw "Expected a new local Git config in '$destination'."
}

git -C $destination config --local core.hooksPath .githooks
if ($LASTEXITCODE -ne 0) { throw "Could not enable pre-commit in '$destination' (exit code $LASTEXITCODE)." }
