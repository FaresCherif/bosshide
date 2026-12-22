# Lance les tests GUT en headless. Code de sortie : 0 = succes, autre = echec.
# Usage :
#   .\run_tests.ps1                            toute la suite (avec .gutconfig.json)
#   .\run_tests.ps1 test_game test_level       seulement ces fichiers de tests/unit/
#   .\run_tests.ps1 test_game -Name pause      seulement les tests dont le nom contient "pause"
#   .\run_tests.ps1 test_game -Import          reimporte d'abord (apres un nouveau class_name)
#   .\run_tests.ps1 -Jobs 1                    en un seul processus, avec toute la sortie de GUT
# A partir de 16 fichiers, les tests sont repartis entre plusieurs Godot lances en meme temps
# (la moitie des coeurs, 4 au plus ; -Jobs N pour choisir), chacun avec son propre user://.
# Pour utiliser un autre Godot : definir la variable d'environnement GODOT_BIN.

param(
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$Tests = @(),
    [string]$Name = "",
    [switch]$Import,
    [int]$Jobs = 0
)

$godot = $env:GODOT_BIN
if (-not $godot) {
    $godot = "F:\informatique\Godot_v4.3-stable_mono_win64\Godot_v4.3-stable_mono_win64_console.exe"
}

if (-not (Test-Path $godot)) {
    Write-Error "Godot introuvable : $godot. Definis GODOT_BIN avec le chemin de l'executable console."
    exit 2
}

# Chemins res:// des fichiers demandes : "test_game", "test_game.gd" ou un chemin res:// complet
$paths = @()
foreach ($test in $Tests) {
    $path = $test
    if (-not $path.EndsWith(".gd")) { $path += ".gd" }
    if (-not $path.StartsWith("res://")) { $path = "res://tests/unit/" + $path }
    $file = Join-Path $PSScriptRoot ($path.Substring(6))
    if (-not (Test-Path $file)) {
        Write-Error "Fichier de test introuvable : $path"
        exit 2
    }
    $paths += $path
}

# Enregistre les class_name (dont GutTest) : necessaire apres un clone, un nouvel addon
# ou un nouveau class_name. Toujours fait pour la suite complete, sur demande en mode cible.
if ($Tests.Count -eq 0 -or $Import) {
    & $godot --headless --path $PSScriptRoot --import | Out-Null
}

# Arguments de GUT pour des fichiers res:// precis (aucun : toute la suite, avec la config)
function Get-GutArgs([string[]]$Tests) {
    $gutArgs = @("--headless", "--path", $PSScriptRoot, "-s", "res://addons/gut/gut_cmdln.gd")
    if ($Tests.Count -gt 0) {
        # .gutconfig.json ajoute toujours son dossier "dirs" aux fichiers de -gtest : sans la
        # config, seuls ces fichiers tournent. Le hook qui redirige la sauvegarde est redonne ici.
        $config = Get-Content (Join-Path $PSScriptRoot ".gutconfig.json") -Raw | ConvertFrom-Json
        $gutArgs += "-gconfig="
        $gutArgs += "-gpre_run_script=res://tests/pre_run_hook.gd"
        $gutArgs += "-gexit"
        $gutArgs += "-glog=$($config.log_level)"
        $gutArgs += "-gtest=" + ($Tests -join ",")
    }
    if ($Name) {
        $gutArgs += "-gunit_test_name=$Name"
    }
    return $gutArgs
}

# Repartit les fichiers en parts de taille proche (en lignes) : la plus legere recoit le suivant
function Split-Tests([string[]]$Files, [int]$Count) {
    $parts = @(1..$Count | ForEach-Object { [pscustomobject]@{ Files = @(); Lines = 0 } })
    $sized = $Files | ForEach-Object {
        $lines = [System.IO.File]::ReadAllLines((Join-Path $PSScriptRoot $_.Substring(6))).Length
        [pscustomobject]@{ File = $_; Lines = $lines }
    } | Sort-Object Lines -Descending
    foreach ($item in $sized) {
        $lightest = $parts | Sort-Object Lines | Select-Object -First 1
        $lightest.Files += $item.File
        $lightest.Lines += $item.Lines
    }
    return $parts
}

# Lance une part par processus Godot. Renvoie 0 si toutes passent. La sortie complete d'une part
# n'est affichee que si elle echoue.
function Invoke-Parallel([string[]]$Files, [int]$Count) {
    $work = Join-Path ([System.IO.Path]::GetTempPath()) "bosshide_tests_$PID"
    $appData = $env:APPDATA
    $clock = [System.Diagnostics.Stopwatch]::StartNew()
    $runs = @()
    $failed = 0
    $total = 0
    try {
        $index = 0
        foreach ($part in (Split-Tests $Files $Count)) {
            $index++
            $partData = Join-Path $work "part$index"
            New-Item -ItemType Directory -Force $partData | Out-Null
            $log = Join-Path $partData "gut.log"
            $quoted = Get-GutArgs $part.Files | ForEach-Object { "`"$_`"" }
            # user:// est dans APPDATA : un dossier par processus, sinon ils partageraient test_save.cfg
            $env:APPDATA = $partData
            $process = Start-Process $godot -ArgumentList $quoted -NoNewWindow -PassThru `
                -RedirectStandardOutput $log -RedirectStandardError "$log.err"
            $env:APPDATA = $appData
            $null = $process.Handle  # sans cela, ExitCode reste vide sous PowerShell 5.1
            $runs += [pscustomobject]@{ Index = $index; Part = $part; Process = $process; Log = $log }
        }
        Write-Host "$($Files.Count) fichiers de tests dans $Count processus..."
        foreach ($run in $runs) {
            $run.Process.WaitForExit()
            $part = $run.Part
            $text = [System.IO.File]::ReadAllText($run.Log)
            # GUT ignore sans erreur un script illisible : chaque fichier doit avoir ete lance
            $ran = 0
            if ($text -match "(?m)^Scripts\s+(\d+)") { $ran = [int]$Matches[1] }
            $tests = 0
            if ($text -match "(?m)^Tests\s+(\d+)") { $tests = [int]$Matches[1] }
            $total += $tests
            $missing = (-not $Name) -and ($ran -ne $part.Files.Count)
            if ($run.Process.ExitCode -ne 0 -or $missing) {
                $failed++
                Write-Host $text
                Write-Host ([System.IO.File]::ReadAllText("$($run.Log).err"))
                Write-Host "Part $($run.Index) : ECHEC (code $($run.Process.ExitCode), $ran scripts lances sur $($part.Files.Count))"
            } else {
                Write-Host "Part $($run.Index) : $tests tests reussis, $ran fichiers"
            }
        }
    } finally {
        $env:APPDATA = $appData
        # Ctrl+C : le _console.exe lance un second processus, d'ou l'arret de tout l'arbre
        foreach ($run in $runs) {
            if (-not $run.Process.HasExited) { taskkill /T /F /PID $run.Process.Id 2>&1 | Out-Null }
        }
        Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
    }
    $seconds = [int]$clock.Elapsed.TotalSeconds
    if ($failed -gt 0) {
        Write-Host "ECHEC : $failed part(s) sur $Count, $total tests lances en $seconds s"
        return 1
    }
    if ($total -eq 0) {
        Write-Host "ECHEC : aucun test ne correspond"
        return 1
    }
    Write-Host "OK : $total tests reussis en $seconds s"
    return 0
}

$files = $paths
if ($files.Count -eq 0) {
    $files = @(Get-ChildItem (Join-Path $PSScriptRoot "tests") -Recurse -Filter "test_*.gd" |
        ForEach-Object { "res://" + $_.FullName.Substring($PSScriptRoot.Length + 1).Replace("\", "/") })
}
if ($Jobs -le 0) {
    $Jobs = [Math]::Min(4, [Math]::Min([int][Math]::Floor([Environment]::ProcessorCount / 2), [int][Math]::Floor($files.Count / 8)))
}
$Jobs = [Math]::Max(1, [Math]::Min($Jobs, $files.Count))

if ($Jobs -gt 1) {
    exit (Invoke-Parallel $files $Jobs)
}
$gutArgs = Get-GutArgs $paths
& $godot @gutArgs
exit $LASTEXITCODE
