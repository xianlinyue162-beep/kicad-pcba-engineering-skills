[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$ProjectPath,

    [string]$OutputDir,

    [switch]$FailOnWarnings,

    [string]$KiCadCli = ''
)

$ErrorActionPreference = 'Stop'

function Resolve-KiCadCli {
    param([string]$Requested)

    if ($Requested) {
        $item = Get-Command $Requested -ErrorAction Stop
        return $item.Source
    }

    $cmd = Get-Command 'kicad-cli' -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $default = 'C:\Program Files\KiCad\10.0\bin\kicad-cli.exe'
    if (Test-Path -LiteralPath $default) { return $default }

    throw 'kicad-cli not found. Install KiCad 10.x and add kicad-cli to PATH, or pass -KiCadCli.'
}

function Find-KiCadFile {
    param(
        [string]$ProjectDir,
        [string]$BaseName,
        [string]$Extension
    )

    $preferred = Join-Path $ProjectDir ($BaseName + $Extension)
    if (Test-Path -LiteralPath $preferred) {
        return (Get-Item -LiteralPath $preferred).FullName
    }

    $candidates = @(Get-ChildItem -LiteralPath $ProjectDir -File -Filter ("*" + $Extension))
    if ($candidates.Count -eq 1) { return $candidates[0].FullName }
    if ($candidates.Count -eq 0) { throw "No $Extension file found next to project: $ProjectDir" }
    throw "Multiple $Extension files found next to project and no basename match: $ProjectDir"
}

function Invoke-KiCadCli {
    param(
        [string]$Executable,
        [string]$Step,
        [string[]]$Arguments,
        [string]$LogPath
    )

    Write-Host "==> $Step"
    Write-Host ($Executable + ' ' + ($Arguments -join ' '))
    $output = & $Executable @Arguments 2>&1
    $exitCode = $LASTEXITCODE
    $output | Set-Content -LiteralPath $LogPath -Encoding utf8
    return [pscustomobject]@{
        Step = $Step
        ExitCode = $exitCode
        Log = $LogPath
    }
}

function Get-SeverityStats {
    param(
        [string]$JsonPath,
        [ValidateSet('ERC','DRC')]
        [string]$Kind
    )

    $stats = [ordered]@{
        total = 0
        errors = 0
        warnings = 0
        exclusions = 0
        unknown = 0
    }

    if (-not (Test-Path -LiteralPath $JsonPath)) {
        $stats.errors = 1
        $stats.unknown = 1
        return [pscustomobject]$stats
    }

    $json = Get-Content -LiteralPath $JsonPath -Raw -Encoding utf8 | ConvertFrom-Json
    $items = @()
    if ($Kind -eq 'ERC') {
        foreach ($sheet in @($json.sheets)) { $items += @($sheet.violations) }
    }
    else {
        $items += @($json.violations)
        $items += @($json.unconnected_items)
        $items += @($json.schematic_parity)
    }

    foreach ($item in $items) {
        if ($null -eq $item) { continue }
        $stats.total++
        $severity = ''
        if ($item.PSObject.Properties.Name -contains 'severity') {
            $severity = [string]$item.severity
        }
        switch -Regex ($severity.ToLowerInvariant()) {
            '^error$' { $stats.errors++; break }
            '^warning$' { $stats.warnings++; break }
            '^exclusion$' { $stats.exclusions++; break }
            default { $stats.errors++; $stats.unknown++; break }
        }
    }

    return [pscustomobject]$stats
}

$project = Get-Item -LiteralPath $ProjectPath -ErrorAction Stop
if ($project.PSIsContainer -or $project.Extension -ne '.kicad_pro') {
    throw "Expected a .kicad_pro file, got: $ProjectPath"
}

$projectDir = $project.Directory.FullName
$baseName = $project.BaseName
$schematic = Find-KiCadFile -ProjectDir $projectDir -BaseName $baseName -Extension '.kicad_sch'
$board = Find-KiCadFile -ProjectDir $projectDir -BaseName $baseName -Extension '.kicad_pcb'
$cli = Resolve-KiCadCli -Requested $KiCadCli

if (-not $OutputDir) {
    $OutputDir = Join-Path $projectDir 'reports'
}
$reports = [System.IO.Path]::GetFullPath($OutputDir)
$gerberDir = Join-Path $reports 'gerbers'
$drillDir = Join-Path $reports 'drill'

New-Item -ItemType Directory -Force -Path $reports, $gerberDir, $drillDir | Out-Null
foreach ($path in @($gerberDir, $drillDir)) {
    Get-ChildItem -LiteralPath $path -Force -ErrorAction SilentlyContinue | Remove-Item -Force -Recurse
}
foreach ($file in @('erc.json','drc.json','schematic.pdf','bom.csv','positions.csv','gerbers.zip','drill.zip','check_summary.json')) {
    $target = Join-Path $reports $file
    if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Force }
}

$results = @()
$results += Invoke-KiCadCli -Executable $cli -Step 'ERC' -LogPath (Join-Path $reports 'erc.log') -Arguments @(
    'sch','erc','--format','json','--severity-all','--output',(Join-Path $reports 'erc.json'),$schematic
)
$results += Invoke-KiCadCli -Executable $cli -Step 'DRC' -LogPath (Join-Path $reports 'drc.log') -Arguments @(
    'pcb','drc','--format','json','--schematic-parity','--severity-all','--output',(Join-Path $reports 'drc.json'),$board
)
$results += Invoke-KiCadCli -Executable $cli -Step 'Schematic PDF' -LogPath (Join-Path $reports 'schematic_pdf.log') -Arguments @(
    'sch','export','pdf','--black-and-white','--output',(Join-Path $reports 'schematic.pdf'),$schematic
)
$results += Invoke-KiCadCli -Executable $cli -Step 'BOM CSV' -LogPath (Join-Path $reports 'bom.log') -Arguments @(
    'sch','export','bom','--output',(Join-Path $reports 'bom.csv'),
    '--fields','Reference,Value,Footprint,Datasheet,MPN,LCSC,QUANTITY,DNP',
    '--labels','Designator,Comment,Footprint,Datasheet,MPN,LCSC,Qty,DNP',
    '--group-by','Value,Footprint,MPN,LCSC,DNP',
    $schematic
)
$results += Invoke-KiCadCli -Executable $cli -Step 'Position CSV' -LogPath (Join-Path $reports 'positions.log') -Arguments @(
    'pcb','export','pos','--format','csv','--units','mm','--side','both','--output',(Join-Path $reports 'positions.csv'),$board
)
$results += Invoke-KiCadCli -Executable $cli -Step 'Gerbers' -LogPath (Join-Path $reports 'gerbers.log') -Arguments @(
    'pcb','export','gerbers','--board-plot-params','--output',$gerberDir,$board
)
$results += Invoke-KiCadCli -Executable $cli -Step 'Drill' -LogPath (Join-Path $reports 'drill.log') -Arguments @(
    'pcb','export','drill','--format','excellon','--excellon-units','mm','--excellon-zeros-format','decimal',
    '--excellon-separate-th','--generate-map','--map-format','pdf','--generate-report',
    '--report-path',(Join-Path $drillDir 'drill_report.txt'),'--output',$drillDir,$board
)

$gerberZip = Join-Path $reports 'gerbers.zip'
$drillZip = Join-Path $reports 'drill.zip'
if ((Get-ChildItem -LiteralPath $gerberDir -File -ErrorAction SilentlyContinue | Measure-Object).Count -gt 0) {
    Compress-Archive -Path (Join-Path $gerberDir '*') -DestinationPath $gerberZip -Force
}
if ((Get-ChildItem -LiteralPath $drillDir -File -ErrorAction SilentlyContinue | Measure-Object).Count -gt 0) {
    Compress-Archive -Path (Join-Path $drillDir '*') -DestinationPath $drillZip -Force
}

$ercStats = Get-SeverityStats -JsonPath (Join-Path $reports 'erc.json') -Kind ERC
$drcStats = Get-SeverityStats -JsonPath (Join-Path $reports 'drc.json') -Kind DRC

$summary = [ordered]@{
    project = $project.FullName
    schematic = $schematic
    board = $board
    kicad_cli = $cli
    reports = $reports
    fail_on_warnings = [bool]$FailOnWarnings
    erc = $ercStats
    drc = $drcStats
    outputs = [ordered]@{
        erc_json = (Join-Path $reports 'erc.json')
        drc_json = (Join-Path $reports 'drc.json')
        schematic_pdf = (Join-Path $reports 'schematic.pdf')
        bom_csv = (Join-Path $reports 'bom.csv')
        positions_csv = (Join-Path $reports 'positions.csv')
        gerbers_zip = $gerberZip
        drill_zip = $drillZip
    }
    commands = @($results | ForEach-Object {
        [ordered]@{ step = $_.Step; exit_code = $_.ExitCode; log = $_.Log }
    })
}

$summaryPath = Join-Path $reports 'check_summary.json'
$summary | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $summaryPath -Encoding utf8

$failedSteps = @($results | Where-Object { $_.ExitCode -ne 0 })
if ($failedSteps.Count -gt 0) {
    Write-Host "KiCad CLI command failed. See $summaryPath"
    exit 2
}
if ($ercStats.errors -gt 0 -or $drcStats.errors -gt 0) {
    Write-Host "ERC/DRC errors found. See $summaryPath"
    exit 1
}
if ($FailOnWarnings -and ($ercStats.warnings -gt 0 -or $drcStats.warnings -gt 0)) {
    Write-Host "ERC/DRC warnings found and -FailOnWarnings was set. See $summaryPath"
    exit 3
}

Write-Host "KiCad check completed successfully. See $summaryPath"
exit 0
