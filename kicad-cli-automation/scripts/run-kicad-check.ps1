[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$ProjectPath,

    [string]$OutputDir,

    [switch]$FailOnWarnings,

    [string]$KiCadCli = '',

    [string]$Variant = '',

    [string]$JobsetPath = '',

    [string]$JobsetOutput = '',

    [ValidateSet('Generic', 'JLCPCB')]
    [string]$AssemblyProvider = 'Generic',

    [ValidatePattern('^[^,]+$')]
    [string]$AssemblyPartField = 'Auto',

    [switch]$IncludeDnp,

    [switch]$UseBoardPlotSettings
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$modulePath = Join-Path $PSScriptRoot 'KiCadCheck.Common.psm1'
Import-Module -Name $modulePath -Force

function Resolve-KiCadCli {
    param([string]$Requested)

    if ($Requested) {
        $item = Get-Command $Requested -ErrorAction Stop
        return $item.Source
    }

    $cmd = Get-Command 'kicad-cli' -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $default = 'C:\Program Files\KiCad\10.0\bin\kicad-cli.exe'
    if (Test-Path -LiteralPath $default -PathType Leaf) { return $default }

    throw 'kicad-cli not found. Install KiCad 10.x and add kicad-cli to PATH, or pass -KiCadCli.'
}

function Find-KiCadFile {
    param(
        [string]$ProjectDir,
        [string]$BaseName,
        [string]$Extension
    )

    $preferred = Join-Path $ProjectDir ($BaseName + $Extension)
    if (Test-Path -LiteralPath $preferred -PathType Leaf) {
        return (Get-Item -LiteralPath $preferred).FullName
    }

    $candidates = @(Get-ChildItem -LiteralPath $ProjectDir -File -Filter ('*' + $Extension))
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
    $previousErrorActionPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $output = & $Executable @Arguments 2>&1
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previousErrorActionPreference
    }
    $output | Set-Content -LiteralPath $LogPath -Encoding UTF8
    return [pscustomobject]@{
        Step = $Step
        ExitCode = $exitCode
        Log = $LogPath
        Arguments = $Arguments
    }
}

function Compress-ManagedDirectory {
    param(
        [string]$Directory,
        [string]$Destination
    )

    $files = @(Get-ChildItem -LiteralPath $Directory -File -ErrorAction SilentlyContinue)
    if ($files.Count -eq 0) { return }
    Compress-Archive -LiteralPath @($files.FullName) -DestinationPath $Destination -Force
}

function Test-OutputFile {
    param([string]$Path)
    return (Test-Path -LiteralPath $Path -PathType Leaf) -and ((Get-Item -LiteralPath $Path).Length -gt 0)
}

function Add-VariantOption {
    param(
        [string[]]$Arguments,
        [string]$SelectedVariant
    )

    if ($SelectedVariant) { return @($Arguments + @('--variant', $SelectedVariant)) }
    return @($Arguments)
}

function Resolve-AssemblyPartField {
    param(
        [string]$Requested,
        [string]$SchematicPath
    )

    $content = Get-Content -LiteralPath $SchematicPath -Raw -Encoding UTF8
    $fieldNames = @([regex]::Matches($content, '(?m)^\s*\(property\s+"([^"]+)"') | ForEach-Object {
        $_.Groups[1].Value
    } | Select-Object -Unique)

    if ($Requested -eq 'Auto') {
        foreach ($candidate in @('LCSC Part #', 'JLCPCB Part #', 'LCSC', 'JLC')) {
            if ($fieldNames -contains $candidate) { return $candidate }
        }
        return 'LCSC'
    }

    if ($Requested.Contains('#') -and $fieldNames -notcontains $Requested) {
        throw "Assembly part field '$Requested' does not exist in the schematic. KiCad 10 may crash when an unknown custom field contains '#'; use -AssemblyPartField Auto or an existing field name."
    }
    return $Requested
}

$project = Get-Item -LiteralPath $ProjectPath -ErrorAction Stop
if ($project.PSIsContainer -or $project.Extension -ne '.kicad_pro') {
    throw "Expected a .kicad_pro file, got: $ProjectPath"
}

$projectDir = $project.Directory.FullName
$baseName = $project.BaseName
$schematic = Find-KiCadFile -ProjectDir $projectDir -BaseName $baseName -Extension '.kicad_sch'
$board = Find-KiCadFile -ProjectDir $projectDir -BaseName $baseName -Extension '.kicad_pcb'
$resolvedAssemblyPartField = Resolve-AssemblyPartField -Requested $AssemblyPartField -SchematicPath $schematic
$cli = Resolve-KiCadCli -Requested $KiCadCli
$cliVersionOutput = & $cli version 2>&1
$cliVersionExitCode = $LASTEXITCODE
$cliVersion = ($cliVersionOutput | Out-String).Trim()
if ($cliVersionExitCode -ne 0 -or $cliVersion -notmatch '^10\.') {
    throw "This script requires KiCad CLI 10.x; detected '$cliVersion'."
}

$jobset = $null
if ($JobsetPath) {
    $jobset = Get-Item -LiteralPath $JobsetPath -ErrorAction Stop
    if ($jobset.PSIsContainer -or $jobset.Extension -ne '.kicad_jobset') {
        throw "Expected a .kicad_jobset file, got: $JobsetPath"
    }
}
elseif ($JobsetOutput) {
    throw '-JobsetOutput requires -JobsetPath.'
}

if (-not $OutputDir) {
    $runName = if ($Variant) { $Variant -replace '[^A-Za-z0-9._-]', '_' } else { 'default' }
    $OutputDir = Join-Path $projectDir (Join-Path 'reports\kicad-check' $runName)
}
$managedOutput = Initialize-KiCadManagedOutput -OutputPath $OutputDir -ProjectDirectory $projectDir
$reports = $managedOutput.path
$gerberDir = Join-Path $reports 'gerbers'
$drillDir = Join-Path $reports 'drill'
New-Item -ItemType Directory -Force -Path $gerberDir, $drillDir | Out-Null

$paths = [ordered]@{
    erc_json = Join-Path $reports 'erc.json'
    drc_json = Join-Path $reports 'drc.json'
    schematic_pdf = Join-Path $reports 'schematic.pdf'
    bom_csv = Join-Path $reports 'bom.csv'
    positions_csv = Join-Path $reports 'positions.csv'
    assembly_bom_csv = Join-Path $reports 'assembly-bom.csv'
    assembly_cpl_csv = Join-Path $reports 'assembly-cpl.csv'
    gerbers_zip = Join-Path $reports 'gerbers.zip'
    drill_zip = Join-Path $reports 'drill.zip'
    summary = Join-Path $reports 'check_summary.json'
    manifest = $managedOutput.manifest
}
if ($AssemblyProvider -eq 'JLCPCB') {
    $paths.jlcpcb_bom_csv = Join-Path $reports 'jlcpcb-bom.csv'
    $paths.jlcpcb_cpl_csv = Join-Path $reports 'jlcpcb-cpl.csv'
}

$results = @()
$validationErrors = @()
$validationWarnings = @()
$consistency = $null
$gerberValidation = $null
$drillValidation = $null
$exitCode = 2

try {
    $ercArgs = @('sch', 'erc', '--format', 'json', '--severity-all', '--output', $paths.erc_json, $schematic)
    $results += Invoke-KiCadCli -Executable $cli -Step 'ERC' -LogPath (Join-Path $reports 'erc.log') -Arguments $ercArgs

    $drcArgs = @('pcb', 'drc', '--format', 'json', '--schematic-parity', '--severity-all', '--refill-zones', '--output', $paths.drc_json, $board)
    $results += Invoke-KiCadCli -Executable $cli -Step 'DRC' -LogPath (Join-Path $reports 'drc.log') -Arguments $drcArgs

    $pdfArgs = Add-VariantOption -Arguments @('sch', 'export', 'pdf', '--black-and-white', '--output', $paths.schematic_pdf) -SelectedVariant $Variant
    $pdfArgs += $schematic
    $results += Invoke-KiCadCli -Executable $cli -Step 'Schematic PDF' -LogPath (Join-Path $reports 'schematic_pdf.log') -Arguments $pdfArgs

    $bomFields = "Reference,Value,Footprint,Datasheet,MPN,$resolvedAssemblyPartField,DNP,EXCLUDE_FROM_BOARD"
    $bomLabels = 'Designator,Comment,Footprint,Datasheet,MPN,Assembly Part #,DNP,Exclude From Board'
    $bomArgs = @(
        'sch', 'export', 'bom', '--output', $paths.bom_csv,
        '--fields', $bomFields,
        '--labels', $bomLabels
    )
    if (-not $IncludeDnp) { $bomArgs += '--exclude-dnp' }
    $bomArgs = Add-VariantOption -Arguments $bomArgs -SelectedVariant $Variant
    $bomArgs += $schematic
    $results += Invoke-KiCadCli -Executable $cli -Step 'BOM CSV' -LogPath (Join-Path $reports 'bom.log') -Arguments $bomArgs

    $positionArgs = @('pcb', 'export', 'pos', '--format', 'csv', '--units', 'mm', '--side', 'both', '--output', $paths.positions_csv)
    if (-not $IncludeDnp) { $positionArgs += '--exclude-dnp' }
    $positionArgs = Add-VariantOption -Arguments $positionArgs -SelectedVariant $Variant
    $positionArgs += $board
    $results += Invoke-KiCadCli -Executable $cli -Step 'Position CSV' -LogPath (Join-Path $reports 'positions.log') -Arguments $positionArgs

    $gerberArgs = @('pcb', 'export', 'gerbers')
    if ($UseBoardPlotSettings) {
        $gerberArgs += '--board-plot-params'
    }
    else {
        $plotLayers = @((Get-KiCadBoardCopperLayers -BoardPath $board) + @('F.Mask', 'B.Mask', 'F.SilkS', 'B.SilkS', 'Edge.Cuts'))
        $gerberArgs += @('--layers', ($plotLayers -join ','))
    }
    $gerberArgs += @('--check-zones', '--output', $gerberDir)
    $gerberArgs = Add-VariantOption -Arguments $gerberArgs -SelectedVariant $Variant
    $gerberArgs += $board
    $results += Invoke-KiCadCli -Executable $cli -Step 'Gerbers' -LogPath (Join-Path $reports 'gerbers.log') -Arguments $gerberArgs

    $drillArgs = @(
        'pcb', 'export', 'drill', '--format', 'excellon', '--excellon-units', 'mm',
        '--excellon-zeros-format', 'decimal', '--excellon-separate-th', '--generate-map',
        '--map-format', 'pdf', '--generate-report', '--report-path', (Join-Path $drillDir 'drill_report.txt'),
        '--output', $drillDir, $board
    )
    $results += Invoke-KiCadCli -Executable $cli -Step 'Drill' -LogPath (Join-Path $reports 'drill.log') -Arguments $drillArgs

    if ($jobset) {
        $jobsetArgs = @('jobset', 'run', '--stop-on-error', '--file', $jobset.FullName)
        if ($JobsetOutput) { $jobsetArgs += @('--output', $JobsetOutput) }
        $jobsetArgs += $project.FullName
        $results += Invoke-KiCadCli -Executable $cli -Step 'Jobset' -LogPath (Join-Path $reports 'jobset.log') -Arguments $jobsetArgs
    }

    if (Test-OutputFile $paths.bom_csv) {
        try {
            Convert-KiCadBomToAssembly -InputPath $paths.bom_csv -OutputPath $paths.assembly_bom_csv | Out-Null
        }
        catch { $validationErrors += $_.Exception.Message }
    }
    if (Test-OutputFile $paths.positions_csv) {
        try {
            Convert-KiCadPositionsToAssembly -InputPath $paths.positions_csv -OutputPath $paths.assembly_cpl_csv | Out-Null
        }
        catch { $validationErrors += $_.Exception.Message }
    }

    if ($AssemblyProvider -eq 'JLCPCB' -and (Test-OutputFile $paths.assembly_bom_csv) -and (Test-OutputFile $paths.assembly_cpl_csv)) {
        try {
            Convert-AssemblyBomToJlcpcb -InputPath $paths.assembly_bom_csv -OutputPath $paths.jlcpcb_bom_csv | Out-Null
            Copy-Item -LiteralPath $paths.assembly_cpl_csv -Destination $paths.jlcpcb_cpl_csv -Force
        }
        catch { $validationErrors += $_.Exception.Message }
    }

    Compress-ManagedDirectory -Directory $gerberDir -Destination $paths.gerbers_zip
    Compress-ManagedDirectory -Directory $drillDir -Destination $paths.drill_zip

    foreach ($required in @(
        $paths.erc_json, $paths.drc_json, $paths.schematic_pdf, $paths.bom_csv,
        $paths.positions_csv, $paths.assembly_bom_csv, $paths.assembly_cpl_csv,
        $paths.gerbers_zip, $paths.drill_zip
    )) {
        if (-not (Test-OutputFile $required)) { $validationErrors += "Required output is missing or empty: $required" }
    }
    if ($AssemblyProvider -eq 'JLCPCB') {
        foreach ($required in @($paths.jlcpcb_bom_csv, $paths.jlcpcb_cpl_csv)) {
            if (-not (Test-OutputFile $required)) { $validationErrors += "Required JLCPCB output is missing or empty: $required" }
        }
    }

    if ((Test-OutputFile $paths.assembly_bom_csv) -and (Test-OutputFile $paths.assembly_cpl_csv)) {
        try {
            $consistency = Test-KiCadAssemblyConsistency -BomPath $paths.assembly_bom_csv -CplPath $paths.assembly_cpl_csv
            $validationErrors += @($consistency.errors)
            $validationWarnings += @($consistency.warnings)
            if ($AssemblyProvider -eq 'JLCPCB') {
                $missingLcsc = @(Import-Csv -LiteralPath $paths.jlcpcb_bom_csv | Where-Object { -not ([string]$_.'LCSC Part #').Trim() } | ForEach-Object { $_.Designator })
                if ($missingLcsc.Count -gt 0) {
                    $validationWarnings += "JLCPCB BOM rows missing LCSC Part #: $($missingLcsc -join ', ')"
                }
            }
        }
        catch { $validationErrors += "Assembly consistency validation failed: $($_.Exception.Message)" }
    }

    if ((Test-Path -LiteralPath $gerberDir) -and (Test-OutputFile $paths.gerbers_zip)) {
        try {
            $gerberValidation = Test-KiCadGerberOutput -GerberDirectory $gerberDir -ZipPath $paths.gerbers_zip
            $validationErrors += @($gerberValidation.errors)
            $validationWarnings += @($gerberValidation.warnings)
        }
        catch { $validationErrors += "Gerber validation failed: $($_.Exception.Message)" }
    }
    if ((Test-Path -LiteralPath $drillDir) -and (Test-OutputFile $paths.drill_zip)) {
        try {
            $drillValidation = Test-KiCadDrillOutput -DrillDirectory $drillDir -ZipPath $paths.drill_zip
            $validationErrors += @($drillValidation.errors)
            $validationWarnings += @($drillValidation.warnings)
        }
        catch { $validationErrors += "Drill validation failed: $($_.Exception.Message)" }
    }

    $ercStats = Get-KiCadSeverityStats -JsonPath $paths.erc_json -Kind ERC
    $drcStats = Get-KiCadSeverityStats -JsonPath $paths.drc_json -Kind DRC
    if ($ercStats.exclusions -gt 0) { $validationWarnings += "ERC contains $($ercStats.exclusions) excluded violations; review their comments and applicability." }
    if ($drcStats.exclusions -gt 0) { $validationWarnings += "DRC contains $($drcStats.exclusions) excluded violations; review their comments and applicability." }

    $failedSteps = @($results | Where-Object { $_.ExitCode -ne 0 })
    $automationStatus = 'PASS'
    if ($failedSteps.Count -gt 0) {
        $automationStatus = 'NOT_READY_FOR_PCBA_UPLOAD'
        $exitCode = 2
    }
    elseif ($ercStats.errors -gt 0 -or $drcStats.errors -gt 0) {
        $automationStatus = 'FAIL'
        $exitCode = 1
    }
    elseif ($validationErrors.Count -gt 0) {
        $automationStatus = if ($consistency -and -not $consistency.valid) { 'FAIL' } else { 'NOT_READY_FOR_PCBA_UPLOAD' }
        $exitCode = 4
    }
    elseif ($FailOnWarnings -and ($ercStats.warnings -gt 0 -or $drcStats.warnings -gt 0 -or $validationWarnings.Count -gt 0)) {
        $automationStatus = 'PASS_WITH_CONDITIONS'
        $exitCode = 3
    }
    else {
        if ($ercStats.warnings -gt 0 -or $drcStats.warnings -gt 0 -or $validationWarnings.Count -gt 0) {
            $automationStatus = 'PASS_WITH_CONDITIONS'
        }
        $exitCode = 0
    }

    $summary = [ordered]@{
        schema_version = 2
        generated_at = (Get-Date).ToString('o')
        project = $project.FullName
        schematic = $schematic
        board = $board
        kicad_cli = [ordered]@{ path = $cli; version = $cliVersion; required_major = 10 }
        reports = $reports
        variant = if ($Variant) { $Variant } else { 'default' }
        assembly_provider = $AssemblyProvider
        assembly_part_field = [ordered]@{ requested = $AssemblyPartField; resolved = $resolvedAssemblyPartField }
        include_dnp = [bool]$IncludeDnp
        fail_on_warnings = [bool]$FailOnWarnings
        use_board_plot_settings = [bool]$UseBoardPlotSettings
        automation_status = $automationStatus
        ready_for_pcba_upload = $false
        readiness_note = 'Automation validates generated artifacts only; final READY requires release checklist, board-house rules, DFM, and human assembly review.'
        erc = $ercStats
        drc = $drcStats
        manufacturing_validation = [ordered]@{
            valid = ($validationErrors.Count -eq 0)
            errors = @($validationErrors | Select-Object -Unique)
            warnings = @($validationWarnings | Select-Object -Unique)
            assembly_consistency = $consistency
            gerbers = $gerberValidation
            drill = $drillValidation
            provider_note = if ($AssemblyProvider -eq 'JLCPCB') { 'Headers and units are normalized for JLCPCB; rotation, polarity, part matching, and upload preview still require human verification.' } else { 'Generic assembly files are not claimed to match a specific assembler schema.' }
        }
        jobset = if ($jobset) { [ordered]@{ path = $jobset.FullName; output = $JobsetOutput } } else { $null }
        outputs = $paths
        commands = @($results | ForEach-Object {
            [ordered]@{ step = $_.Step; exit_code = $_.ExitCode; log = $_.Log; arguments = $_.Arguments }
        })
    }
    $summary | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $paths.summary -Encoding UTF8

    switch ($exitCode) {
        0 { Write-Host "KiCad automated scope completed with status $automationStatus. See $($paths.summary)" }
        1 { Write-Host "ERC/DRC errors found. See $($paths.summary)" }
        2 { Write-Host "A KiCad CLI command failed. See $($paths.summary)" }
        3 { Write-Host "Warnings or review conditions found and -FailOnWarnings was set. See $($paths.summary)" }
        4 { Write-Host "Manufacturing output validation failed. See $($paths.summary)" }
    }
}
finally {
    Save-KiCadOutputManifest -OutputPath $reports | Out-Null
}

exit $exitCode
