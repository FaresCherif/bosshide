extends GutTest

# Scene de test du bilan annuel : lancee a la main avec F6, elle ouvre le jeu directement sur le diplome
const SCENE_PATH := "res://levels/test_bilan.tscn"


func test_la_scene_n_est_pas_dans_le_jeu() -> void:
	assert_false(Game.LEVELS.has(SCENE_PATH), "La scene de test ne doit pas etre dans le jeu")


func test_la_scene_ouvre_directement_le_diplome() -> void:
	var scene: PackedScene = load(SCENE_PATH)
	var root: Node = add_child_autofree(scene.instantiate())
	await wait_frames(2)
	var game: Node = root.get_node("Jeu")
	assert_true(game.get_node("Interface/FinDuJeu").visible, "Le diplome doit s'afficher tout de suite")
	assert_null(game.get_node_or_null("Niveau"), "Aucun niveau ne doit rester charge")
	assert_string_contains(game.get_node("Interface/FinDuJeu/Diplome/Total").text, "Annual review:")


func test_la_scene_ne_touche_pas_la_vraie_sauvegarde() -> void:
	var previous := SaveData.path
	var scene: PackedScene = load(SCENE_PATH)
	add_child_autofree(scene.instantiate())
	assert_eq(SaveData.path, "user://test_bilan.cfg", "La scene doit sauvegarder dans son propre fichier")
	SaveData.path = previous
