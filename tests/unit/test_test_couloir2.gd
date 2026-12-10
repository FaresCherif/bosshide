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
	for path in ["Bureaux/Bureau1", "Couloir2/Cloison", "BureauPerso", "Manager/SecteurVisuelCouloir1"]:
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


# Parallaxe autour du centre de l'ecran : l'armoire du couloir 2 est dessinee vers lui, moins loin
func test_le_couloir_2_defile_moins_vite() -> void:
	var level: Node = await _add_level()
	var desk: Area2D = level.get_node("Bureaux/BureauFond1")
	var visual: Control = desk.get_node("Visuel")
	var player: Node2D = level.get_node("Player")
	player.position.x = desk.global_position.x
	await wait_process_frames(3)
	var aligned_x := visual.position.x
	player.position.x = desk.global_position.x - 300.0
	await wait_process_frames(3)
	assert_almost_eq(level._view_x(), player.position.x, 1.0, "Au milieu du niveau, la camera suit le joueur")
	assert_almost_eq(visual.position.x - aligned_x, -300.0 * (1.0 - DepthRules.LANE_2_PARALLAX), 1.0, "L'armoire est dessinee vers le centre de l'ecran, selon la vitesse du couloir 2")
	assert_eq(desk.global_position.x, player.position.x + 300.0, "La zone de l'armoire, elle, ne bouge pas")


# Contre un mur, la camera est arretee : plus rien ne glisse quand le joueur avance
func test_contre_un_mur_rien_ne_glisse() -> void:
	var level: Node = await _add_level()
	var player: Node2D = level.get_node("Player")
	var desk_visual: Control = level.get_node("Bureaux/BureauFond1/Visuel")
	var boss_visual: Node2D = level.get_node("Manager/Visuel")
	var foreground: ForegroundProps = level.get_node("PremierPlan")
	# La camera est arretee a gauche de -400, comme contre le mur (l'ecran headless est minuscule)
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = -400
	player.position.x = -840.0
	await wait_process_frames(3)
	var before := [desk_visual.position.x, boss_visual.position.x, foreground.view_x]
	player.position.x = -760.0
	await wait_process_frames(3)
	assert_almost_eq(desk_visual.position.x, before[0], 0.01, "L'armoire du fond ne glisse pas")
	assert_almost_eq(boss_visual.position.x, before[1], 0.01, "Le Boss non plus")
	assert_almost_eq(foreground.view_x, before[2], 0.01, "Ni le premier plan")


# Au fond, le joueur est dessine comme son couloir : aligne avec l'armoire du couloir 2
func test_au_fond_le_joueur_est_aligne_avec_son_armoire() -> void:
	var level: Node = await _add_level()
	await _go_to_lane_2(level)
	var player: Node2D = level.get_node("Player")
	var desk: Area2D = level.get_node("Bureaux/BureauFond1")
	player.position.x = desk.global_position.x - 250.0
	await wait_process_frames(3)
	var view_x: float = level._view_x()
	assert_almost_eq(player.visual_offset(), DepthRules.offset(player.position.x, view_x, DepthRules.LANE_2_PARALLAX), 0.5)
	# Camera arretee (comme contre le mur gauche) : le joueur et l'armoire du fond restent decales pareil
	(player.get_node("Camera2D") as Camera2D).limit_left = -400
	player.position.x = -850.0
	desk.position.x = -800.0
	await wait_process_frames(3)
	view_x = level._view_x()
	# Decalage du dessin de l'armoire : son Visuel part de -40 (desk.tscn)
	var desk_shift: float = desk.get_node("Visuel").position.x + 40.0
	assert_almost_eq(player.visual_offset() - desk_shift, (desk.global_position.x - player.position.x) * (1.0 - DepthRules.LANE_2_PARALLAX), 1.0, "Contre le mur, toujours le meme ecart qu'au milieu")


func test_le_boss_au_fond_defile_et_son_regard_le_suit() -> void:
	var level: Node = await _add_level()
	var boss: Node2D = level.get_node("Manager")
	var player: Node2D = level.get_node("Player")
	player.position.x = boss.global_position.x + 200.0
	await wait_process_frames(3)
	var expected := DepthRules.offset(boss.global_position.x, level._view_x(), DepthRules.BACK_PARALLAX)
	assert_gt(expected, 0.0, "Le joueur a droite : le Boss est dessine vers lui")
	assert_almost_eq(boss.get_node("Visuel").position.x, expected, 0.5)
	assert_almost_eq(boss.eyes().x, expected, 0.5, "Ses yeux aussi")
	assert_almost_eq((boss.get_node("SecteurVisuel") as VisionCone).apex.x, expected, 0.5, "Le cone part de ses yeux")
	assert_lt(boss.get_node("Visuel").scale.x, 0.67 * 0.99, "Le Boss est a l'echelle du fond")


func test_les_murs_et_les_portes_ont_une_face_en_profondeur() -> void:
	var level: Node = await _add_level()
	var walls: DepthWalls = level.get_node("MursProfondeur")
	assert_eq(walls.z_index, -1, "Devant le couloir 2, derriere le couloir 1")
	assert_eq(walls.building.x, -880.0, "Bord interieur du mur gauche")
	assert_eq(walls.building.y, 880.0)
	assert_eq(walls.part, DepthWalls.Part.FRONT)


# Le long d'un mur, le joueur du couloir 2 passe devant la partie du fond de la face du mur
func test_la_face_du_mur_au_fond_passe_derriere_le_couloir_2() -> void:
	var level: Node = await _add_level()
	var back: DepthWalls = level.get_node("MursProfondeurFond")
	assert_eq(back.part, DepthWalls.Part.BACK)
	assert_eq(back.z_index, -3, "Au niveau de la moquette du couloir 2")
	assert_lt(back.z_index, level.get_node("Bureaux/BureauFond1").z_index, "Derriere ce qui est dans le couloir 2")
	assert_gt(back.get_index(), level.get_node("Couloir2").get_index(), "Dessinee apres la moquette du couloir")
	assert_eq(back.building, level.get_node("MursProfondeur").building)


# Au couloir 2, le Boss voit ce que son cone couvre a la hauteur des pieds du joueur, la ou il est
# dessine : pas le tiers du sol du couloir 1
func test_au_couloir_2_le_boss_voit_la_tranche_de_son_cone() -> void:
	var level: Node = await _add_level()
	await _go_to_lane_2(level)
	var boss: Node2D = level.get_node("Manager")
	var player: Node2D = level.get_node("Player")
	boss.set_physics_process(false)
	# Regard fige au debut de son cycle : a gauche
	boss._watch = ManagerWatch.new(boss.facing_duration, boss.back_duration, boss.sector_duration)
	boss._watch.update(0.0)
	var zone_width: float = boss.get_node("Zone/CollisionShape2D").shape.size.x
	var center: float = boss._watch.look_center(zone_width)
	assert_lt(center, -zone_width / 6.0, "Le Boss regarde a gauche")
	# Au milieu du tiers regarde du couloir 1, mais hors de la tranche du cone au couloir 2
	player.position.x = boss.global_position.x + center
	await wait_process_frames(3)
	var span: Vector2 = boss.lane_2_span()
	var drawn: float = player.position.x - boss.global_position.x + player.visual_offset()
	assert_false(drawn >= span.x and drawn <= span.y, "Hors du rouge dessine au couloir 2")
	boss._physics_process(0.0)
	assert_false(level._progress.is_game_over(), "Hors de la tranche de son cone, le Boss ne le voit pas")
	# Dans la tranche du cone
	player.position.x = boss.global_position.x + (span.x + span.y) / 2.0
	await wait_process_frames(3)
	await wait_physics_frames(2)
	span = boss.lane_2_span()
	drawn = player.position.x - boss.global_position.x + player.visual_offset()
	assert_between(drawn, span.x, span.y, "Dans le rouge dessine")
	boss._physics_process(0.0)
	assert_true(level._progress.is_game_over(), "Dans la tranche de son cone, le Boss le voit")


func test_le_boss_marque_le_sol_des_deux_couloirs() -> void:
	var level: Node = await _add_level()
	var back: VisionCone = level.get_node("Manager/SecteurVisuelSol")
	assert_eq(back.lane_line_y, DepthRules.LANE_2_FEET_Y, "Le niveau a un couloir 2 : lisere a son sol")
	assert_true((level.get_node("Manager/SecteurVisuelCouloir1") as VisionCone).floor_line, "Et au sol du couloir 1")
