extends GutTest

# Scene de test de la roue des recompenses : lancee a la main avec F6, elle ouvre le menu avec des pieces
const SCENE_PATH := "res://levels/test_roue.tscn"
const SAVE_PATH := "user://test_roue.cfg"


func after_each() -> void:
	SaveData.erase(SAVE_PATH)


func test_la_scene_n_est_pas_dans_le_jeu() -> void:
	assert_false(Game.LEVELS.has(SCENE_PATH), "La scene de test ne doit pas etre dans le jeu")


func test_la_scene_ouvre_le_menu_avec_des_pieces() -> void:
	var previous := SaveData.path
	var root: Node = add_child_autofree(load(SCENE_PATH).instantiate())
	await wait_frames(2)
	var game: Game = root.get_node("Jeu")
	assert_true(game.get_node("Interface/MenuPrincipal").visible, "Le menu s'affiche")
	assert_gte(game._profile.coins(), 1000, "De quoi tourner la roue")
	assert_string_contains(game.get_node("Interface/MenuPrincipal/Roue").text, "coins")
	assert_eq(SaveData.path, SAVE_PATH, "La scene sauvegarde dans son propre fichier")
	SaveData.path = previous
