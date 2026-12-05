# Lance les tests GUT en headless. Code de sortie : 0 = succes, autre = echec.
# Usage :
#   .\run_tests.ps1                            toute la suite (avec .gutconfig.json)
#   .\run_tests.ps1 test_game test_level       seulement ces fichiers de tests/unit/
#   .\run_tests.ps1 test_game -Name pause      seulement les tests dont le nom contient "pause"
#   .\run_tests.ps1 test_game -Import          reimporte d'abord (apres un nouveau class_name)
# Pour utiliser un autre Godot : definir la variable d'environnement GODOT_BIN.

param(
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$Tests = @(),
    [string]$Name = "",
    [switch]$Import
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

$gutArgs = @("--headless", "--path", $PSScriptRoot, "-s", "res://addons/gut/gut_cmdln.gd")
if ($Tests.Count -gt 0) {
    # .gutconfig.json ajoute toujours son dossier "dirs" aux fichiers de -gtest : sans la
    # config, seuls ces fichiers tournent. Le hook qui redirige la sauvegarde est redonne ici.
    $config = Get-Content (Join-Path $PSScriptRoot ".gutconfig.json") -Raw | ConvertFrom-Json
    $gutArgs += "-gconfig="
    $gutArgs += "-gpre_run_script=res://tests/pre_run_hook.gd"
    $gutArgs += "-gexit"
    $gutArgs += "-glog=$($config.log_level)"
    $gutArgs += "-gtest=" + ($paths -join ",")
}
if ($Name) {
    $gutArgs += "-gunit_test_name=$Name"
}

& $godot @gutArgs
exit $LASTEXITCODE
