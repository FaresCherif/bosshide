extends GutTest

# Verifie run_tests.ps1 : sans argument il lance toute la suite avec .gutconfig.json ;
# avec des fichiers de test il ne lance qu'eux. .gutconfig.json ajoute toujours son
# dossier "dirs", donc le mode cible doit se passer de la config (-gconfig=) et redonner
# lui-meme le hook qui redirige la sauvegarde, sinon les tests effaceraient celle du joueur.

const SCRIPT_PATH := "res://run_tests.ps1"
const CONFIG_PATH := "res://.gutconfig.json"

var _script := ""
var _config := {}


func before_all() -> void:
	_script = FileAccess.get_file_as_string(SCRIPT_PATH)
	_config = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))


func test_le_script_existe() -> void:
	assert_ne(_script, "", "run_tests.ps1 doit exister a la racine du projet")


func test_le_mode_cible_se_passe_de_la_config() -> void:
	assert_string_contains(_script, "\"-gconfig=\"", "Sans -gconfig=, le dossier de .gutconfig.json relance toute la suite")
	assert_string_contains(_script, "-gtest=", "Les fichiers demandes doivent etre passes a -gtest")


func test_le_mode_cible_garde_le_hook_de_la_config() -> void:
	var hook: String = _config.get("pre_run_script", "")
	assert_ne(hook, "", ".gutconfig.json doit avoir un pre_run_script")
	assert_string_contains(_script, "-gpre_run_script=%s" % hook,
		"Le mode cible doit passer le meme hook que la config, sinon la vraie sauvegarde est effacee")


func test_le_mode_cible_quitte_a_la_fin() -> void:
	assert_string_contains(_script, "\"-gexit\"", "Sans la config, GUT doit quitter seul a la fin des tests")


func test_on_peut_filtrer_par_nom_de_test() -> void:
	assert_string_contains(_script, "-gunit_test_name=", "Le parametre -Name doit filtrer les tests par nom")


func test_sans_argument_toute_la_suite_tourne_avec_la_config() -> void:
	assert_string_contains(_script, "if ($Tests.Count -gt 0)",
		"Le mode sans config ne doit s'appliquer que si des fichiers sont donnes (la CI lance tout)")


func test_la_suite_complete_tourne_en_plusieurs_processus() -> void:
	assert_string_contains(_script, "[int]$Jobs", "Le parametre -Jobs doit regler le nombre de processus")
	assert_string_contains(_script, "ProcessorCount", "Le nombre de processus doit dependre de la machine (la CI a moins de coeurs)")
	assert_string_contains(_script, "Get-ChildItem", "La suite parallele doit trouver elle-meme les fichiers de tests/")


func test_chaque_processus_a_sa_propre_sauvegarde() -> void:
	assert_string_contains(_script, "$env:APPDATA = $partData",
		"Deux processus avec le meme user:// effaceraient la sauvegarde de test l'un de l'autre")
	assert_string_contains(_script, "$env:APPDATA = $appData", "APPDATA doit etre remis apres le lancement")


func test_un_fichier_qui_n_a_pas_tourne_fait_echouer_la_suite() -> void:
	assert_string_contains(_script, "$ran -ne $part.Files.Count",
		"GUT ignore sans erreur un script illisible : le nombre de scripts lances doit etre verifie")
