extends GutTest

const MANAGER_SCENE_PATH := "res://manager/manager.tscn"
const LEFT_SECTOR_X := -200.0
const RIGHT_SECTOR_X := 200.0


func _add_manager() -> Node2D:
	var scene: PackedScene = load(MANAGER_SCENE_PATH)
	return add_child_autofree(scene.instantiate())


func _add_body_at_manager() -> StaticBody2D:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	body.add_child(shape)
	return add_child_autofree(body)


func _add_body_at(x: float) -> StaticBody2D:
	var body := _add_body_at_manager()
	body.position.x = x
	return body


func test_la_scene_du_manager_s_instancie() -> void:
	var manager := _add_manager()
	assert_true(manager is Node2D, "Le manager doit etre un Node2D")
	assert_true(manager.get_node_or_null("Zone") is Area2D, "Le manager doit avoir une zone de detection")


func test_le_manager_ne_bloque_pas_le_joueur() -> void:
	var manager := _add_manager()
	assert_false(manager is PhysicsBody2D, "Le manager est en arriere-plan, il ne doit pas bloquer")


func test_la_zone_fait_600_pixels_de_large() -> void:
	var manager := _add_manager()
	var shape: RectangleShape2D = manager.get_node("Zone/CollisionShape2D").shape
	assert_eq(shape.size.x, 600.0, "La zone doit faire 600 pixels de large")


# Seul le regard est dessine (pas de cone pale de toute la zone) ; aux bouts de son balayage, il
# atteint les bords de la zone de detection
func test_le_regard_balaie_toute_la_zone_de_detection() -> void:
	var manager: Node2D = load(MANAGER_SCENE_PATH).instantiate()
	manager.back_duration = 0.0
	add_child_autofree(manager)
	assert_null(manager.get_node_or_null("ZoneVisuelle"), "Pas de cone pale de toute la zone")
	assert_null(manager.get_node_or_null("ZoneVisuelleSol"))
	var shape: RectangleShape2D = manager.get_node("Zone/CollisionShape2D").shape
	var cone: VisionCone = manager.get_node("SecteurVisuelSol")
	assert_almost_eq(cone.left_x, -shape.size.x / 2.0, 0.01, "Au depart, arrete a gauche, il touche le bord gauche")
	manager._physics_process(ManagerWatch.SIDE_PAUSE + 2.0 * ManagerWatch.SECTOR_DURATION + 0.5)
	assert_almost_eq(cone.right_x, shape.size.x / 2.0, 0.01, "Arrete a droite, il touche le bord droit")
	assert_eq(cone.floor_y, PlayerLook.FEET_Y, "Le cone descend jusqu'au sol du couloir 1")


func test_de_face_le_cone_est_visible() -> void:
	var manager := _add_manager()
	assert_true(manager.get_node("SecteurVisuel").visible, "Le cone doit etre visible de face")
	assert_true(manager.get_node("SecteurVisuelSol").visible, "Le bas du cone aussi")
	assert_eq(manager.get_node("Visuel").texture.resource_path, ManagerLook.watch_path("front_left"), "Le manager doit etre de face, les yeux a gauche")


func test_de_dos_la_bande_est_cachee_et_la_couleur_change() -> void:
	var manager := _add_manager()
	manager._physics_process(ManagerWatch.FACING_DURATION)
	assert_false(manager.get_node("SecteurVisuel").visible, "Le cone doit etre cache de dos")
	assert_false(manager.get_node("SecteurVisuelSol").visible, "Le bas du cone aussi")
	assert_eq(manager.get_node("Visuel").texture.resource_path, ManagerLook.watch_path(ManagerLook.BACK), "Le manager doit etre de dos")


func test_de_face_un_corps_dans_la_zone_est_repere() -> void:
	var manager := _add_manager()
	watch_signals(manager)
	var body := _add_body_at(LEFT_SECTOR_X)
	await wait_physics_frames(5)
	assert_signal_emitted_with_parameters(manager, "body_spotted", [body])


func test_de_dos_un_corps_dans_la_zone_n_est_pas_repere() -> void:
	var manager := _add_manager()
	manager._physics_process(ManagerWatch.FACING_DURATION)
	watch_signals(manager)
	_add_body_at_manager()
	await wait_physics_frames(5)
	assert_signal_not_emitted(manager, "body_spotted", "De dos le manager ne doit reperer personne")


func test_de_dos_un_corps_dans_la_zone_gauche_n_est_pas_repere() -> void:
	var manager := _add_manager()
	manager._physics_process(ManagerWatch.FACING_DURATION)
	watch_signals(manager)
	_add_body_at(LEFT_SECTOR_X)
	await wait_physics_frames(5)
	assert_signal_not_emitted(manager, "body_spotted", "De dos le manager ne doit reperer personne")


func test_un_corps_hors_de_la_zone_regardee_n_est_pas_repere() -> void:
	var manager := _add_manager()
	watch_signals(manager)
	_add_body_at(RIGHT_SECTOR_X)
	await wait_physics_frames(5)
	assert_signal_not_emitted(manager, "body_spotted", "En regardant a gauche le manager ne doit pas voir a droite")


func test_un_corps_a_droite_est_repere_quand_le_manager_y_regarde() -> void:
	var manager := _add_manager()
	manager._physics_process(ManagerWatch.SECTOR_DURATION * 2.0)
	watch_signals(manager)
	var body := _add_body_at(RIGHT_SECTOR_X)
	await wait_physics_frames(5)
	assert_signal_emitted_with_parameters(manager, "body_spotted", [body])


func test_le_cone_du_secteur_fait_un_tiers_de_la_zone() -> void:
	var manager := _add_manager()
	var shape: RectangleShape2D = manager.get_node("Zone/CollisionShape2D").shape
	var span: Vector2 = manager.get_node("SecteurVisuelSol").span()
	assert_almost_eq(span.y - span.x, shape.size.x / 3.0, 0.01, "Le secteur doit faire un tiers de la zone")


func test_le_cone_du_secteur_suit_le_regard() -> void:
	var manager := _add_manager()
	var sector: VisionCone = manager.get_node("SecteurVisuelSol")
	assert_almost_eq(sector.left_x, -300.0, 0.01, "Le secteur doit commencer a gauche")
	manager._physics_process(ManagerWatch.SECTOR_DURATION * 1.5)
	assert_almost_eq(sector.left_x, -100.0, 0.01, "Le secteur doit passer au centre")
	manager._physics_process(ManagerWatch.SECTOR_DURATION)
	assert_almost_eq(sector.left_x, 100.0, 0.01, "Le secteur doit passer a droite")


func test_le_cone_du_secteur_glisse_sans_a_coup() -> void:
	var manager: Node2D = load(MANAGER_SCENE_PATH).instantiate()
	manager.back_duration = 0.0
	add_child_autofree(manager)
	var sector: VisionCone = manager.get_node("SecteurVisuelSol")
	var previous := sector.left_x
	for i in 80:
		manager._physics_process(0.1)
		assert_lt(absf(sector.left_x - previous), 25.0, "Le cone ne saute pas d'un tiers a l'autre")
		previous = sector.left_x


func test_le_secteur_visuel_est_cache_de_dos() -> void:
	var manager := _add_manager()
	assert_true(manager.get_node("SecteurVisuel").visible, "Le secteur doit etre visible de face")
	assert_true(manager.get_node("SecteurVisuelSol").visible)
	manager._physics_process(ManagerWatch.FACING_DURATION)
	assert_false(manager.get_node("SecteurVisuel").visible, "Le secteur doit etre cache de dos")
	assert_false(manager.get_node("SecteurVisuelSol").visible)


func test_il_n_y_a_plus_de_fleche_le_cone_suffit() -> void:
	assert_null(_add_manager().get_node_or_null("Fleche"), "Le cone montre ou regarde le Boss")


func test_le_cone_part_des_yeux_du_boss() -> void:
	var manager := _add_manager()
	var sprite: Sprite2D = manager.get_node("Visuel")
	var head_top := sprite.position.y + (sprite.offset.y + ManagerLook.HEAD_TOP) * sprite.scale.y
	for name in ["SecteurVisuel", "SecteurVisuelSol"]:
		var apex: Vector2 = manager.get_node(name).apex
		assert_gt(apex.y, head_top, "Les yeux sont sous le haut de la tete : %s" % name)
		assert_lt(apex.y, head_top + 40.0, "Et au-dessus du menton : %s" % name)


func test_le_regard_du_boss_est_derriere_tout() -> void:
	var manager := _add_manager()
	var sprite: Sprite2D = manager.get_node("Visuel")
	for name in ["SecteurVisuel"]:
		assert_lt(manager.get_node(name).z_index, sprite.z_index, "Le haut du regard est derriere le Boss : %s" % name)
	for name in ["SecteurVisuelSol"]:
		var cone: VisionCone = manager.get_node(name)
		assert_lt(cone.z_index, LaneRules.LANE_2_Z_INDEX, "Le bas du regard est derriere le couloir 2 : %s" % name)
		assert_eq(cone.top_y, sprite.position.y, "Le bas du regard commence aux pieds du Boss : %s" % name)


func test_un_corps_du_couloir_2_dans_le_tiers_regarde_est_repere() -> void:
	var manager := _add_manager()
	watch_signals(manager)
	var body := _add_body_at(LEFT_SECTOR_X)
	body.position.y = LaneRules.LANE_2_Y
	body.collision_layer = LaneRules.layers(LaneRules.Lane.LANE_2)
	await wait_physics_frames(5)
	# Le Boss voit aussi le couloir 2
	assert_signal_emitted_with_parameters(manager, "body_spotted", [body])


func _add_tuned_manager() -> Node2D:
	var scene: PackedScene = load(MANAGER_SCENE_PATH)
	var manager: Node2D = scene.instantiate()
	manager.facing_duration = 6.0
	manager.back_duration = 4.0
	manager.sector_duration = 1.2
	return add_child_autofree(manager)


func test_les_durees_reglees_dans_le_niveau_sont_utilisees() -> void:
	var manager := _add_tuned_manager()
	manager._physics_process(6.0)
	assert_false(manager.get_node("SecteurVisuel").visible, "Le manager se retourne apres la duree de face reglee")
	manager._physics_process(4.0)
	assert_true(manager.get_node("SecteurVisuel").visible, "Le manager revient de face apres la duree de dos reglee")


func test_le_decalage_de_depart_avance_le_cycle() -> void:
	var scene: PackedScene = load(MANAGER_SCENE_PATH)
	var manager: Node2D = scene.instantiate()
	manager.start_offset = ManagerWatch.FACING_DURATION + 1.0
	add_child_autofree(manager)
	assert_false(manager.get_node("SecteurVisuel").visible, "Avec ce decalage, le manager demarre de dos")


func test_les_yeux_du_manager_suivent_le_tiers_surveille() -> void:
	var manager := _add_manager()
	var sprite: Sprite2D = manager.get_node("Visuel")
	manager._physics_process(ManagerWatch.SECTOR_DURATION)
	assert_eq(sprite.texture.resource_path, ManagerLook.watch_path("front_center"), "Le manager doit regarder au centre")
	manager._physics_process(ManagerWatch.SECTOR_DURATION)
	assert_eq(sprite.texture.resource_path, ManagerLook.watch_path("front_right"), "Le manager doit regarder a droite")


# Le boss se tient au fond, derriere le couloir 2, sur une bande de moquette du fond
func test_le_manager_est_dessine_au_fond_derriere_le_couloir_2() -> void:
	var manager := _add_manager()
	var sprite: Sprite2D = manager.get_node("Visuel")
	assert_lt(sprite.z_index, LaneRules.LANE_2_Z_INDEX, "Le manager doit etre derriere le couloir 2")
	assert_eq(sprite.position.y, LaneRules.BOSS_FEET_Y, "Les pieds du manager sont contre le mur du fond")
	var floor_strip: Control = manager.get_node("SolFond")
	assert_lte(floor_strip.position.y, LaneRules.BOSS_FEET_Y, "Une moquette du fond est sous ses pieds")
	assert_lt(floor_strip.z_index, sprite.z_index, "Sous lui, derriere tout")
	assert_almost_eq(sprite.scale.x, PlayerLook.WORLD_SCALE / PlayerLook.TEXTURE_SCALE * LaneRules.LANE_2_SCALE, 0.001, "Le manager doit avoir la taille du joueur au fond, dans le couloir 2")


const DOOR_STUB := preload("res://tests/doubles/door_stub.gd")


func _add_door_between(manager: Node2D) -> Node2D:
	var door: Node2D = add_child_autofree(DOOR_STUB.new())
	door.position.x = LEFT_SECTOR_X / 2.0
	manager.doors = [door]
	return door


func test_le_manager_ne_voit_pas_a_travers_une_porte_fermee() -> void:
	var manager := _add_manager()
	_add_door_between(manager)
	watch_signals(manager)
	_add_body_at(LEFT_SECTOR_X)
	await wait_physics_frames(5)
	assert_signal_not_emitted(manager, "body_spotted", "Une porte fermee cache le joueur au manager")


func test_le_manager_voit_par_une_porte_ouverte() -> void:
	var manager := _add_manager()
	_add_door_between(manager).open = true
	watch_signals(manager)
	var body := _add_body_at(LEFT_SECTOR_X)
	await wait_physics_frames(5)
	assert_signal_emitted_with_parameters(manager, "body_spotted", [body])


# Au couloir 1, le regard du Boss passe par-dessus la cloison basse : le bas du cone est dessine
# devant elle, jusqu'au sol du couloir 1, et celui de derriere s'arrete en haut de la cloison
func test_le_regard_du_boss_se_voit_au_couloir_1() -> void:
	var manager := _add_manager()
	var back: VisionCone = manager.get_node("SecteurVisuelSol")
	var front: VisionCone = manager.get_node("SecteurVisuelCouloir1")
	assert_eq(back.bottom_y, Corridor2Visual.PARTITION_TOP, "Derriere la cloison, le cone s'arrete en haut de la cloison")
	assert_eq(front.top_y, Corridor2Visual.PARTITION_TOP, "Devant, il reprend en haut de la cloison")
	assert_eq(front.floor_y, PlayerLook.FEET_Y, "Jusqu'au sol du couloir 1")
	assert_eq(front.z_index, -1, "Par-dessus la cloison basse (z -1), derriere le couloir 1")
	assert_false(back.floor_line, "Le lisere du sol est sur la partie de devant")
	manager._physics_process(ManagerWatch.SECTOR_DURATION * 1.5)
	assert_eq(front.span(), back.span(), "Les deux parties suivent le meme regard")
	assert_eq(front.apex, back.apex)
	assert_true(front.visible)
	manager._physics_process(ManagerWatch.FACING_DURATION)
	assert_false(front.visible, "Cache de dos, comme le reste du cone")


# Au couloir 2 aussi, un lisere rouge au sol montre ou le Boss voit : la tranche de la detection
func test_le_regard_du_boss_marque_le_sol_du_couloir_2() -> void:
	var manager := _add_manager()
	var back: VisionCone = manager.get_node("SecteurVisuelSol")
	assert_true(is_nan(back.lane_line_y), "Sans couloir 2, pas de lisere au fond")
	manager.show_lane_2_line(true)
	manager._physics_process(ManagerWatch.SECTOR_DURATION * 1.5)
	assert_eq(back.lane_line_y, DepthRules.LANE_2_FEET_Y, "Aux pieds du couloir 2")
	assert_eq(back.lane_line_span(), manager.lane_2_span(), "Exactement la ou le Boss voit au couloir 2")
	manager.show_lane_2_line(false)
	assert_true(is_nan(back.lane_line_y))
