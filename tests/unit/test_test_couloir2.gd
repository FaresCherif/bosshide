extends GutTest

# Scene de test des deux couloirs : lancee a la main avec F6, hors de Game.LEVELS. Un Boss surveille
# les deux couloirs, une armoire dans chacun, et une patrouille fait sa ronde dans le couloir 2.
const SCENE_PATH := "res://levels/test_couloir2.tscn"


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


func _go_to_lane_2(level: Node) -> void:
	level.get_node("Player").position.x = (level.get_node("Couloir2") as Corridor2).passages_x()[0]
	await wait_physics_frames(3)
	level._unhandled_input(_pressed("move_up"))
	await wait_seconds(LaneRules.SWITCH_DURATION + 0.05)


func test_la_scene_a_le_necessaire() -> void:
	var level: Node = autofree(load(SCENE_PATH).instantiate())
	for path in ["Player", "Couloir2", "Manager", "ManagerPatrouilleFond", "Bureaux/Bureau1", "Bureaux/BureauFond1", "Arrivee", "Interface"]:
		assert_not_null(level.get_node_or_null(path), "La scene doit contenir " + path)
	assert_false(Game.LEVELS.has(SCENE_PATH), "La scene de test ne doit pas etre dans le jeu")
	assert_eq(level.get_node("ManagerPatrouilleFond").lane, LaneRules.Lane.LANE_2)
	assert_eq(level.get_node("Bureaux/BureauFond1").lane, LaneRules.Lane.LANE_2)


func test_le_joueur_demarre_juste_avant_une_ouverture() -> void:
	var level: Node = await _add_level()
	var gap: float = (level.get_node("Couloir2") as Corridor2).passages_x()[0] - level.get_node("Player").position.x
	assert_between(gap, 40.0, 150.0, "Un pas a droite et le joueur est devant l'ouverture")


func test_a_l_armoire_du_couloir_2_le_boss_ne_voit_rien() -> void:
	var level: Node = await _add_level()
	await _go_to_lane_2(level)
	var player: Node2D = level.get_node("Player")
	player.position.x = level.get_node("Bureaux/BureauFond1").position.x
	await wait_physics_frames(3)
	assert_true(level._interaction_state()["on_desk"], "L'armoire du couloir 2 est a portee depuis le couloir 2")
	level._unhandled_input(_pressed("work"))
	assert_true(player.is_working(), "Le joueur fait semblant de chercher dans l'armoire du couloir 2")
	var boss: Node = level.get_node("Manager")
	for i in 4:
		boss._physics_process(ManagerWatch.SECTOR_DURATION)
		await wait_physics_frames(2)
	assert_false(level._progress.is_game_over(), "En travaillant a l'armoire du couloir 2, le Boss ne le voit pas")


func test_au_couloir_2_sans_armoire_le_boss_le_voit() -> void:
	var level: Node = await _add_level()
	await _go_to_lane_2(level)
	level.get_node("Player").position.x = level.get_node("Bureaux/BureauFond1").position.x
	var boss: Node = level.get_node("Manager")
	for i in 4:
		boss._physics_process(ManagerWatch.SECTOR_DURATION)
		await wait_physics_frames(2)
	assert_true(level._progress.is_game_over(), "Le Boss voit les deux couloirs")


func test_la_patrouille_du_couloir_2_ignore_le_couloir_1() -> void:
	var level: Node = await _add_level()
	var patrol: Node2D = level.get_node("ManagerPatrouilleFond")
	level.get_node("Player").position.x = patrol.position.x - 60.0
	await wait_physics_frames(5)
	assert_false(level._progress.is_game_over(), "Dans le couloir 1, la patrouille du couloir 2 ne le voit pas")


func test_l_armoire_du_couloir_2_ne_reagit_pas_au_couloir_1() -> void:
	var level: Node = await _add_level()
	level.get_node("Player").position.x = level.get_node("Bureaux/BureauFond2").position.x
	await wait_physics_frames(3)
	assert_false(level._interaction_state()["on_desk"], "Pas d'armoire du couloir 1 ici")


func test_attiree_la_patrouille_du_couloir_2_reste_dans_son_couloir() -> void:
	var level: Node = await _add_level()
	var patrol: Node2D = level.get_node("ManagerPatrouilleFond")
	var corridor: Corridor2 = level.get_node("Couloir2")
	level._attract_patrols(-5000.0, 1.0)
	patrol._physics_process(30.0)
	assert_eq(patrol.position.x, corridor.span().x + Corridor2.END_MARGIN, "Elle court au bout de son couloir, le plus pres du bruit")
	assert_eq(patrol.position.y, LaneRules.LANE_2_Y, "Toujours dans le couloir 2")


func test_au_couloir_2_le_couloir_2_reste_opaque() -> void:
	var level: Node = await _add_level()
	await _go_to_lane_2(level)
	assert_almost_eq(level.get_node("Bureaux/Bureau1").modulate.a, LaneRules.LANE_1_FADE, 0.01, "L'armoire du couloir 1 est transparente")
	assert_eq(level.get_node("Bureaux/BureauFond1").modulate.a, 1.0, "Celle du couloir 2 reste opaque")
	assert_eq(level.get_node("ManagerPatrouilleFond").modulate.a, 1.0, "La patrouille du couloir 2 aussi")


# Profondeur : depuis le couloir 2, le couloir 1 est flou ; au retour, tout redevient net
func test_depuis_le_couloir_2_le_couloir_1_est_flou() -> void:
	var level: Node = await _add_level()
	var blur: DepthOfField = level.get_node("Profondeur")
	assert_eq(blur.radius, 0.0, "Au depart tout est net")
	await _go_to_lane_2(level)
	assert_almost_eq(blur.radius, DepthRules.BLUR_RADIUS, 0.01, "Le couloir 1 est flou")
	for path in ["Bureaux/Bureau1", "Couloir2/Cloison", "BureauPerso"]:
		var item: CanvasItem = level.get_node(path)
		assert_true(blur.is_blurred(item), "%s est dans la vue floue" % path)
		assert_eq(item.visibility_layer, DepthRules.BLUR_LAYER, "%s n'est plus dessine net" % path)
	assert_false(blur.is_blurred(level.get_node("Bureaux/BureauFond1")), "L'armoire du couloir 2 reste nette")
	assert_eq(level.get_node("Player").visibility_layer & DepthRules.BLUR_LAYER, 0, "Le joueur reste net")
	level._unhandled_input(_pressed("move_down"))
	await wait_seconds(LaneRules.SWITCH_DURATION + 0.1)
	assert_almost_eq(blur.radius, 0.0, 0.01, "Revenu devant, plus de flou")
	assert_false(blur.is_blurred(level.get_node("Bureaux/Bureau1")))
	assert_eq(level.get_node("Bureaux/Bureau1").visibility_layer, DepthRules.MAIN_LAYER, "Dessinee nette a nouveau")


# Parallaxe : l'armoire du couloir 2 est alignee sous le joueur, et dessinee plus pres de lui quand il est loin
func test_le_couloir_2_defile_moins_vite() -> void:
	var level: Node = await _add_level()
	var desk: Area2D = level.get_node("Bureaux/BureauFond1")
	var visual: Control = desk.get_node("Visuel")
	var player: Node2D = level.get_node("Player")
	player.position.x = desk.global_position.x
	await wait_process_frames(2)
	var aligned_x := visual.global_position.x
	player.position.x = desk.global_position.x - 300.0
	await wait_process_frames(2)
	var shift := visual.global_position.x - aligned_x
	assert_lt(shift, 0.0, "Le joueur a gauche : l'armoire est dessinee vers lui")
	assert_almost_eq(shift, -300.0 * (1.0 - DepthRules.LANE_2_PARALLAX), 0.5, "Selon la vitesse du couloir 2")
	assert_eq(desk.global_position.x, player.position.x + 300.0, "La zone de l'armoire, elle, ne bouge pas")


func test_le_boss_au_fond_defile_et_son_regard_le_suit() -> void:
	var level: Node = await _add_level()
	var boss: Node2D = level.get_node("Manager")
	var player: Node2D = level.get_node("Player")
	player.position.x = boss.global_position.x + 200.0
	await wait_process_frames(2)
	var expected := 200.0 * (1.0 - DepthRules.BACK_PARALLAX)
	assert_almost_eq(boss.get_node("Visuel").position.x, expected, 0.5, "Le Boss est dessine vers le joueur")
	assert_almost_eq(boss.eyes().x, expected, 0.5, "Ses yeux aussi")
	assert_almost_eq((boss.get_node("SecteurVisuel") as VisionCone).apex.x, expected, 0.5, "Le cone part de ses yeux")
	assert_lt(boss.get_node("Visuel").scale.x, 0.67 * 0.99, "Le Boss est a l'echelle du fond")
