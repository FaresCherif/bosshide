extends GutTest

# Scene de test du couloir du fond et du placard de menage : lancee a la main avec F6, hors de Game.LEVELS
const SCENE_PATH := "res://levels/test_placard.tscn"


func after_each() -> void:
	KeyBindings.new().apply()


func _add_level() -> Node:
	var level: Node = add_child_autofree(load(SCENE_PATH).instantiate())
	await wait_physics_frames(2)
	return level


func _pressed(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _press(level: Node, action: String) -> void:
	level._unhandled_input(_pressed(action))


# Place le joueur et laisse la physique mettre a jour les zones qui le touchent
func _move_player(level: Node, x: float) -> void:
	level.get_node("Player").position.x = x
	await wait_physics_frames(3)


func _first_passage(level: Node) -> float:
	return (level.get_node("Couloir2") as Corridor2).passages_x()[0]


func _go_back(level: Node) -> void:
	await _move_player(level, _first_passage(level))
	_press(level, "move_up")
	await wait_seconds(LaneRules.SWITCH_DURATION + 0.05)


func test_la_scene_a_le_minimum_pour_un_niveau() -> void:
	var level: Node = autofree(load(SCENE_PATH).instantiate())
	for name in ["Player", "Couloir2", "Placard", "CleConcierge", "Arrivee", "Interface"]:
		assert_not_null(level.get_node_or_null(name), "La scene doit contenir " + name)
	assert_false(Game.LEVELS.has(SCENE_PATH), "La scene de test ne doit pas etre dans le jeu")


func test_le_joueur_demarre_juste_avant_un_passage_sans_manager() -> void:
	var level: Node = await _add_level()
	var gap: float = _first_passage(level) - level.get_node("Player").position.x
	assert_between(gap, 40.0, 150.0, "Un pas a droite et le joueur est devant l'ouverture")
	assert_eq(level.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.is_in_group("managers")).size(), 0, "Pas de manager")


func test_haut_a_un_passage_mene_au_fond_et_bas_ramene_devant() -> void:
	var level: Node = await _add_level()
	var player: Node = level.get_node("Player")
	await _move_player(level, _first_passage(level))
	_press(level, "move_up")
	assert_eq(player.lane(), LaneRules.Lane.LANE_2, "Haut a une ouverture passe au fond")
	await wait_seconds(LaneRules.SWITCH_DURATION + 0.05)
	_press(level, "move_down")
	assert_eq(player.lane(), LaneRules.Lane.LANE_1, "Bas a une ouverture revient devant")


func test_au_fond_le_joueur_et_la_camera_montent_dans_le_couloir_2() -> void:
	var level: Node = await _add_level()
	var player: Node2D = level.get_node("Player")
	var camera: Camera2D = player.get_node("Camera2D")
	var floor_rect: Rect2 = level.get_node("Sol").get_rect()
	assert_eq(camera.limit_bottom, LevelBounds.camera_bottom(floor_rect), "Dans le couloir 1, le cadrage de toujours")
	await _go_back(level)
	assert_almost_eq(player.position.y, LaneRules.LANE_2_Y, 0.5, "Le corps est sur le sol du couloir 2")
	assert_eq(camera.limit_bottom, LevelBounds.camera_bottom(floor_rect, LaneRules.Lane.LANE_2), "La camera a suivi le joueur")
	_press(level, "move_down")
	await wait_seconds(LaneRules.SWITCH_DURATION + 0.05)
	assert_almost_eq(player.position.y, 0.0, 0.5, "Revenu au couloir 1")
	assert_eq(camera.limit_bottom, LevelBounds.camera_bottom(floor_rect), "La camera est redescendue")


func test_le_trousseau_et_le_placard_sont_a_la_hauteur_du_couloir_2() -> void:
	var level: Node = await _add_level()
	for name in ["Placard", "CleConcierge"]:
		assert_eq(level.get_node(name).position.y, LaneRules.LANE_2_Y, name)


func test_la_touche_du_couloir_2_est_dans_l_ouverture() -> void:
	var level: Node = await _add_level()
	await _go_back(level)
	await wait_physics_frames(2)
	var prompt: Label = level.get_node("Couloir2/Touche")
	assert_eq(prompt.position.y, LaneRules.prompt_y(LaneRules.Lane.LANE_2), "La touche Bas est dans l'ouverture, sous le joueur du couloir 2")


func test_haut_hors_d_un_passage_ne_fait_rien() -> void:
	var level: Node = await _add_level()
	await _move_player(level, -100.0)
	_press(level, "move_up")
	assert_eq(level.get_node("Player").lane(), LaneRules.Lane.LANE_1, "La cloison bloque hors des ouvertures")


func test_la_touche_du_passage_s_affiche_a_portee() -> void:
	var level: Node = await _add_level()
	var corridor: Corridor2 = level.get_node("Couloir2")
	assert_false(corridor.is_prompt_visible(), "Au depart, loin de l'ouverture, pas de touche")
	await _move_player(level, _first_passage(level))
	assert_true(corridor.is_prompt_visible(), "Devant l'ouverture, la touche pour passer au fond s'affiche")
	assert_eq(corridor.get_node("Touche").text, KeyBindings.label("move_up"))
	await _go_back(level)
	await wait_physics_frames(2)
	assert_eq(corridor.get_node("Touche").text, KeyBindings.label("move_down"), "Au fond, c'est la touche pour revenir")
	await _move_player(level, -100.0)
	assert_false(corridor.is_prompt_visible(), "Loin d'une ouverture, rien")


func test_le_fond_est_ferme_par_le_mur() -> void:
	var level: Node = await _add_level()
	var player: Node = level.get_node("Player")
	await _go_back(level)
	Input.action_press("move_left")
	# Assez longtemps pour arriver au mur gauche
	await wait_physics_frames(150)
	Input.action_release("move_left")
	var corridor: Corridor2 = level.get_node("Couloir2")
	assert_gt(player.position.x, corridor.span().x, "Au fond, le joueur ne depasse pas le mur du batiment")
	assert_almost_eq(corridor.span().x, -580.0, 0.5, "Le couloir 2 va jusqu'au mur gauche")


func test_au_fond_les_armoires_ne_reagissent_pas() -> void:
	var level: Node = await _add_level()
	await _go_back(level)
	await _move_player(level, -60.0)
	assert_false(level._interaction_state()["on_desk"], "On ne travaille pas a une armoire depuis le fond")


func test_le_placard_est_ferme_sans_le_trousseau() -> void:
	var level: Node = await _add_level()
	watch_signals(level)
	await _go_back(level)
	await _move_player(level, 160.0)
	_press(level, "work")
	assert_not_null(level.get_node_or_null("TexteFerme"), "Un texte dit que le placard est ferme")
	assert_string_contains(level.get_node("TexteFerme").text, LevelResult.CLOSET_LOCKED)
	assert_signal_not_emitted(level, "closet_found")
	assert_signal_not_emitted(level, "succeeded")


func test_devant_le_placard_on_ne_l_ouvre_pas() -> void:
	var level: Node = await _add_level()
	await _move_player(level, 160.0)
	assert_false(level._interaction_state()["at_closet"], "Le placard est dans le mur du fond")


func test_le_trousseau_se_prend_au_fond() -> void:
	var level: Node = await _add_level()
	await _go_back(level)
	await _move_player(level, -190.0)
	assert_true(level.get_node("CleConcierge/Touche").visible, "La touche de prise s'affiche au-dessus du trousseau")
	_press(level, "grab_key")
	assert_false(level.get_node("CleConcierge").visible, "Le trousseau quitte son crochet")
	assert_true(level.get_node("Interface/IndicateurConcierge").visible, "L'indicateur du trousseau s'affiche")
	assert_not_null(level.get_node_or_null("TexteCle"), "Un texte monte au-dessus du joueur")
	assert_eq(Sfx.played.back(), SoundBank.KEY_GRAB)


func test_avec_le_trousseau_le_placard_finit_le_niveau_avec_le_bonus() -> void:
	var level: Node = await _add_level()
	watch_signals(level)
	await _go_back(level)
	await _move_player(level, -190.0)
	_press(level, "grab_key")
	await _move_player(level, 160.0)
	_press(level, "work")
	assert_signal_emitted(level, "closet_found")
	assert_signal_emitted(level, "succeeded")
	var score: int = get_signal_parameters(level, "succeeded")[0]
	assert_gte(score, LevelResult.CLOSET_BONUS, "Le score compte le bonus du placard")
	assert_eq(level.get_node("Interface/MessageSucces/Tampon").text, LevelResult.CLOSET_STAMP)
	assert_string_contains(level.get_node("Interface/MessageSucces/Details").text, "closet +%d" % LevelResult.CLOSET_BONUS)
	assert_string_starts_with(level.get_node("Interface/MessageSucces/Pied").text, "Boss's note:")
	assert_true(level.get_node("Interface/MessageSucces/Pied").text in LevelResult.CLOSET_NOTES, "La note du patron parle du placard")
	assert_true(level.get_node("Placard/Visuel").occupied, "Le placard affiche CLOSED FOR CLEANING")
	assert_false(level.get_node("Player").visible, "Le joueur s'est enferme")
	assert_true(level.get_node("Interface/MessageSucces").visible)


func test_les_zones_de_devant_ignorent_le_couloir_du_fond() -> void:
	var back := LaneRules.layers(LaneRules.Lane.LANE_2)
	for path in ["res://level/desk.tscn", "res://level/key.tscn", "res://level/post_it.tscn", "res://level/colleague.tscn"]:
		var area: Area2D = autofree(load(path).instantiate())
		assert_eq(area.collision_mask & back, 0, "%s ne doit pas voir le joueur du fond" % path)
	var door: Node = autofree(load("res://level/door.tscn").instantiate())
	assert_eq(door.get_node("Zone").collision_mask & back, 0, "On n'ouvre pas une porte depuis le fond")
	var patrol: Node = autofree(load("res://manager/patrolling_manager.tscn").instantiate())
	assert_eq(patrol.get_node("Zone").collision_mask & back, 0, "La patrouille ne regarde pas derriere les cloisons")


func test_le_boss_voit_les_deux_couloirs() -> void:
	var boss: Node = autofree(load("res://manager/manager.tscn").instantiate())
	var mask: int = boss.get_node("Zone").collision_mask
	assert_ne(mask & LaneRules.layers(LaneRules.Lane.LANE_1), 0)
	assert_ne(mask & LaneRules.layers(LaneRules.Lane.LANE_2), 0, "Le Boss surveille de haut : il voit aussi le fond")


func test_le_trousseau_et_le_placard_ne_voient_que_le_fond() -> void:
	for path in ["res://level/janitor_keys.tscn", "res://level/janitor_closet.tscn"]:
		var area: Area2D = autofree(load(path).instantiate())
		assert_eq(area.collision_mask, LaneRules.layers(LaneRules.Lane.LANE_2), path)


func test_dans_le_couloir_2_le_couloir_1_est_transparent() -> void:
	var level: Node = await _add_level()
	var partition: CanvasItem = level.get_node("Couloir2/Cloison")
	var desk: CanvasItem = level.get_node("Bureaux/Bureau1")
	var home_desk: CanvasItem = level.get_node("BureauPerso")
	assert_eq(partition.modulate.a, 1.0, "Dans le couloir 1, la cloison est opaque")
	await _go_back(level)
	for item: CanvasItem in [partition, desk, home_desk]:
		assert_almost_eq(item.modulate.a, LaneRules.LANE_1_FADE, 0.01, "%s se voit en transparence depuis le couloir 2" % item.name)
	assert_eq(level.get_node("MurDroit").modulate.a, 1.0, "Les murs restent opaques")
	_press(level, "move_down")
	await wait_seconds(LaneRules.SWITCH_DURATION + 0.05)
	assert_almost_eq(partition.modulate.a, 1.0, 0.01, "Revenu dans le couloir 1, tout redevient opaque")
	assert_almost_eq(desk.modulate.a, 1.0, 0.01)


func test_la_collegue_et_la_patrouille_du_couloir_1_deviennent_transparentes() -> void:
	var level: Node = add_child_autofree(load("res://levels/level_06.tscn").instantiate())
	await wait_physics_frames(2)
	level._fade_lane_1(LaneRules.Lane.LANE_2)
	await wait_seconds(LaneRules.SWITCH_DURATION + 0.05)
	assert_almost_eq(level.get_node("Collegue").modulate.a, LaneRules.LANE_1_FADE, 0.01, "La collegue est dans le couloir 1")
	assert_almost_eq(level.get_node("ManagerPatrouille").modulate.a, LaneRules.LANE_1_FADE, 0.01, "La patrouille aussi")
	assert_eq(level.get_node("Manager").modulate.a, 1.0, "Le Boss statique, a l'arriere-plan, reste opaque")
