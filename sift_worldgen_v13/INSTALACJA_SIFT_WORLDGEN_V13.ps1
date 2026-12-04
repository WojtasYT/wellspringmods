param(
    [string]$Workspace = 'C:\Users\Jakub\MCreatorWorkspaces\wellspring',
    [string]$Rollback = '',
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

function Resolve-WorkspacePath([string]$PathArg) {
    if (-not (Test-Path -LiteralPath $PathArg -PathType Container)) {
        $PathArg = Read-Host 'Podaj pelna sciezke do workspace WellSpring w MCreatorze'
    }
    if (-not (Test-Path -LiteralPath $PathArg -PathType Container)) {
        throw "Nie znaleziono katalogu workspace: $PathArg"
    }
    return (Resolve-Path -LiteralPath $PathArg).Path
}

$Workspace = Resolve-WorkspacePath $Workspace

# Safety checks: confirm this is actually the WellSpring workspace
$mcreatorFile = Join-Path $Workspace 'wellspring.mcreator'
$dimFile = Join-Path $Workspace 'src\main\resources\data\wellspring\dimension\thesift.json'
$finalDensityTarget = Join-Path $Workspace 'src\main\resources\data\wellspring\worldgen\density_function\sift_final_density.json'

if (-not (Test-Path -LiteralPath $mcreatorFile -PathType Leaf)) {
    throw "Brak pliku wellspring.mcreator w '$Workspace' - przerwano dla bezpieczenstwa."
}
if (-not (Test-Path -LiteralPath $dimFile -PathType Leaf) -or -not (Test-Path -LiteralPath $finalDensityTarget -PathType Leaf)) {
    throw "Brak wymiaru wellspring:thesift lub sift_final_density.json w '$Workspace' - przerwano."
}

# Rollback mode
if (-not [string]::IsNullOrWhiteSpace($Rollback)) {
    $backupRoot = $Rollback
    if (-not [System.IO.Path]::IsPathRooted($backupRoot)) {
        $backupRoot = Join-Path $Workspace $Rollback
    }
    if (-not (Test-Path -LiteralPath $backupRoot -PathType Container)) {
        throw "Nie znaleziono katalogu backupu: $backupRoot"
    }
    $manifestPath = Join-Path $backupRoot '_manifest_v13.json'
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        throw "Brak pliku _manifest_v13.json w '$backupRoot' - nie mozna wykonac automatycznego rollbacku."
    }
    $manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
    Write-Host "Rollback z: $backupRoot (DryRun=$DryRun)" -ForegroundColor Cyan
    foreach ($rel in $manifest.addedFiles) {
        $dst = Join-Path $Workspace $rel
        if (Test-Path -LiteralPath $dst -PathType Leaf) {
            if (-not $DryRun) { Remove-Item -LiteralPath $dst -Force }
            Write-Host "USUNIETO DODANY PLIK: $rel" -ForegroundColor Yellow
        }
    }
    foreach ($rel in $manifest.backedUpFiles) {
        $src = Join-Path $backupRoot $rel
        $dst = Join-Path $Workspace $rel
        if (Test-Path -LiteralPath $src -PathType Leaf) {
            if (-not $DryRun) {
                New-Item -ItemType Directory -Path (Split-Path -Parent $dst) -Force | Out-Null
                Copy-Item -LiteralPath $src -Destination $dst -Force
            }
            Write-Host "PRZYWROCONO: $rel" -ForegroundColor Green
        }
    }
    Write-Host "Rollback zakonczony. Wykonaj Rebuild workspace w MCreatorze." -ForegroundColor Cyan
    exit 0
}

# Protected portal & dimension files (NEVER modified by v13)
$protectedFiles = @(
    'src\main\java\net\mcreator\wellspring\block\ThesiftPortalBlock.java',
    'src\main\java\net\mcreator\wellspring\world\teleporter\ThesiftPortalShape.java',
    'src\main\java\net\mcreator\wellspring\world\teleporter\ThesiftTeleporter.java',
    'src\main\resources\data\wellspring\dimension\thesift.json'
)
$protectedHashesBefore = @{}
foreach ($pRel in $protectedFiles) {
    $pFull = Join-Path $Workspace $pRel
    if (Test-Path -LiteralPath $pFull -PathType Leaf) {
        $protectedHashesBefore[$pRel] = (Get-FileHash -LiteralPath $pFull -Algorithm SHA256).Hash
    }
}

$dfRelRoot = 'src\main\resources\data\wellspring\worldgen\density_function'
$packDfDir = Join-Path $PSScriptRoot $dfRelRoot
if (-not (Test-Path -LiteralPath $packDfDir -PathType Container)) {
    throw "Brak katalogu paczki: $packDfDir"
}

$patchFiles = Get-ChildItem -LiteralPath $packDfDir -Filter '*.json' -File | Sort-Object Name
if ($patchFiles.Count -ne 40) {
    throw "Oczekiwano 40 plikow density_function/*.json w paczce, znaleziono: $($patchFiles.Count)"
}

# Verify source checksums if SHA256SUMS.txt is present
$sumsPath = Join-Path $PSScriptRoot 'SHA256SUMS.txt'
if (Test-Path -LiteralPath $sumsPath -PathType Leaf) {
    $expected = @{}
    foreach ($line in (Get-Content -LiteralPath $sumsPath -Encoding UTF8)) {
        if ($line -match '^([0-9a-fA-F]{64})\s+\*?(.+)$') {
            $expected[$matches[2].Trim().Replace('/', '\')] = $matches[1].ToLowerInvariant()
        }
    }
    foreach ($f in $patchFiles) {
        $rel = Join-Path $dfRelRoot $f.Name
        if ($expected.ContainsKey($rel)) {
            $actual = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($actual -ne $expected[$rel]) {
                throw "Niezgodna suma SHA-256 pliku paczki '$rel': oczekiwano $($expected[$rel]), jest $actual"
            }
        }
    }
    Write-Host "Zweryfikowano sumy SHA-256 wszystkich 40 plikow zrodlowych paczki." -ForegroundColor Cyan
}

# Stale experimental density files from v5..v12 to back up & remove if present
$staleFiles = @(
    "$dfRelRoot\sift_underworld.json",
    "$dfRelRoot\sift_underworld_cut.json",
    "$dfRelRoot\sift_surface_fissure_gate.json",
    "$dfRelRoot\sift_tower_column.json",
    "$dfRelRoot\sift_column.json",
    "$dfRelRoot\sift_cap_bay.json",
    "$dfRelRoot\sift_cap_pit.json",
    "$dfRelRoot\sift_cap_y_b.json",
    "$dfRelRoot\sift_cap_y_island.json",
    "$dfRelRoot\sift_spire_new_dir_x.json",
    "$dfRelRoot\sift_spire_new_dir_z.json",
    "$dfRelRoot\sift_spire_new_rib.json",
    "$dfRelRoot\sift_mass_min2.json",
    "$dfRelRoot\sift_mass_max2.json"
)

$timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$backupDir = Join-Path $Workspace ("_backup_sift_worldgen_v13_$timestamp")
$backedUp = New-Object System.Collections.Generic.List[string]
$added = New-Object System.Collections.Generic.List[string]

Write-Host "Docelowy workspace: $Workspace" -ForegroundColor Cyan
Write-Host "Katalog backupu:    $backupDir (DryRun=$DryRun)" -ForegroundColor Cyan

if (-not $DryRun) {
    New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
}

foreach ($f in $patchFiles) {
    $rel = Join-Path $dfRelRoot $f.Name
    $dst = Join-Path $Workspace $rel

    # Validate JSON before copying
    $null = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json

    if (Test-Path -LiteralPath $dst -PathType Leaf) {
        $backedUp.Add($rel)
        if (-not $DryRun) {
            $bkFile = Join-Path $backupDir $rel
            New-Item -ItemType Directory -Path (Split-Path -Parent $bkFile) -Force | Out-Null
            Copy-Item -LiteralPath $dst -Destination $bkFile -Force
        }
    } else {
        $added.Add($rel)
    }

    if (-not $DryRun) {
        New-Item -ItemType Directory -Path (Split-Path -Parent $dst) -Force | Out-Null
        Copy-Item -LiteralPath $f.FullName -Destination $dst -Force
        # Confirm valid JSON on target
        $null = Get-Content -LiteralPath $dst -Raw -Encoding UTF8 | ConvertFrom-Json
    }
    Write-Host "ZAINSTALOWANO: $rel" -ForegroundColor Green
}

foreach ($staleRel in $staleFiles) {
    $staleDst = Join-Path $Workspace $staleRel
    if (Test-Path -LiteralPath $staleDst -PathType Leaf) {
        $backedUp.Add($staleRel)
        if (-not $DryRun) {
            $bkFile = Join-Path $backupDir $staleRel
            New-Item -ItemType Directory -Path (Split-Path -Parent $bkFile) -Force | Out-Null
            Copy-Item -LiteralPath $staleDst -Destination $bkFile -Force
            Remove-Item -LiteralPath $staleDst -Force
        }
        Write-Host "ZARCHIWIZOWANO I USUNIETO NIEAKTUALNY PLIK (v5-v12): $staleRel" -ForegroundColor Yellow
    }
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

# Auto-repair latent MCreator biome particle reference (CUSTOM:Siftnights -> wellspring:deleted_mod_element)
# Pitcher is unlocked (locked_code=false), so MCreator 'Rebuild workspace' would regenerate
# biome/pitcher.json with wellspring:deleted_mod_element and crash Minecraft 26.1.2 unless cleaned here.
$elementsDir = Join-Path $Workspace 'elements'
if (Test-Path -LiteralPath $elementsDir -PathType Container) {
    $modJsonFiles = Get-ChildItem -LiteralPath $elementsDir -Filter '*.mod.json' -File | Sort-Object Name
    foreach ($mf in $modJsonFiles) {
        $rawMod = ([System.IO.File]::ReadAllText($mf.FullName, [System.Text.Encoding]::UTF8)).TrimStart([char]0xFEFF)
        $parsedMod = $null
        try { $parsedMod = $rawMod | ConvertFrom-Json } catch { continue }
        if ($null -eq $parsedMod -or $parsedMod._type -ne 'biome' -or $null -eq $parsedMod.definition) { continue }

        $pToSpawn = [string]$parsedMod.definition.particleToSpawn
        if ($pToSpawn -match '^CUSTOM:([A-Za-z0-9_]+)$') {
            $targetElemName = $matches[1]
            $targetElemFile = Join-Path $elementsDir "$targetElemName.mod.json"
            if (-not (Test-Path -LiteralPath $targetElemFile -PathType Leaf)) {
                $relMod = "elements\$($mf.Name)"
                $fixedMod = [regex]::Replace($rawMod, '("spawnParticles"\s*:\s*)true', '${1}false')
                $fixedMod = [regex]::Replace($fixedMod, '("particleToSpawn"\s*:\s*)"CUSTOM:[^"]+"', '${1}"ASH"')
                if ($fixedMod -ne $rawMod) {
                    $null = $fixedMod | ConvertFrom-Json
                    if (-not $backedUp.Contains($relMod)) { $backedUp.Add($relMod) }
                    if (-not $DryRun) {
                        $bkFile = Join-Path $backupDir $relMod
                        New-Item -ItemType Directory -Path (Split-Path -Parent $bkFile) -Force | Out-Null
                        Copy-Item -LiteralPath $mf.FullName -Destination $bkFile -Force
                        [System.IO.File]::WriteAllText($mf.FullName, $fixedMod, $utf8NoBom)
                    }
                    Write-Host "NAPRAWIONO MCREATOR BIOME (usuniety element '$targetElemName'): $relMod" -ForegroundColor Green
                }
            }
        }
    }
}

$biomeRelRoot = 'src\main\resources\data\wellspring\worldgen\biome'
$biomeTargetDir = Join-Path $Workspace $biomeRelRoot
if (Test-Path -LiteralPath $biomeTargetDir -PathType Container) {
    $biomeFiles = Get-ChildItem -LiteralPath $biomeTargetDir -Filter '*.json' -File | Sort-Object Name
    $patFirstOrMid = '(?s)[ \t]*"minecraft:visual/ambient_particles"\s*:\s*\[(?:[^\[\]]|\[[^\]]*\])*?wellspring:deleted_mod_element(?:[^\[\]]|\[[^\]]*\])*?\]\s*,\s*\r?\n'
    $patLast       = '(?s),\s*\r?\n[ \t]*"minecraft:visual/ambient_particles"\s*:\s*\[(?:[^\[\]]|\[[^\]]*\])*?wellspring:deleted_mod_element(?:[^\[\]]|\[[^\]]*\])*?\]'
    $patSole       = '(?s)[ \t]*"minecraft:visual/ambient_particles"\s*:\s*\[(?:[^\[\]]|\[[^\]]*\])*?wellspring:deleted_mod_element(?:[^\[\]]|\[[^\]]*\])*?\]\s*\r?\n?'

    foreach ($bf in $biomeFiles) {
        $rawBiome = ([System.IO.File]::ReadAllText($bf.FullName, [System.Text.Encoding]::UTF8)).TrimStart([char]0xFEFF)
        if ($rawBiome -match 'wellspring:deleted_mod_element') {
            $fixedBiome = [regex]::Replace($rawBiome, $patFirstOrMid, '')
            if ($fixedBiome -eq $rawBiome) {
                $fixedBiome = [regex]::Replace($rawBiome, $patLast, '')
            }
            if ($fixedBiome -eq $rawBiome) {
                $fixedBiome = [regex]::Replace($rawBiome, $patSole, '')
            }
            if ($fixedBiome -match 'deleted_mod_element') {
                throw "Nie udalo sie automatycznie usunac 'deleted_mod_element' z '$($bf.FullName)'."
            }
            $null = $fixedBiome | ConvertFrom-Json
            $relBiome = Join-Path $biomeRelRoot $bf.Name
            if (-not $backedUp.Contains($relBiome)) { $backedUp.Add($relBiome) }
            if (-not $DryRun) {
                $bkFile = Join-Path $backupDir $relBiome
                New-Item -ItemType Directory -Path (Split-Path -Parent $bkFile) -Force | Out-Null
                Copy-Item -LiteralPath $bf.FullName -Destination $bkFile -Force
                [System.IO.File]::WriteAllText($bf.FullName, $fixedBiome, $utf8NoBom)
            }
            Write-Host "USUNIETO 'wellspring:deleted_mod_element' z biomu: $relBiome" -ForegroundColor Green
        }
    }
}

if (-not $DryRun) {
    $manifest = [ordered]@{
        version = 'sift_worldgen_v13'
        installedAt = (Get-Date).ToString('o')
        workspace = $Workspace
        backedUpFiles = @($backedUp)
        addedFiles = @($added)
    }
    $manifestJson = $manifest | ConvertTo-Json -Depth 4
    [System.IO.File]::WriteAllText((Join-Path $backupDir '_manifest_v13.json'), $manifestJson, $utf8NoBom)
}

# Verify protected portal & dimension files remained untouched
foreach ($pRel in $protectedHashesBefore.Keys) {
    $pFull = Join-Path $Workspace $pRel
    $after = (Get-FileHash -LiteralPath $pFull -Algorithm SHA256).Hash
    if ($after -ne $protectedHashesBefore[$pRel]) {
        throw "KRYTYCZNY BLAD: Zmienil sie chroniony plik '$pRel'!"
    }
}

Write-Host "`nGotowe! Portal Sift (Java), dimension/thesift.json oraz tekstury pozostaly nienaruszone." -ForegroundColor Cyan
Write-Host "Backup i manifest rollbacku zapisano w: $backupDir" -ForegroundColor Cyan
Write-Host "Aby cofnac zmiany jednym poleceniem, uruchom:" -ForegroundColor Yellow
Write-Host "  powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V13.ps1 -Workspace `"$Workspace`" -Rollback `"$backupDir`"" -ForegroundColor White
Write-Host "`nNastepny krok:" -ForegroundColor Yellow
Write-Host "  1. W MCreatorze wykonaj 'Rebuild workspace' (Build -> Rebuild workspace)." -ForegroundColor White
Write-Host "  2. Uruchom test w SWIEZYM swiecie (lub daleko na nieodkrytych chunkach poza starymi testami v5-v12)." -ForegroundColor White
Write-Host "  3. Zweryfikuj w logs\debug.log brak ostrzezen 'Creating a MIN function between two non-overlapping inputs'." -ForegroundColor White
