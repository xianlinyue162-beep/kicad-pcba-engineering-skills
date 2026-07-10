Set-StrictMode -Version Latest

$script:OutputOwner = 'kicad-pcba-engineering-skills/run-kicad-check'
$script:OwnerFileName = '.kicad-check-owner.json'
$script:ManifestFileName = 'output-manifest.json'

function Get-ObjectPropertyValue {
    param(
        [Parameter(Mandatory = $true)]$InputObject,
        [Parameter(Mandatory = $true)][string]$Name,
        $Default = $null
    )

    $property = $InputObject.PSObject.Properties[$Name]
    if ($null -eq $property) { return $Default }
    return $property.Value
}

function ConvertTo-KiCadBoolean {
    param($Value)

    if ($Value -is [bool]) { return $Value }
    if ($null -eq $Value) { return $false }
    return ([string]$Value).Trim().ToLowerInvariant() -in @('1', 'true', 'yes', 'y', 'x', 'dnp', 'exclude', 'excluded')
}

function Get-KiCadSeverityStats {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$JsonPath,
        [Parameter(Mandatory = $true)][ValidateSet('ERC', 'DRC')][string]$Kind
    )

    $stats = [ordered]@{
        total = 0
        active = 0
        errors = 0
        warnings = 0
        exclusions = 0
        unknown = 0
        ignored_checks = 0
        ignored_check_keys = @()
        exclusion_comments = @()
        parse_error = $null
    }

    if (-not (Test-Path -LiteralPath $JsonPath -PathType Leaf)) {
        $stats.errors = 1
        $stats.unknown = 1
        return [pscustomobject]$stats
    }

    try {
        $json = Get-Content -LiteralPath $JsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
    }
    catch {
        $stats.errors = 1
        $stats.unknown = 1
        $stats.parse_error = $_.Exception.Message
        return [pscustomobject]$stats
    }
    $ignoredChecks = @(Get-ObjectPropertyValue -InputObject $json -Name 'ignored_checks' -Default @())
    $stats.ignored_checks = $ignoredChecks.Count
    $stats.ignored_check_keys = @($ignoredChecks | ForEach-Object {
        [string](Get-ObjectPropertyValue -InputObject $_ -Name 'key' -Default '')
    } | Where-Object { $_ })

    $items = @()
    if ($Kind -eq 'ERC') {
        foreach ($sheet in @(Get-ObjectPropertyValue -InputObject $json -Name 'sheets' -Default @())) {
            if ($null -ne $sheet) {
                $items += @(Get-ObjectPropertyValue -InputObject $sheet -Name 'violations' -Default @())
            }
        }
    }
    else {
        $items += @(Get-ObjectPropertyValue -InputObject $json -Name 'violations' -Default @())
        $items += @(Get-ObjectPropertyValue -InputObject $json -Name 'unconnected_items' -Default @())
        $items += @(Get-ObjectPropertyValue -InputObject $json -Name 'schematic_parity' -Default @())
    }

    $comments = @()
    foreach ($item in $items) {
        if ($null -eq $item) { continue }
        $stats.total++

        $severity = [string](Get-ObjectPropertyValue -InputObject $item -Name 'severity' -Default '')
        $excluded = ConvertTo-KiCadBoolean (Get-ObjectPropertyValue -InputObject $item -Name 'excluded' -Default $false)
        if ($excluded -or $severity.ToLowerInvariant() -eq 'exclusion') {
            $stats.exclusions++
            $comment = [string](Get-ObjectPropertyValue -InputObject $item -Name 'exclusion_comment' -Default '')
            if (-not $comment) {
                $comment = [string](Get-ObjectPropertyValue -InputObject $item -Name 'comment' -Default '')
            }
            if ($comment) { $comments += $comment }
            continue
        }

        $stats.active++
        switch ($severity.ToLowerInvariant()) {
            'error' { $stats.errors++; break }
            'warning' { $stats.warnings++; break }
            default { $stats.errors++; $stats.unknown++; break }
        }
    }

    $stats.exclusion_comments = @($comments | Select-Object -Unique)
    return [pscustomobject]$stats
}

function Get-NormalizedFullPath {
    param([Parameter(Mandatory = $true)][string]$Path)
    return [System.IO.Path]::GetFullPath($Path).TrimEnd([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)
}

function Test-PathInside {
    param(
        [Parameter(Mandatory = $true)][string]$Child,
        [Parameter(Mandatory = $true)][string]$Parent
    )

    $childPath = Get-NormalizedFullPath $Child
    $parentPath = Get-NormalizedFullPath $Parent
    $prefix = $parentPath + [System.IO.Path]::DirectorySeparatorChar
    return $childPath.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)
}

function Get-RelativeFilePath {
    param(
        [Parameter(Mandatory = $true)][string]$BasePath,
        [Parameter(Mandatory = $true)][string]$FilePath
    )

    $base = Get-NormalizedFullPath $BasePath
    $file = Get-NormalizedFullPath $FilePath
    $baseUri = [Uri]($base + [System.IO.Path]::DirectorySeparatorChar)
    $fileUri = [Uri]$file
    return [Uri]::UnescapeDataString($baseUri.MakeRelativeUri($fileUri).ToString()).Replace('/', [System.IO.Path]::DirectorySeparatorChar)
}

function Initialize-KiCadManagedOutput {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$OutputPath,
        [Parameter(Mandatory = $true)][string]$ProjectDirectory
    )

    $output = Get-NormalizedFullPath $OutputPath
    $project = Get-NormalizedFullPath $ProjectDirectory
    $root = [System.IO.Path]::GetPathRoot($output).TrimEnd([System.IO.Path]::DirectorySeparatorChar)

    if ($output.Equals($root, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to use a filesystem root as OutputDir: $output"
    }
    if ($output.Equals($project, [System.StringComparison]::OrdinalIgnoreCase) -or (Test-PathInside -Child $project -Parent $output)) {
        throw "Refusing to use the project directory or one of its ancestors as OutputDir: $output"
    }

    if (-not (Test-Path -LiteralPath $output)) {
        New-Item -ItemType Directory -Path $output -Force | Out-Null
    }

    $markerPath = Join-Path $output $script:OwnerFileName
    $manifestPath = Join-Path $output $script:ManifestFileName
    $existingItems = @(Get-ChildItem -LiteralPath $output -Force -ErrorAction Stop)

    if (-not (Test-Path -LiteralPath $markerPath -PathType Leaf)) {
        if ($existingItems.Count -gt 0) {
            throw "OutputDir is not empty and is not owned by this script: $output"
        }
        [ordered]@{
            owner = $script:OutputOwner
            schema_version = 1
            created_at = (Get-Date).ToString('o')
        } | ConvertTo-Json | Set-Content -LiteralPath $markerPath -Encoding UTF8
    }
    else {
        $marker = Get-Content -LiteralPath $markerPath -Raw -Encoding UTF8 | ConvertFrom-Json
        if ([string](Get-ObjectPropertyValue -InputObject $marker -Name 'owner' -Default '') -ne $script:OutputOwner) {
            throw "OutputDir ownership marker is invalid: $markerPath"
        }

        if (Test-Path -LiteralPath $manifestPath -PathType Leaf) {
            $manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
            if ([string](Get-ObjectPropertyValue -InputObject $manifest -Name 'owner' -Default '') -ne $script:OutputOwner) {
                throw "Output manifest owner is invalid: $manifestPath"
            }
            foreach ($entry in @(Get-ObjectPropertyValue -InputObject $manifest -Name 'files' -Default @())) {
                $relativePath = [string](Get-ObjectPropertyValue -InputObject $entry -Name 'path' -Default '')
                if (-not $relativePath -or [System.IO.Path]::IsPathRooted($relativePath)) {
                    throw "Unsafe path in output manifest: $relativePath"
                }
                $candidate = Get-NormalizedFullPath (Join-Path $output $relativePath)
                if (-not (Test-PathInside -Child $candidate -Parent $output)) {
                    throw "Manifest path escapes OutputDir: $relativePath"
                }
                if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                    $item = Get-Item -LiteralPath $candidate -Force
                    if ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
                        throw "Refusing to delete a reparse point from OutputDir: $candidate"
                    }
                    Remove-Item -LiteralPath $candidate -Force
                }
            }
            Remove-Item -LiteralPath $manifestPath -Force
        }

        $unmanagedFiles = @(Get-ChildItem -LiteralPath $output -File -Recurse -Force | Where-Object {
            -not $_.FullName.Equals($markerPath, [System.StringComparison]::OrdinalIgnoreCase)
        })
        if ($unmanagedFiles.Count -gt 0) {
            throw "OutputDir contains files not listed in the previous manifest; refusing cleanup: $($unmanagedFiles[0].FullName)"
        }
    }

    return [pscustomobject]@{
        path = $output
        owner_marker = $markerPath
        manifest = $manifestPath
    }
}

function Save-KiCadOutputManifest {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$OutputPath)

    $output = Get-NormalizedFullPath $OutputPath
    $markerPath = Join-Path $output $script:OwnerFileName
    $manifestPath = Join-Path $output $script:ManifestFileName
    $entries = @()

    foreach ($file in @(Get-ChildItem -LiteralPath $output -File -Recurse -Force | Sort-Object FullName)) {
        if ($file.FullName.Equals($markerPath, [System.StringComparison]::OrdinalIgnoreCase) -or
            $file.FullName.Equals($manifestPath, [System.StringComparison]::OrdinalIgnoreCase)) {
            continue
        }
        $entries += [ordered]@{
            path = Get-RelativeFilePath -BasePath $output -FilePath $file.FullName
            bytes = $file.Length
            sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
        }
    }

    $manifest = [ordered]@{
        owner = $script:OutputOwner
        schema_version = 1
        generated_at = (Get-Date).ToString('o')
        files = $entries
    }
    $manifest | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
    return [pscustomobject]$manifest
}

function Get-KiCadBoardCopperLayers {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$BoardPath)

    $content = Get-Content -LiteralPath $BoardPath -Raw -Encoding UTF8
    $pattern = '(?m)^\s*\((\d+)\s+"(F\.Cu|B\.Cu|In\d+\.Cu)"\s+[^\r\n]*\)\s*$'
    $layers = @([regex]::Matches($content, $pattern) | ForEach-Object {
        [pscustomobject]@{ id = [int]$_.Groups[1].Value; name = $_.Groups[2].Value }
    } | Sort-Object id | Select-Object -ExpandProperty name -Unique)

    if ($layers.Count -eq 0 -or $layers -notcontains 'F.Cu' -or $layers -notcontains 'B.Cu') {
        throw "Could not determine active copper layers from board file: $BoardPath"
    }
    return $layers
}

function Assert-CsvColumns {
    param(
        [Parameter(Mandatory = $true)]$Row,
        [Parameter(Mandatory = $true)][string[]]$Required,
        [Parameter(Mandatory = $true)][string]$Path
    )

    $columns = @($Row.PSObject.Properties.Name)
    foreach ($name in $Required) {
        if ($columns -notcontains $name) {
            throw "CSV is missing required column '$name': $Path"
        }
    }
}

function Convert-KiCadBomToAssembly {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$InputPath,
        [Parameter(Mandatory = $true)][string]$OutputPath
    )

    $inputRows = @(Import-Csv -LiteralPath $InputPath)
    if ($inputRows.Count -eq 0) { throw "BOM contains no rows: $InputPath" }
    Assert-CsvColumns -Row $inputRows[0] -Required @('Designator', 'Comment', 'Footprint', 'Datasheet', 'MPN', 'Assembly Part #', 'DNP', 'Exclude From Board') -Path $InputPath

    $rows = @()
    foreach ($row in $inputRows) {
        if (ConvertTo-KiCadBoolean $row.'Exclude From Board') { continue }
        if (-not ([string]$row.Designator).Trim()) { continue }
        $rows += [pscustomobject][ordered]@{
            Designator = ([string]$row.Designator).Trim()
            Comment = [string]$row.Comment
            Footprint = [string]$row.Footprint
            MPN = [string]$row.MPN
            'Assembly Part #' = [string]$row.'Assembly Part #'
            Datasheet = [string]$row.Datasheet
            DNP = [string]$row.DNP
        }
    }
    if ($rows.Count -eq 0) { throw "BOM contains no board-mounted rows: $InputPath" }
    $rows | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Encoding UTF8
    return [pscustomobject]@{ rows = $rows.Count; output = $OutputPath }
}

function Convert-KiCadPositionsToAssembly {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$InputPath,
        [Parameter(Mandatory = $true)][string]$OutputPath
    )

    $inputRows = @(Import-Csv -LiteralPath $InputPath)
    if ($inputRows.Count -eq 0) { throw "Position file contains no rows: $InputPath" }
    Assert-CsvColumns -Row $inputRows[0] -Required @('Ref', 'PosX', 'PosY', 'Rot', 'Side') -Path $InputPath

    $rows = @()
    foreach ($row in $inputRows) {
        $side = ([string]$row.Side).Trim().ToLowerInvariant()
        if ($side -notin @('top', 'bottom')) {
            throw "Unsupported board side '$($row.Side)' in position file: $InputPath"
        }
        $rows += [pscustomobject][ordered]@{
            Designator = ([string]$row.Ref).Trim()
            'Mid X' = [string]$row.PosX
            'Mid Y' = [string]$row.PosY
            Rotation = [string]$row.Rot
            Layer = if ($side -eq 'top') { 'Top' } else { 'Bottom' }
        }
    }
    $rows | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Encoding UTF8
    return [pscustomobject]@{ rows = $rows.Count; output = $OutputPath; units = 'mm' }
}

function Convert-AssemblyBomToJlcpcb {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$InputPath,
        [Parameter(Mandatory = $true)][string]$OutputPath
    )

    $inputRows = @(Import-Csv -LiteralPath $InputPath)
    if ($inputRows.Count -eq 0) { throw "Assembly BOM contains no rows: $InputPath" }
    Assert-CsvColumns -Row $inputRows[0] -Required @('Designator', 'Comment', 'Footprint', 'Assembly Part #') -Path $InputPath
    $rows = @($inputRows | ForEach-Object {
        [pscustomobject][ordered]@{
            Comment = [string]$_.Comment
            Designator = [string]$_.Designator
            Footprint = [string]$_.Footprint
            'LCSC Part #' = [string]$_.'Assembly Part #'
        }
    })
    $rows | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Encoding UTF8
    return [pscustomobject]@{ rows = $rows.Count; output = $OutputPath }
}

function Get-ReferenceSet {
    param(
        [Parameter(Mandatory = $true)]$Rows,
        [Parameter(Mandatory = $true)][string]$Column
    )

    $set = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $duplicates = @()
    foreach ($row in @($Rows)) {
        $value = [string](Get-ObjectPropertyValue -InputObject $row -Name $Column -Default '')
        foreach ($reference in @($value -split '[,;\s]+' | Where-Object { $_ })) {
            $trimmed = $reference.Trim()
            if (-not $set.Add($trimmed)) { $duplicates += $trimmed }
        }
    }
    return [pscustomobject]@{ set = $set; duplicates = @($duplicates | Select-Object -Unique) }
}

function Test-KiCadAssemblyConsistency {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$BomPath,
        [Parameter(Mandatory = $true)][string]$CplPath
    )

    $errors = @()
    $warnings = @()
    $bomRows = @(Import-Csv -LiteralPath $BomPath)
    $cplRows = @(Import-Csv -LiteralPath $CplPath)
    if ($bomRows.Count -eq 0) { $errors += "Assembly BOM contains no rows: $BomPath" }
    if ($cplRows.Count -eq 0) { $errors += "Assembly CPL contains no rows: $CplPath" }
    if ($errors.Count -gt 0) {
        return [pscustomobject]@{ valid = $false; errors = $errors; warnings = $warnings; bom_only = @(); cpl_only = @(); missing_part_numbers = @() }
    }

    Assert-CsvColumns -Row $bomRows[0] -Required @('Designator', 'MPN', 'Assembly Part #') -Path $BomPath
    Assert-CsvColumns -Row $cplRows[0] -Required @('Designator', 'Mid X', 'Mid Y', 'Rotation', 'Layer') -Path $CplPath
    $bomRefs = Get-ReferenceSet -Rows $bomRows -Column 'Designator'
    $cplRefs = Get-ReferenceSet -Rows $cplRows -Column 'Designator'
    $bomOnly = @($bomRefs.set | Where-Object { -not $cplRefs.set.Contains($_) } | Sort-Object)
    $cplOnly = @($cplRefs.set | Where-Object { -not $bomRefs.set.Contains($_) } | Sort-Object)
    if ($bomOnly.Count -gt 0) { $errors += "References present only in assembly BOM: $($bomOnly -join ', ')" }
    if ($cplOnly.Count -gt 0) { $errors += "References present only in assembly CPL: $($cplOnly -join ', ')" }
    if ($bomRefs.duplicates.Count -gt 0) { $errors += "Duplicate references in assembly BOM: $($bomRefs.duplicates -join ', ')" }
    if ($cplRefs.duplicates.Count -gt 0) { $errors += "Duplicate references in assembly CPL: $($cplRefs.duplicates -join ', ')" }

    $missingPartNumbers = @($bomRows | Where-Object {
        -not ([string]$_.'Assembly Part #').Trim() -and -not ([string]$_.MPN).Trim()
    } | ForEach-Object { [string]$_.Designator })
    if ($missingPartNumbers.Count -gt 0) {
        $warnings += "Assembly BOM rows missing both MPN and Assembly Part #: $($missingPartNumbers -join ', ')"
    }

    return [pscustomobject]@{
        valid = ($errors.Count -eq 0)
        errors = $errors
        warnings = $warnings
        bom_only = $bomOnly
        cpl_only = $cplOnly
        missing_part_numbers = $missingPartNumbers
        bom_reference_count = $bomRefs.set.Count
        cpl_reference_count = $cplRefs.set.Count
    }
}

function Test-NonEmptyFile {
    param([Parameter(Mandatory = $true)][string]$Path)
    return (Test-Path -LiteralPath $Path -PathType Leaf) -and ((Get-Item -LiteralPath $Path).Length -gt 0)
}

function Get-ZipEntryCount {
    param([Parameter(Mandatory = $true)][string]$Path)

    if (-not (Test-NonEmptyFile $Path)) { return 0 }
    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
    $archive = [System.IO.Compression.ZipFile]::OpenRead($Path)
    try { return @($archive.Entries).Count }
    finally { $archive.Dispose() }
}

function Test-KiCadGerberOutput {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$GerberDirectory,
        [Parameter(Mandatory = $true)][string]$ZipPath
    )

    $errors = @()
    $warnings = @()
    $jobFiles = @(Get-ChildItem -LiteralPath $GerberDirectory -File -Filter '*.gbrjob' -ErrorAction SilentlyContinue)
    if ($jobFiles.Count -ne 1) {
        $errors += "Expected exactly one Gerber job file, found $($jobFiles.Count)."
        return [pscustomobject]@{ valid = $false; errors = $errors; warnings = $warnings; layer_count = 0; file_functions = @(); zip_entries = Get-ZipEntryCount $ZipPath }
    }

    $job = Get-Content -LiteralPath $jobFiles[0].FullName -Raw -Encoding UTF8 | ConvertFrom-Json
    $attributes = @(Get-ObjectPropertyValue -InputObject $job -Name 'FilesAttributes' -Default @())
    $generalSpecs = Get-ObjectPropertyValue -InputObject $job -Name 'GeneralSpecs' -Default ([pscustomobject]@{})
    $layerCount = [int](Get-ObjectPropertyValue -InputObject $generalSpecs -Name 'LayerNumber' -Default 0)
    $functions = @()

    foreach ($attribute in $attributes) {
        $relativePath = [string](Get-ObjectPropertyValue -InputObject $attribute -Name 'Path' -Default '')
        $function = [string](Get-ObjectPropertyValue -InputObject $attribute -Name 'FileFunction' -Default '')
        if ($function) { $functions += $function }
        if (-not $relativePath -or [System.IO.Path]::IsPathRooted($relativePath)) {
            $errors += "Gerber job contains an unsafe or empty file path: $relativePath"
            continue
        }
        $candidate = Get-NormalizedFullPath (Join-Path $GerberDirectory $relativePath)
        if (-not (Test-PathInside -Child $candidate -Parent $GerberDirectory) -or -not (Test-NonEmptyFile $candidate)) {
            $errors += "Gerber job references a missing or empty file: $relativePath"
        }
    }

    $copperFunctions = @($functions | Where-Object { $_ -imatch '^Copper,' })
    if ($layerCount -le 0) { $errors += 'Gerber job does not report a valid copper layer count.' }
    elseif ($copperFunctions.Count -ne $layerCount) {
        $errors += "Gerber copper file count ($($copperFunctions.Count)) does not match board layer count ($layerCount)."
    }
    if (-not @($functions | Where-Object { $_ -imatch '^Profile(?:,|$)' }).Count) { $errors += 'Gerber profile/Edge.Cuts output is missing.' }
    if (-not @($functions | Where-Object { $_ -imatch '^Soldermask,Top(?:,|$)' }).Count) { $errors += 'Top solder-mask Gerber is missing.' }
    if (-not @($functions | Where-Object { $_ -imatch '^Soldermask,Bot(?:,|$)' }).Count) { $errors += 'Bottom solder-mask Gerber is missing.' }
    if (-not @($functions | Where-Object { $_ -imatch '^Legend,' }).Count) { $warnings += 'No silkscreen Gerber was generated; confirm that this is intentional.' }

    $zipEntries = Get-ZipEntryCount $ZipPath
    if ($zipEntries -lt ($attributes.Count + 1)) {
        $errors += "Gerber ZIP has $zipEntries entries but the job describes $($attributes.Count) plot files plus the job file."
    }
    return [pscustomobject]@{
        valid = ($errors.Count -eq 0)
        errors = $errors
        warnings = $warnings
        layer_count = $layerCount
        file_functions = $functions
        plotted_files = $attributes.Count
        zip_entries = $zipEntries
    }
}

function Test-KiCadDrillOutput {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$DrillDirectory,
        [Parameter(Mandatory = $true)][string]$ZipPath
    )

    $errors = @()
    $drillFiles = @(Get-ChildItem -LiteralPath $DrillDirectory -File -Filter '*.drl' -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 0 })
    $mapFiles = @(Get-ChildItem -LiteralPath $DrillDirectory -File -Filter '*.pdf' -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 0 })
    $reportPath = Join-Path $DrillDirectory 'drill_report.txt'
    if ($drillFiles.Count -eq 0) { $errors += 'No non-empty Excellon drill file was generated.' }
    if ($mapFiles.Count -eq 0) { $errors += 'No non-empty drill map PDF was generated.' }
    if (-not (Test-NonEmptyFile $reportPath)) { $errors += 'Drill report is missing or empty.' }
    $zipEntries = Get-ZipEntryCount $ZipPath
    $directoryFileCount = @(Get-ChildItem -LiteralPath $DrillDirectory -File -ErrorAction SilentlyContinue).Count
    if ($zipEntries -lt $directoryFileCount) {
        $errors += "Drill ZIP has $zipEntries entries but the drill directory contains $directoryFileCount files."
    }

    return [pscustomobject]@{
        valid = ($errors.Count -eq 0)
        errors = $errors
        warnings = @()
        drill_files = $drillFiles.Count
        map_files = $mapFiles.Count
        zip_entries = $zipEntries
    }
}

Export-ModuleMember -Function @(
    'Get-KiCadSeverityStats',
    'Initialize-KiCadManagedOutput',
    'Save-KiCadOutputManifest',
    'Get-KiCadBoardCopperLayers',
    'Convert-KiCadBomToAssembly',
    'Convert-KiCadPositionsToAssembly',
    'Convert-AssemblyBomToJlcpcb',
    'Test-KiCadAssemblyConsistency',
    'Test-KiCadGerberOutput',
    'Test-KiCadDrillOutput'
)
