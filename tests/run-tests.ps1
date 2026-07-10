[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repoRoot = Split-Path -Parent $PSScriptRoot
$modulePath = Join-Path $repoRoot 'kicad-cli-automation\scripts\KiCadCheck.Common.psm1'
$mainScriptPath = Join-Path $repoRoot 'kicad-cli-automation\scripts\run-kicad-check.ps1'
Import-Module -Name $modulePath -Force

$script:Failures = 0

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw $Message }
}

function Assert-Equal {
    param($Actual, $Expected, [string]$Message)
    if ($Actual -ne $Expected) { throw "$Message (expected '$Expected', got '$Actual')" }
}

function Assert-Throws {
    param([scriptblock]$Block, [string]$Pattern)
    $threw = $false
    try { & $Block }
    catch {
        $threw = $true
        if ($Pattern -and $_.Exception.Message -notlike "*$Pattern*") {
            throw "Exception did not contain '$Pattern': $($_.Exception.Message)"
        }
    }
    if (-not $threw) { throw "Expected exception containing '$Pattern'" }
}

function Invoke-TestCase {
    param([string]$Name, [scriptblock]$Block)
    try {
        & $Block
        Write-Output "PASS $Name"
    }
    catch {
        $script:Failures++
        Write-Error "FAIL ${Name}: $($_.Exception.Message)"
    }
}

$tempBase = [System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath()).TrimEnd([System.IO.Path]::DirectorySeparatorChar)
$testRoot = Join-Path $tempBase ("kicad-skills-tests-{0}-{1}" -f $PID, [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $testRoot | Out-Null

try {
    Invoke-TestCase 'PowerShell syntax' {
        foreach ($path in @($modulePath, $mainScriptPath)) {
            $tokens = $null
            $errors = $null
            [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors) | Out-Null
            Assert-Equal $errors.Count 0 "Parser errors in $path"
        }
    }

    Invoke-TestCase 'DRC exclusions and ignored checks' {
        $jsonPath = Join-Path $testRoot 'drc.json'
        [ordered]@{
            ignored_checks = @([ordered]@{ key = 'ignored_rule'; description = 'Fixture' })
            violations = @(
                [ordered]@{ severity = 'error'; excluded = $false; description = 'active error' },
                [ordered]@{ severity = 'warning'; description = 'active warning' },
                [ordered]@{ severity = 'error'; excluded = $true; exclusion_comment = 'reviewed exception' }
            )
            unconnected_items = @()
            schematic_parity = @()
        } | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $jsonPath -Encoding UTF8

        $stats = Get-KiCadSeverityStats -JsonPath $jsonPath -Kind DRC
        Assert-Equal $stats.total 3 'total violation count'
        Assert-Equal $stats.active 2 'active violation count'
        Assert-Equal $stats.errors 1 'active error count'
        Assert-Equal $stats.warnings 1 'active warning count'
        Assert-Equal $stats.exclusions 1 'exclusion count'
        Assert-Equal $stats.ignored_checks 1 'ignored check count'
        Assert-Equal $stats.exclusion_comments[0] 'reviewed exception' 'exclusion comment'
    }

    Invoke-TestCase 'Managed output cleanup and refusal rules' {
        $projectDir = Join-Path $testRoot 'project'
        New-Item -ItemType Directory -Path $projectDir | Out-Null

        Assert-Throws { Initialize-KiCadManagedOutput -OutputPath $projectDir -ProjectDirectory $projectDir } 'project directory'

        $unowned = Join-Path $testRoot 'unowned'
        New-Item -ItemType Directory -Path $unowned | Out-Null
        $sentinel = Join-Path $unowned 'sentinel.txt'
        'keep' | Set-Content -LiteralPath $sentinel -Encoding UTF8
        Assert-Throws { Initialize-KiCadManagedOutput -OutputPath $unowned -ProjectDirectory $projectDir } 'not owned'
        Assert-True (Test-Path -LiteralPath $sentinel) 'unowned sentinel was removed'

        $owned = Join-Path $testRoot 'owned'
        Initialize-KiCadManagedOutput -OutputPath $owned -ProjectDirectory $projectDir | Out-Null
        $generated = Join-Path $owned 'generated.txt'
        'generated' | Set-Content -LiteralPath $generated -Encoding UTF8
        $manifest = Save-KiCadOutputManifest -OutputPath $owned
        Assert-Equal $manifest.files.Count 1 'manifest file count'
        Assert-Equal $manifest.files[0].sha256.Length 64 'manifest SHA-256 length'
        Initialize-KiCadManagedOutput -OutputPath $owned -ProjectDirectory $projectDir | Out-Null
        Assert-True (-not (Test-Path -LiteralPath $generated)) 'manifest-listed file was not cleaned'

        $mixed = Join-Path $testRoot 'mixed'
        Initialize-KiCadManagedOutput -OutputPath $mixed -ProjectDirectory $projectDir | Out-Null
        'generated' | Set-Content -LiteralPath (Join-Path $mixed 'generated.txt') -Encoding UTF8
        Save-KiCadOutputManifest -OutputPath $mixed | Out-Null
        $userFile = Join-Path $mixed 'user-file.txt'
        'keep' | Set-Content -LiteralPath $userFile -Encoding UTF8
        Assert-Throws { Initialize-KiCadManagedOutput -OutputPath $mixed -ProjectDirectory $projectDir } 'not listed'
        Assert-True (Test-Path -LiteralPath $userFile) 'unmanaged file was removed'
    }

    Invoke-TestCase 'Copper layer discovery' {
        $boardPath = Join-Path $testRoot 'fixture.kicad_pcb'
        @'
(kicad_pcb
  (layers
    (0 "F.Cu" signal)
    (4 "In1.Cu" power)
    (31 "B.Cu" signal)
  )
)
'@ | Set-Content -LiteralPath $boardPath -Encoding UTF8
        $layers = @(Get-KiCadBoardCopperLayers -BoardPath $boardPath)
        Assert-Equal ($layers -join ',') 'F.Cu,In1.Cu,B.Cu' 'active copper layers'
    }

    Invoke-TestCase 'BOM and CPL conversion and consistency' {
        $bomPath = Join-Path $testRoot 'bom.csv'
        $positionsPath = Join-Path $testRoot 'positions.csv'
        @(
            [pscustomobject][ordered]@{ Designator='R1'; Comment='10k'; Footprint='R_0603'; Datasheet='r.pdf'; MPN='M1'; 'Assembly Part #'='C1'; DNP=''; 'Exclude From Board'='' },
            [pscustomobject][ordered]@{ Designator='U1'; Comment='MCU'; Footprint='QFN'; Datasheet='u.pdf'; MPN='M2'; 'Assembly Part #'='C2'; DNP=''; 'Exclude From Board'='' },
            [pscustomobject][ordered]@{ Designator='LOGO1'; Comment='Logo'; Footprint='Logo'; Datasheet=''; MPN=''; 'Assembly Part #'=''; DNP=''; 'Exclude From Board'='true' }
        ) | Export-Csv -LiteralPath $bomPath -NoTypeInformation -Encoding UTF8
        @(
            [pscustomobject][ordered]@{ Ref='R1'; Val='10k'; Package='R_0603'; PosX='1.0'; PosY='2.0'; Rot='0'; Side='top' },
            [pscustomobject][ordered]@{ Ref='U1'; Val='MCU'; Package='QFN'; PosX='3.0'; PosY='4.0'; Rot='90'; Side='bottom' }
        ) | Export-Csv -LiteralPath $positionsPath -NoTypeInformation -Encoding UTF8

        $assemblyBom = Join-Path $testRoot 'assembly-bom.csv'
        $assemblyCpl = Join-Path $testRoot 'assembly-cpl.csv'
        Convert-KiCadBomToAssembly -InputPath $bomPath -OutputPath $assemblyBom | Out-Null
        Convert-KiCadPositionsToAssembly -InputPath $positionsPath -OutputPath $assemblyCpl | Out-Null
        $result = Test-KiCadAssemblyConsistency -BomPath $assemblyBom -CplPath $assemblyCpl
        Assert-True $result.valid 'matching BOM/CPL was rejected'
        Assert-Equal $result.bom_reference_count 2 'BOM reference count'
        Assert-Equal $result.cpl_reference_count 2 'CPL reference count'

        $jlcBom = Join-Path $testRoot 'jlcpcb-bom.csv'
        Convert-AssemblyBomToJlcpcb -InputPath $assemblyBom -OutputPath $jlcBom | Out-Null
        $jlcHeaders = @((Import-Csv -LiteralPath $jlcBom)[0].PSObject.Properties.Name)
        Assert-Equal ($jlcHeaders -join ',') 'Comment,Designator,Footprint,LCSC Part #' 'JLCPCB BOM headers'

        $badPositions = Join-Path $testRoot 'bad-positions.csv'
        @(
            [pscustomobject][ordered]@{ Ref='R1'; Val='10k'; Package='R_0603'; PosX='1.0'; PosY='2.0'; Rot='0'; Side='top' },
            [pscustomobject][ordered]@{ Ref='U2'; Val='MCU'; Package='QFN'; PosX='3.0'; PosY='4.0'; Rot='90'; Side='bottom' }
        ) | Export-Csv -LiteralPath $badPositions -NoTypeInformation -Encoding UTF8
        $badCpl = Join-Path $testRoot 'bad-cpl.csv'
        Convert-KiCadPositionsToAssembly -InputPath $badPositions -OutputPath $badCpl | Out-Null
        $badResult = Test-KiCadAssemblyConsistency -BomPath $assemblyBom -CplPath $badCpl
        Assert-True (-not $badResult.valid) 'mismatched BOM/CPL was accepted'
        Assert-True ($badResult.bom_only -contains 'U1') 'BOM-only reference was not reported'
        Assert-True ($badResult.cpl_only -contains 'U2') 'CPL-only reference was not reported'
    }

    Invoke-TestCase 'Gerber and drill validation' {
        $gerberDir = Join-Path $testRoot 'gerbers'
        New-Item -ItemType Directory -Path $gerberDir | Out-Null
        $attributes = @(
            [ordered]@{ Path='top.gbr'; FileFunction='Copper,L1,Top' },
            [ordered]@{ Path='bottom.gbr'; FileFunction='Copper,L2,Bot' },
            [ordered]@{ Path='top-mask.gbr'; FileFunction='SolderMask,Top' },
            [ordered]@{ Path='bottom-mask.gbr'; FileFunction='SolderMask,Bot' },
            [ordered]@{ Path='edge.gbr'; FileFunction='Profile' },
            [ordered]@{ Path='top-silk.gbr'; FileFunction='Legend,Top' }
        )
        foreach ($attribute in $attributes) { 'G04 fixture*' | Set-Content -LiteralPath (Join-Path $gerberDir $attribute.Path) -Encoding ASCII }
        [ordered]@{ GeneralSpecs=[ordered]@{ LayerNumber=2 }; FilesAttributes=$attributes } |
            ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $gerberDir 'fixture-job.gbrjob') -Encoding UTF8
        $gerberZip = Join-Path $testRoot 'gerbers.zip'
        Compress-Archive -LiteralPath @((Get-ChildItem -LiteralPath $gerberDir -File).FullName) -DestinationPath $gerberZip
        $gerberResult = Test-KiCadGerberOutput -GerberDirectory $gerberDir -ZipPath $gerberZip
        Assert-True $gerberResult.valid 'complete Gerber package was rejected'
        Assert-Equal $gerberResult.layer_count 2 'Gerber layer count'

        $badGerberDir = Join-Path $testRoot 'bad-gerbers'
        New-Item -ItemType Directory -Path $badGerberDir | Out-Null
        $badAttributes = @(
            [ordered]@{ Path='top.gbr'; FileFunction='Copper,L1,Top' },
            [ordered]@{ Path='bottom.gbr'; FileFunction='Copper,L2,Bot' }
        )
        foreach ($attribute in $badAttributes) { 'G04 fixture*' | Set-Content -LiteralPath (Join-Path $badGerberDir $attribute.Path) -Encoding ASCII }
        [ordered]@{ GeneralSpecs=[ordered]@{ LayerNumber=2 }; FilesAttributes=$badAttributes } |
            ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $badGerberDir 'fixture-job.gbrjob') -Encoding UTF8
        $badGerberZip = Join-Path $testRoot 'bad-gerbers.zip'
        Compress-Archive -LiteralPath @((Get-ChildItem -LiteralPath $badGerberDir -File).FullName) -DestinationPath $badGerberZip
        $badGerberResult = Test-KiCadGerberOutput -GerberDirectory $badGerberDir -ZipPath $badGerberZip
        Assert-True (-not $badGerberResult.valid) 'incomplete Gerber package was accepted'
        Assert-True (($badGerberResult.errors -join ' ') -like '*profile*') 'missing profile was not reported'

        $drillDir = Join-Path $testRoot 'drill'
        New-Item -ItemType Directory -Path $drillDir | Out-Null
        'M48' | Set-Content -LiteralPath (Join-Path $drillDir 'fixture-PTH.drl') -Encoding ASCII
        '%PDF-fixture' | Set-Content -LiteralPath (Join-Path $drillDir 'fixture-map.pdf') -Encoding ASCII
        'Drill report' | Set-Content -LiteralPath (Join-Path $drillDir 'drill_report.txt') -Encoding ASCII
        $drillZip = Join-Path $testRoot 'drill.zip'
        Compress-Archive -LiteralPath @((Get-ChildItem -LiteralPath $drillDir -File).FullName) -DestinationPath $drillZip
        $drillResult = Test-KiCadDrillOutput -DrillDirectory $drillDir -ZipPath $drillZip
        Assert-True $drillResult.valid 'complete drill package was rejected'
    }

    Invoke-TestCase 'Variant, jobset, zone, and DNP command contract' {
        $scriptText = Get-Content -LiteralPath $mainScriptPath -Raw -Encoding UTF8
        foreach ($token in @('--variant', "'jobset', 'run'", '--stop-on-error', '--refill-zones', '--check-zones', '--exclude-dnp')) {
            Assert-True ($scriptText.Contains($token)) "main script is missing $token"
        }
    }
}
finally {
    $resolvedTestRoot = [System.IO.Path]::GetFullPath($testRoot)
    $expectedPrefix = $tempBase + [System.IO.Path]::DirectorySeparatorChar + 'kicad-skills-tests-'
    if ($resolvedTestRoot.StartsWith($expectedPrefix, [System.StringComparison]::OrdinalIgnoreCase) -and (Test-Path -LiteralPath $resolvedTestRoot)) {
        Remove-Item -LiteralPath $resolvedTestRoot -Recurse -Force
    }
}

if ($script:Failures -gt 0) {
    Write-Error "$($script:Failures) test case(s) failed."
    exit 1
}

Write-Output 'PASS all PowerShell tests'
