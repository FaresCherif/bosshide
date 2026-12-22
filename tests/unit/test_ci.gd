extends GutTest

# Verifie le workflow qui lance les tests a chaque push (.github/workflows/tests.yml), avec le
# meme Godot que le deploiement (itch.yml).

const WORKFLOW_PATH := "res://.github/workflows/tests.yml"
const DEPLOY_PATH := "res://.github/workflows/itch.yml"

var _workflow := ""


func before_all() -> void:
	_workflow = FileAccess.get_file_as_string(WORKFLOW_PATH)


func test_les_tests_tournent_a_chaque_push_et_pull_request() -> void:
	assert_string_contains(_workflow, "branches: [master]", "Un push sur master doit lancer les tests")
	assert_string_contains(_workflow, "pull_request:")
	assert_string_contains(_workflow, "run: .\\run_tests.ps1", "Le workflow doit lancer toute la suite")


func test_ce_workflow_ne_publie_rien() -> void:
	assert_ne(_workflow, "", "Le workflow doit exister")
	assert_false(_workflow.contains("butler"), "Seul un tag de version publie sur itch.io")
	assert_false(_workflow.contains("secrets."), "Les tests n'ont besoin d'aucun secret")
	assert_string_contains(_workflow, "contents: read", "Le depot ne doit etre accessible qu'en lecture")


func test_meme_godot_que_le_deploiement() -> void:
	var deploy := FileAccess.get_file_as_string(DEPLOY_PATH)
	for line in ["key: godot-4.3-stable-${{ hashFiles('ci/install_godot.ps1') }}", "Godot_v4.3-stable_win64_console.exe"]:
		assert_string_contains(_workflow, line)
		assert_string_contains(deploy, line)
