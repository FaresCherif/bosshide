extends GutTest

const SCENE_PATH := "res://manager/patrolling_manager.tscn"
const TIME_TO_TURN_RIGHT := 4.5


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


func test_la_scene_s_instancie() -> void:
	var manager := _add_manager()
	assert_true(manager is Node2D, "Le manager doit etre un Node2D")
	assert_true(manager.get_node_or_null("Zone") is Area2D, "Le manager doit avoir une zone de detection")


func test_le_manager_ne_bloque_pas_le_joueur() -> void:
	assert_false(_add_manager() is PhysicsBody2D, "Le manager ne doit pas bloquer le joueur")


func test_la_zone_fait_150_pixels_de_large() -> void:
	var shape: RectangleShape2D = _add_manager().get_node("Zone/CollisionShape2D").shape
	assert_eq(shape.size.x, 150.0, "La zone doit faire 150 pixels de large")


func test_le_cone_couvre_la_zone_de_detection() -> void:
	var manager := _add_manager()
	var shape: RectangleShape2D = manager.get_node("Zone/CollisionShape2D").shape
	var span: Vector2 = manager.get_node("ZoneVisuelle").span()
	assert_eq(span.y - span.x, shape.size.x, "Le cone doit couvrir la largeur de la zone au sol")
	assert_eq(manager.get_node("ZoneVisuelle").floor_y, PlayerLook.FEET_Y, "Jusqu'a son sol")


func test_le_cone_part_de_ses_yeux_derriere_lui() -> void:
	var manager := _add_manager()
	var cone: VisionCone = manager.get_node("ZoneVisuelle")
	assert_between(cone.apex.y, -64.0, 0.0, "Les yeux sont dans le haut du corps")
	assert_lt(cone.z_index, 0, "Le cone est dessine derriere le manager")


func test_le_manager_demarre_a_sa_limite_droite() -> void:
	var manager := _add_manager()
	assert_eq(manager.position.x, manager.right_limit, "Le manager doit demarrer a sa limite droite")


func test_le_manager_se_deplace() -> void:
	var manager := _add_manager()
	var start: float = manager.position.x
	manager._physics_process(1.0)
	assert_eq(manager.position.x, start - ManagerPatrol.SPEED, "Le manager doit avancer vers la gauche")


func test_en_allant_a_gauche_la_zone_est_a_gauche() -> void:
	var manager := _add_manager()
	var cone: VisionCone = manager.get_node("ZoneVisuelle")
	assert_eq(manager.get_node("Zone/CollisionShape2D").position.x, -75.0, "La zone doit etre devant le manager")
	assert_eq(cone.span(), Vector2(-150, 0), "Le cone doit etre devant le manager")


func test_en_allant_a_droite_la_zone_est_a_droite() -> void:
	var manager := _add_manager()
	var cone: VisionCone = manager.get_node("ZoneVisuelle")
	manager._physics_process(TIME_TO_TURN_RIGHT)
	assert_eq(manager.get_node("Zone/CollisionShape2D").position.x, 75.0, "La zone doit etre devant le manager")
	assert_eq(cone.span(), Vector2(0, 150), "Le cone doit etre devant le manager")


func test_un_corps_devant_le_manager_est_repere() -> void:
	var manager := _add_manager()
	watch_signals(manager)
	var body := _add_body_at(manager.position.x - 75.0)
	await wait_physics_frames(5)
	assert_signal_emitted_with_parameters(manager, "body_spotted", [body])


func test_un_corps_derriere_le_manager_n_est_pas_repere() -> void:
	var manager := _add_manager()
	watch_signals(manager)
	_add_body_at(manager.position.x + 75.0)
	await wait_physics_frames(5)
	assert_signal_not_emitted(manager, "body_spotted", "Le manager ne doit pas voir derriere lui")


func test_attirer_deplace_le_manager_vers_la_cible() -> void:
	var manager := _add_manager()
	manager.attract(manager.left_limit - 100.0)
	manager._physics_process(5.0)
	assert_eq(manager.position.x, manager.left_limit - 100.0, "Le manager doit aller vers la cible")


func test_la_vitesse_reglee_dans_le_niveau_est_utilisee() -> void:
	var scene: PackedScene = load(SCENE_PATH)
	var manager: Node2D = scene.instantiate()
	manager.speed = 220.0
	add_child_autofree(manager)
	var start: float = manager.position.x
	manager._physics_process(1.0)
	assert_eq(manager.position.x, start - 220.0, "Le manager avance a la vitesse reglee")


func test_le_manager_qui_patrouille_marche_vers_la_gauche() -> void:
	var manager := _add_manager()
	manager._physics_process(0.1)
	var sprite: AnimatedSprite2D = manager.get_node("Visuel")
	assert_eq(sprite.animation, ManagerLook.WALK, "Le manager doit marcher")
	assert_true(sprite.is_playing(), "La marche doit etre animee")
	assert_true(sprite.flip_h, "Vers la gauche, le manager doit etre retourne")


func test_le_manager_qui_patrouille_se_retourne_a_droite() -> void:
	var manager := _add_manager()
	manager._physics_process(TIME_TO_TURN_RIGHT)
	assert_false(manager.get_node("Visuel").flip_h, "Vers la droite, le manager ne doit pas etre retourne")


func test_le_manager_attire_attend_immobile_puis_fonce_plus_vite() -> void:
	var manager := _add_manager()
	var sprite: AnimatedSprite2D = manager.get_node("Visuel")
	manager.attract(-1000.0, ManagerPatrol.RUSH_FACTOR)
	manager._physics_process(0.1)
	assert_eq(sprite.speed_scale, ManagerPatrol.RUSH_FACTOR, "Quand il fonce, ses pas vont plus vite")
	manager.attract(manager.position.x, 1.0)
	manager._physics_process(0.1)
	assert_eq(sprite.animation, ManagerLook.IDLE, "En attente, le manager ne marche pas")


func test_le_manager_qui_patrouille_a_la_taille_du_joueur() -> void:
	var sprite: AnimatedSprite2D = _add_manager().get_node("Visuel")
	assert_eq(sprite.position.y, PlayerLook.FEET_Y, "Les pieds du manager doivent etre sur le sol")
	assert_almost_eq(sprite.scale.x, PlayerLook.WORLD_SCALE / PlayerLook.TEXTURE_SCALE, 0.001, "Le manager doit avoir la taille du joueur")


const DOOR_STUB := preload("res://tests/doubles/door_stub.gd")


func _add_door_in_front(manager: Node2D) -> Node2D:
	var door: Node2D = add_child_autofree(DOOR_STUB.new())
	door.position.x = manager.position.x - 40.0
	manager.doors = [door]
	return door


func test_le_patrouilleur_ne_voit_pas_a_travers_une_porte_fermee() -> void:
	var manager := _add_manager()
	_add_door_in_front(manager)
	watch_signals(manager)
	_add_body_at(manager.position.x - 75.0)
	await wait_physics_frames(5)
	assert_signal_not_emitted(manager, "body_spotted", "Une porte fermee cache le joueur au patrouilleur")


func test_le_patrouilleur_voit_par_une_porte_ouverte() -> void:
	var manager := _add_manager()
	_add_door_in_front(manager).open = true
	watch_signals(manager)
	var body := _add_body_at(manager.position.x - 75.0)
	await wait_physics_frames(5)
	assert_signal_emitted_with_parameters(manager, "body_spotted", [body])


func _walk_to_step_frame(manager: Node2D) -> void:
	var visual: AnimatedSprite2D = manager.get_node("Visuel")
	visual.frame = 1
	Sfx.played.clear()
	visual.frame = 0


func test_le_manager_attire_fait_des_pas_presses() -> void:
	var manager := _add_manager()
	manager.attract(manager.position.x - 500.0, ManagerPatrol.RUSH_FACTOR)
	manager._physics_process(0.1)
	_walk_to_step_frame(manager)
	assert_has(Sfx.played, SoundBank.RUSH_STEP, "Le manager attire doit faire entendre ses pas")


func test_le_manager_qui_patrouille_marche_sans_bruit() -> void:
	var manager := _add_manager()
	manager._physics_process(0.1)
	_walk_to_step_frame(manager)
	assert_does_not_have(Sfx.played, SoundBank.RUSH_STEP, "La patrouille normale doit rester silencieuse")


func test_le_manager_qui_attend_au_digicode_ne_fait_pas_de_pas() -> void:
	var manager := _add_manager()
	manager.attract(manager.position.x, 1.0)
	manager._physics_process(0.1)
	_walk_to_step_frame(manager)
	assert_does_not_have(Sfx.played, SoundBank.RUSH_STEP, "Arrete, le manager ne fait pas de pas")


func test_une_patrouille_du_couloir_2_ne_voit_que_ce_couloir() -> void:
	var manager: Node2D = load("res://manager/patrolling_manager.tscn").instantiate()
	manager.lane = LaneRules.Lane.LANE_2
	add_child_autofree(manager)
	assert_eq(manager.get_node("Zone").collision_mask, LaneRules.layers(LaneRules.Lane.LANE_2), "Elle ne voit que le couloir 2")
	assert_eq(manager.z_index, LaneRules.LANE_2_Z_INDEX, "Elle est derriere la cloison basse")
	assert_lt(manager.get_node("Visuel").scale.x, _add_manager().get_node("Visuel").scale.x, "Plus petite, comme le joueur du couloir 2")


# Dans le couloir 2, les murs (de x a x) de sa portion arretent sa vue et son cone
func test_le_patrouilleur_ne_voit_pas_a_travers_un_mur() -> void:
	var manager := _add_manager()
	var wall := Vector2(manager.position.x - 60.0, manager.position.x - 36.0)
	manager.walls = [wall]
	watch_signals(manager)
	_add_body_at(manager.position.x - 100.0)
	await wait_physics_frames(5)
	assert_signal_not_emitted(manager, "body_spotted", "Un mur cache le joueur au patrouilleur")
	var cone: VisionCone = manager.get_node("ZoneVisuelle")
	# Il a avance pendant ces images : la vue s'arrete a la face du mur tournee vers lui
	var reach := manager.position.x - wall.y
	assert_almost_eq(cone.left_x, -reach, 0.5, "Le cone s'arrete au mur")
	var shape: RectangleShape2D = manager.get_node("Zone/CollisionShape2D").shape
	assert_almost_eq(shape.size.x, reach, 0.5, "La zone aussi")
	assert_eq(_add_manager().get_node("Zone/CollisionShape2D").shape.size.x, 150.0, "Une autre patrouille garde toute sa vue")
