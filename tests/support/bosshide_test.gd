extends GutTest

# Outils partages par les tests (evenements, jeu, niveau, ecran). Un test qui en a besoin commence
# par : extends "res://tests/support/bosshide_test.gd" au lieu de : extends GutTest

const GAME_PATH := "res://Game.tscn"


func _pressed(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _add_body_at(x: float) -> StaticBody2D:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	body.add_child(shape)
	body.position.x = x
	return add_child_autofree(body)


# En headless la fenetre est minuscule : on place la scene dans un viewport a la taille du jeu
func _screen_size() -> Vector2i:
	return Vector2i(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"))


func _add_in_game_viewport(node: Node) -> Node:
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = _screen_size()
	viewport.add_child(node)
	return node


func _assert_inside_screen(screen: Control) -> void:
	var bounds := Rect2(Vector2.ZERO, Vector2(_screen_size()))
	for node in screen.find_children("*", "Control", true, false):
		var control := node as Control
		if control.is_visible_in_tree():
			assert_true(bounds.encloses(control.get_global_rect()), "%s doit rester dans l'ecran : %s" % [control.name, control.get_global_rect()])


# Clock in demarre le niveau tout de suite : le delai du badge et les scenes animees
# (intro, fin) ont leurs propres tests
func _add_game() -> Node:
	var scene: PackedScene = load(GAME_PATH)
	var game: Node = add_child_autofree(scene.instantiate())
	game.clock_in_delay = 0.0
	game.story_enabled = false
	return game


# Appuie sur Play : le jeu demarre sur le menu, sans niveau charge
func _add_game_playing() -> Node:
	var game := _add_game()
	_button(game, "MenuPrincipal/Boutons/Jouer").pressed.emit()
	return game


func _level(game: Node) -> Node:
	return game.get_node_or_null("Niveau")


func _button(game: Node, path: String) -> Button:
	return game.get_node("Interface/" + path)


func _press(level: Node, action: String) -> void:
	level._unhandled_input(_pressed(action))


# Place le joueur et laisse la physique mettre a jour les zones qui le touchent
func _move_player(level: Node, x: float) -> void:
	level.get_node("Player").position.x = x
	await wait_physics_frames(3)


func _start_talk(level: Node) -> void:
	level.get_node("Player").position.x = level.get_node("Collegue").position.x
	await wait_physics_frames(5)


# Met le manager de dos et place le joueur sur la cle, sans appuyer sur E
func _place_player_on_key_behind_manager(level: Node) -> void:
	level.get_node("Manager")._physics_process(ManagerWatch.FACING_DURATION)
	level.get_node("Player").position = level.get_node("Cle").position
	await wait_physics_frames(5)
