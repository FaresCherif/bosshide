extends GutTest

const SCENE_PATH := "res://manager/hr_manager.tscn"
const DOOR_STUB := preload("res://tests/doubles/door_stub.gd")


func _add_manager() -> Node2D:
	var scene: PackedScene = load(SCENE_PATH)
	return add_child_autofree(scene.instantiate())


func _add_body_at(x: float) -> StaticBody2D:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	body.add_child(shape)
	body.position.x = x
	return add_child_autofree(body)


func _zone_span(manager: Node2D) -> Vector2:
	var shape_node: CollisionShape2D = manager.get_node("Zone/CollisionShape2D")
	var width: float = (shape_node.shape as RectangleShape2D).size.x
	return Vector2(shape_node.position.x - width / 2.0, shape_node.position.x + width / 2.0)


func test_la_scene_s_instancie_dans_ses_groupes() -> void:
	var manager := _add_manager()
	assert_true(manager.is_in_group("managers"), "La RH est un manager (le niveau la connecte)")
	assert_true(manager.is_in_group(manager.GROUP), "Et une RH")
	assert_false(manager.is_in_group("patrolling_managers"), "Elle ne patrouille pas")
	assert_false(manager is PhysicsBody2D, "Elle ne bloque pas le joueur")


func test_a_son_poste_elle_est_de_face_et_surveille_200_px_sous_elle() -> void:
	var manager := _add_manager()
	assert_true(manager.is_front())
	assert_eq(manager.get_node("Visuel").animation, ManagerLook.FRONT, "Elle est dessinee de face")
	assert_eq(_zone_span(manager), Vector2(-100, 100), "Sa zone fait 200 px, centree sur elle")
	var cone: VisionCone = manager.get_node("ZoneVisuelle")
	assert_eq(cone.span(), Vector2(-100, 100), "Le cone couvre la meme bande au sol")
	assert_eq(cone.floor_y, PlayerLook.FEET_Y)
	assert_between(cone.apex.y, -64.0, 0.0, "Le cone part de ses yeux")


func test_sans_bruit_elle_ne_bouge_pas() -> void:
	var scene: PackedScene = load(SCENE_PATH)
	var manager: Node2D = scene.instantiate()
	manager.position.x = 200.0
	add_child_autofree(manager)
	manager._physics_process(5.0)
	assert_eq(manager.position.x, 200.0)


func test_un_sifflement_la_fait_marcher_de_profil_vers_le_bruit() -> void:
	var manager := _add_manager()
	manager.hear(-400.0)
	manager._physics_process(0.5)
	var sprite: AnimatedSprite2D = manager.get_node("Visuel")
	assert_eq(sprite.animation, ManagerLook.WALK, "Elle marche")
	assert_true(sprite.flip_h, "Vers la gauche, elle est retournee")
	assert_eq(manager.position.x, -HrDuty.SPEED * 0.5)
	assert_eq(_zone_span(manager), Vector2(-150, 0), "De profil, elle voit devant elle")
	assert_eq(manager.get_node("ZoneVisuelle").span(), Vector2(-150, 0))


func test_le_point_d_interrogation_montre_qu_elle_a_entendu() -> void:
	var manager := _add_manager()
	var question: Label = manager.get_node("Question")
	assert_false(question.visible, "Rien a son poste")
	manager.hear(150.0)
	assert_true(question.visible, "Elle a entendu quelque chose")
	assert_eq(question.text, "?")
	manager._physics_process(1.0)
	assert_true(question.visible, "Il reste pendant qu'elle cherche")
	manager._physics_process(HrDuty.SEARCH_TIME)
	assert_false(question.visible, "Il disparait quand elle rentre")


func test_en_cherchant_elle_regarde_d_un_cote_puis_de_l_autre() -> void:
	var manager := _add_manager()
	manager.hear(150.0)
	manager._physics_process(1.0)
	assert_eq(manager.get_node("Visuel").animation, ManagerLook.IDLE, "Elle cherche sur place, de profil")
	assert_eq(_zone_span(manager), Vector2(0, 150), "D'abord du cote ou elle allait")
	manager._physics_process(HrDuty.LOOK_PERIOD)
	assert_eq(_zone_span(manager), Vector2(-150, 0), "Puis de l'autre")


func test_revenue_a_son_poste_elle_se_remet_de_face() -> void:
	var manager := _add_manager()
	manager.hear(150.0)
	manager._physics_process(1.0)
	manager._physics_process(HrDuty.SEARCH_TIME)
	manager._physics_process(1.0)
	assert_eq(manager.position.x, 0.0)
	assert_true(manager.is_front())
	assert_eq(_zone_span(manager), Vector2(-100, 100))


func test_deux_rh_n_ont_pas_la_meme_zone() -> void:
	var first := _add_manager()
	var second := _add_manager()
	first.hear(300.0)
	first._physics_process(0.1)
	assert_eq(_zone_span(second), Vector2(-100, 100), "Changer la zone de l'une ne change pas celle de l'autre")


func test_un_corps_dans_sa_bande_est_repere() -> void:
	var manager := _add_manager()
	watch_signals(manager)
	var body := _add_body_at(80.0)
	await wait_physics_frames(5)
	assert_signal_emitted_with_parameters(manager, "body_spotted", [body])


func test_un_corps_hors_de_sa_bande_n_est_pas_repere() -> void:
	var manager := _add_manager()
	watch_signals(manager)
	_add_body_at(140.0)
	await wait_physics_frames(5)
	assert_signal_not_emitted(manager, "body_spotted")


func test_elle_ne_voit_pas_a_travers_une_porte_fermee() -> void:
	var manager := _add_manager()
	var door: Node2D = add_child_autofree(DOOR_STUB.new())
	door.position.x = 40.0
	manager.doors = [door]
	watch_signals(manager)
	_add_body_at(80.0)
	await wait_physics_frames(5)
	assert_signal_not_emitted(manager, "body_spotted", "Une porte fermee la cache")


func test_elle_a_la_taille_du_joueur() -> void:
	var sprite: AnimatedSprite2D = _add_manager().get_node("Visuel")
	assert_eq(sprite.position.y, PlayerLook.FEET_Y)
	assert_almost_eq(sprite.scale.x, PlayerLook.WORLD_SCALE / PlayerLook.TEXTURE_SCALE, 0.001)


func test_elle_fait_des_pas_presses_quand_elle_va_voir() -> void:
	var manager := _add_manager()
	manager.hear(-500.0)
	manager._physics_process(0.1)
	var visual: AnimatedSprite2D = manager.get_node("Visuel")
	visual.frame = 1
	Sfx.played.clear()
	visual.frame = 0
	assert_has(Sfx.played, SoundBank.RUSH_STEP)


func test_elle_ne_voit_pas_a_travers_un_mur() -> void:
	var manager := _add_manager()
	manager.walls = [Vector2(40, 64)]
	watch_signals(manager)
	_add_body_at(85.0)
	await wait_physics_frames(5)
	assert_signal_not_emitted(manager, "body_spotted", "Un mur la cache, a son poste")
	assert_eq(_zone_span(manager), Vector2(-100, 40), "Sa bande s'arrete au mur")


func test_en_allant_voir_elle_ne_voit_pas_a_travers_un_mur() -> void:
	var manager := _add_manager()
	manager.walls = [Vector2(-130, -106)]
	manager.hear(-400.0)
	manager._physics_process(0.5)
	var span := _zone_span(manager)
	assert_almost_eq(span.x, -106.0 - manager.position.x, 0.5, "De profil, sa vue s'arrete au mur")
	assert_almost_eq(manager.get_node("ZoneVisuelle").span().x, span.x, 0.5, "Son cone aussi")
