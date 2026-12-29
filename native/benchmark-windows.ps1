param(
    [Parameter(Mandatory)][string]$Compiler,
    [Parameter(Mandatory)][string]$Base
)
$ErrorActionPreference = 'Stop'
function Invoke-Checked([string]$Program, [string[]]$Arguments) {
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Program failed ($LASTEXITCODE)" }
}
$Compiler = (Resolve-Path $Compiler).Path
$Base = (Resolve-Path $Base).Path
Push-Location $PSScriptRoot
try {
    foreach ($variant in 'normal','small') {
        $dir = "dist/$variant"
        $small = if ($variant -eq 'normal') { 'OFF' } else { 'ON' }
        Invoke-Checked cmake @('-S','.','-B',$dir,'-A','x64',"-DGIS_SMALL=$small",'-DGIS_BENCHMARK=ON')
        Invoke-Checked cmake @('--build',$dir,'--config','Release')
        Invoke-Checked ctest @('--test-dir',$dir,'-C','Release','--output-on-failure')
    }
    $output = Join-Path $PSScriptRoot 'dist\idle.exe'
    if (Test-Path $output) { Remove-Item -LiteralPath $output }
    $arguments = '/in "idle.ahk" /out "{0}" /base "{1}" /compress 0' -f $output,$Base
    $build = Start-Process $Compiler -ArgumentList $arguments -Wait -PassThru
    if ($build.ExitCode -ne 0 -or !(Test-Path $output)) { throw 'Ahk2Exe failed' }
    Invoke-Checked python @('benchmark.py')
} finally {
    Pop-Location
}
