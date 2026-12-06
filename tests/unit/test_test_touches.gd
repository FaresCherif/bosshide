extends GutTest

# Scene de test des touches : lancee a la main avec F6, hors de Game.LEVELS
const SCENE_PATH := "res://levels/test_touches.tscn"


func after_each() -> void:
	KeyBindings.erase()
	KeyBindings.new().apply()


func _load() -> Node:
	var scene: PackedScene = load(SCENE_PATH)
	return scene.instantiate()


func test_la_scene_a_le_minimum_pour_un_niveau() -> void:
	var level: Node = autofree(_load())
	for name in ["Player", "Arrivee", "Interface", "Cle", "Porte", "Affiche"]:
		assert_not_null(level.get_node_or_null(name), "La scene doit contenir " + name)
	assert_false(Game.LEVELS.has(SCENE_PATH), "La scene de test ne doit pas etre dans le jeu")


func test_le_joueur_demarre_juste_avant_la_cle_sans_manager() -> void:
	var level: Node = add_child_autofree(_load())
	var gap: float = level.get_node("Cle").position.x - level.get_node("Player").position.x
	assert_between(gap, 60.0, 200.0, "Le joueur doit demarrer juste a gauche de la cle")
	assert_eq(get_tree().get_nodes_in_group("managers").filter(func(m): return level.is_ancestor_of(m)).size(), 0, "Pas de manager")


func test_la_scene_applique_les_touches_sauvegardees() -> void:
	var saved := KeyBindings.new()
	saved.assign("grab_key", 0, KEY_G)
	saved.save()
	KeyBindings.new().apply()
	var level: Node = add_child_autofree(_load())
	assert_eq(KeyBindings.label("grab_key"), "G", "F6 ne passe pas par le jeu : la scene relit les touches")
	assert_string_contains(level.get_node("Affiche").displayed_text(), "Press G", "L'affiche nomme la touche sauvegardee")
	level.get_node("Player").position.x = level.get_node("Cle").position.x
	await wait_physics_frames(5)
	assert_eq(level.get_node("Cle/Touche").text, "G", "La touche au-dessus de la cle est la touche sauvegardee")
