#Requires -Version 7.0
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot/..
try {
    $tree = cargo tree --edges normal --prefix none --format '{p}'
    if ($LASTEXITCODE -ne 0 -or !$tree) { throw 'Cannot inspect application dependencies.' }
    if ($tree -match '^(bevy_dylib|bevy_app_dev_link|bevy_brp_runtime) ') { throw 'Development dependency in default build.' }
    $messages = cargo build --release --message-format=json-render-diagnostics
    if ($LASTEXITCODE -ne 0) { throw 'Release build failed.' }
    $exe = @($messages | ConvertFrom-Json | Where-Object { $_.reason -eq 'compiler-artifact' -and 'bin' -in $_.target.kind -and $_.executable } | ForEach-Object executable)
    if ($exe.Count -ne 1) { throw 'Expected one release application.' }
    $imports = dumpbin /NOLOGO /DEPENDENTS $exe[0]
    if ($LASTEXITCODE -ne 0 -or !($imports -match '\.dll\s*$')) { throw 'Cannot inspect PE dependencies.' }
    $unexpected = $imports -match '^\s*(bevy_dylib|bevy_app_dev_link|std)(-[\da-f]+)?\.dll\s*$'
    if ($unexpected) { throw "Development DLL imports: $unexpected" }
    Write-Output "Verified $exe"
} finally { Pop-Location }
