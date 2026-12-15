#Requires -Version 7.0
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

$template = Split-Path -Parent $PSScriptRoot
$destination = Join-Path ([System.IO.Path]::GetTempPath()) ('bevy template & %TEMP% ' + [guid]::NewGuid())
$project = Join-Path $destination 'hook-smoke'

New-Item -ItemType Directory -Path $destination | Out-Null
try {
    git -C $destination init --quiet
    if ($LASTEXITCODE -ne 0) { throw 'Could not initialize the parent repository.' }
    git -C $destination config --local core.hooksPath parent-hooks
    if ($LASTEXITCODE -ne 0) { throw 'Could not configure the parent repository.' }

    cargo generate --path $template --name hook-smoke --destination $destination `
        --no-workspace --silent --allow-commands
    if ($LASTEXITCODE -ne 0) { throw 'Direct template generation failed.' }

    Push-Location $project
    try {
        $meta = cargo metadata --no-deps --format-version 1 | ConvertFrom-Json
        $app = $meta.packages | Where-Object name -eq hook-smoke
        if ($meta.workspace_default_members.Count -ne 1 -or $app.id -notin $meta.workspace_default_members) {
            throw 'Expected only the generated application by default.'
        }
        cargo dev --help | Out-Null
        if ($LASTEXITCODE -ne 0 -or 'dev-link' -notin $app.features.dev -or 'brp' -notin $app.features.dev) {
            throw 'Missing development command or features.'
        }
    } finally { Pop-Location }

    $hooksPath = git -C $project config --local --get core.hooksPath
    if ($LASTEXITCODE -ne 0 -or $hooksPath -cne '.githooks') {
        throw 'The generated Git repository has no local hooks path.'
    }
    $parentHooksPath = git -C $destination config --local --get core.hooksPath
    if ($LASTEXITCODE -ne 0 -or $parentHooksPath -cne 'parent-hooks') {
        throw 'Generation changed the parent Git configuration.'
    }
    if ((Test-Path -LiteralPath (Join-Path $project '.template-hooks')) -or
        (Test-Path -LiteralPath (Join-Path $project 'tests/template-git-hooks.ps1'))) {
        throw 'Template-only tooling leaked into the generated project.'
    }

    cargo generate --path $template --name in-existing-repo --destination $destination `
        --init --no-workspace --silent
    if ($LASTEXITCODE -ne 0) { throw 'In-place generation should not need permission to configure Git.' }
    $parentHooksPath = git -C $destination config --local --get core.hooksPath
    if ($LASTEXITCODE -ne 0 -or $parentHooksPath -cne 'parent-hooks') {
        throw 'In-place generation changed the existing Git configuration.'
    }

    # A dependency-free crate exercises the real tools without building Bevy for each case.
    $manifest = @'
[package]
name = "hook-smoke"
version = "0.1.0"
edition = "2024"

[workspace]
'@
    [System.IO.File]::WriteAllText((Join-Path $project 'Cargo.toml'), $manifest.Replace("`r`n", "`n") + "`n")
    New-Item -ItemType Directory -Path (Join-Path $project 'src') | Out-Null
    $main = Join-Path $project 'src/main.rs'

    function Invoke-FixtureCommit(
        [string]$Source,
        [string]$Message,
        [string]$ExpectedError,
        [string]$UnstagedSource
    ) {
        [System.IO.File]::WriteAllText($main, $Source.Replace("`r`n", "`n") + "`n")
        git -C $project add -- Cargo.toml src/main.rs
        if ($LASTEXITCODE -ne 0) { throw 'Could not stage the fixture.' }
        if ($UnstagedSource) {
            [System.IO.File]::WriteAllText($main, $UnstagedSource + "`n")
        }

        $output = git -C $project -c user.name='Hook Test' -c user.email=hook@example.invalid `
            -c commit.gpgsign=false commit -m $Message 2>&1 | Out-String
        $commitExitCode = $LASTEXITCODE

        if ($ExpectedError) {
            if ($commitExitCode -eq 0 -or $output -notmatch $ExpectedError) {
                throw "Expected Git to reject '$Message' with /$ExpectedError/; exit $commitExitCode.`n$output"
            }
        } elseif ($commitExitCode -ne 0) {
            throw "Expected Git to accept '$Message'; exit $commitExitCode.`n$output"
        }
    }

    Invoke-FixtureCommit 'fn main(){println!("ok");}' 'Reject formatting errors' 'Diff in'
    if ((Get-Content -LiteralPath $main -Raw).TrimEnd() -cne 'fn main(){println!("ok");}') {
        throw 'The hook modified the working-tree source during the format check.'
    }

    $lintWarning = @'
fn value() -> i32 {
    let result = 42;
    result
}

fn main() {
    println!("{}", value());
}
'@
    Invoke-FixtureCommit $lintWarning 'Reject Clippy warnings' 'error: returning the result of a .* binding from a block'
    Invoke-FixtureCommit $lintWarning 'Reject a clean working tree masking a staged warning' `
        'Tracked files differ from the index' 'fn main() {}'

    Invoke-FixtureCommit 'fn main() {}' 'Accept clean code'
    # A documentation-only commit must not run Cargo, even with a broken toolchain.
    Set-Content (Join-Path $project 'note.md') 'Documentation' -NoNewline
    git -C $project add -- note.md
    if ($LASTEXITCODE -ne 0) { throw 'Could not stage documentation.' }
    $previous = $env:RUSTUP_TOOLCHAIN
    try {
        $env:RUSTUP_TOOLCHAIN = 'unavailable-hook-fixture'
        Invoke-FixtureCommit 'fn main() {}' 'Accept documentation without Cargo'
    } finally { $env:RUSTUP_TOOLCHAIN = $previous }

    Set-Content (Join-Path $project 'fixture.toml') 'value=1' -NoNewline
    git -C $project add -- fixture.toml
    if ($LASTEXITCODE -ne 0) { throw 'Could not stage TOML.' }
    Invoke-FixtureCommit 'fn main() {}' 'Reject unformatted TOML' 'fixture.toml|not properly formatted'

    Write-Output 'Generated pre-commit hook verified: bad format, Clippy warnings and unstaged tracked changes blocked; clean commit accepted.'
} finally {
    Remove-Item -LiteralPath $destination -Recurse -Force
}
