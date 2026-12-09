extends GutTest

const PLAYER_SCENE_PATH := "res://player/player.tscn"


func _instantiate_player() -> Node:
	var scene: PackedScene = load(PLAYER_SCENE_PATH)
	return autofree(scene.instantiate())


func test_player_est_un_character_body() -> void:
	assert_true(_instantiate_player() is CharacterBody2D, "Le joueur doit etre un CharacterBody2D")


func test_player_a_une_camera() -> void:
	var cameras := _instantiate_player().find_children("*", "Camera2D")
	assert_eq(cameras.size(), 1, "Le joueur doit porter une camera qui le suit")


func test_player_a_une_collision() -> void:
	var shapes := _instantiate_player().find_children("*", "CollisionShape2D")
	assert_eq(shapes.size(), 1, "Le joueur doit avoir une forme de collision")


func test_player_a_un_personnage_visible() -> void:
	var sprites := _instantiate_player().find_children("*", "AnimatedSprite2D")
	assert_eq(sprites.size(), 1, "Le joueur doit etre affiche par un personnage anime")


func _add_player() -> Node:
	var scene: PackedScene = load(PLAYER_SCENE_PATH)
	return add_child_autofree(scene.instantiate())


func _pressed(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _animation(player: Node) -> String:
	return player.get_node("Visuel").animation


func test_au_repos_le_joueur_attend_de_profil() -> void:
	var player := _add_player()
	assert_eq(_animation(player), PlayerLook.IDLE, "Le joueur doit attendre de profil")


func test_au_travail_le_joueur_est_de_dos() -> void:
	var player := _add_player()
	player.press_work(true)
	assert_eq(_animation(player), PlayerLook.WORK, "Le joueur doit se tourner vers son ecran au travail")


func test_apres_le_travail_le_joueur_reprend_sa_pose() -> void:
	var player := _add_player()
	player.press_work(true)
	player.press_work(true)
	assert_eq(_animation(player), PlayerLook.IDLE, "Le joueur doit reprendre sa pose de profil")


func test_le_joueur_marche_et_se_tourne() -> void:
	var player := _add_player()
	Input.action_press("move_left")
	player._physics_process(0.016)
	Input.action_release("move_left")
	assert_eq(_animation(player), PlayerLook.WALK, "Le joueur doit marcher en se deplacant")
	assert_true(player.get_node("Visuel").flip_h, "Vers la gauche, le joueur doit etre retourne")
	player._physics_process(0.016)
	assert_eq(_animation(player), PlayerLook.IDLE, "A l'arret, le joueur doit attendre")
	assert_true(player.get_node("Visuel").flip_h, "A l'arret, le joueur doit garder son sens")


func test_l_apparence_suit_la_photo_du_badge() -> void:
	var player := _add_player()
	player.set_look("plant")
	var texture: Texture2D = player.get_node("Visuel").sprite_frames.get_frame_texture(PlayerLook.IDLE, 0)
	assert_eq(texture.resource_path, "res://assets/characters/player/plant/idle.svg", "Le joueur doit prendre l'apparence de la photo du badge")


func test_les_pieds_du_personnage_sont_en_bas_de_la_collision() -> void:
	var player := _add_player()
	var sprite: AnimatedSprite2D = player.get_node("Visuel")
	var shape: RectangleShape2D = player.get_node("CollisionShape2D").shape
	var collision: CollisionShape2D = player.get_node("CollisionShape2D")
	var bottom := collision.position.y + shape.size.y / 2.0
	var feet := sprite.position + (sprite.offset + PlayerLook.FEET) * sprite.scale
	assert_almost_eq(sprite.scale.x, PlayerLook.WORLD_SCALE / PlayerLook.TEXTURE_SCALE, 0.001, "Le personnage doit etre affiche a sa taille dans le niveau")
	assert_almost_eq(feet.y, bottom, 0.01, "Les pieds doivent toucher le bas de la collision")
	assert_almost_eq(feet.x, 0.0, 0.01, "Le personnage doit etre centre sur la collision")


func test_une_touche_maintenue_ne_deplace_pas_le_joueur_au_travail() -> void:
	var player := _add_player()
	Input.action_press("move_right")
	player.press_work(true)
	player._physics_process(0.016)
	Input.action_release("move_right")
	assert_eq(player.velocity.x, 0.0, "Le joueur doit rester immobile au travail")
	assert_true(player.is_working(), "Une touche deja maintenue ne doit pas arreter le travail")


func test_un_appui_a_gauche_arrete_le_travail() -> void:
	var player := _add_player()
	player.press_work(true)
	player._unhandled_input(_pressed("move_left"))
	assert_false(player.is_working(), "Un appui a gauche doit arreter le travail")
	assert_eq(_animation(player), PlayerLook.IDLE, "Le joueur doit reprendre sa pose de profil")


func test_un_appui_a_droite_arrete_le_travail() -> void:
	var player := _add_player()
	player.press_work(true)
	player._unhandled_input(_pressed("move_right"))
	assert_false(player.is_working(), "Un appui a droite doit arreter le travail")


func test_au_travail_le_joueur_tape_au_clavier() -> void:
	var player := _add_player()
	player.press_work(true)
	var sprite: AnimatedSprite2D = player.get_node("Visuel")
	assert_eq(sprite.sprite_frames.get_frame_count(PlayerLook.WORK), PlayerLook.WORK_FRAMES, "Le travail doit etre anime")
	assert_true(sprite.is_playing(), "L'animation de travail doit jouer")


# Le bureau (96 de haut, plateau compris) doit arriver au ventre du joueur, pas aux epaules
func test_le_joueur_a_la_taille_d_un_adulte_devant_un_bureau() -> void:
	var player := _add_player()
	var collision: CollisionShape2D = player.get_node("CollisionShape2D")
	var shape: RectangleShape2D = collision.shape
	assert_almost_eq(shape.size.y, PlayerLook.HEIGHT, 0.01, "La collision doit avoir la taille du personnage")
	assert_almost_eq(collision.position.y + shape.size.y / 2.0, PlayerLook.FEET_Y, 0.01, "Les pieds restent sur le sol")
	var desk: Control = load("res://level/home_desk.tscn").instantiate().get_node("Visuel")
	var desk_top := HomeDeskVisual.TOP_Y + desk.offset_top
	var player_top := PlayerLook.FEET_Y - PlayerLook.HEIGHT
	var waist := PlayerLook.FEET_Y - PlayerLook.HEIGHT * 0.3
	desk.free()
	assert_lt(player_top, desk_top - PlayerLook.HEIGHT * 0.4, "La tete et les epaules doivent depasser du bureau")
	assert_gt(desk_top, waist - 20.0, "Le plateau doit arriver vers le ventre")


func test_a_une_armoire_le_joueur_fouille() -> void:
	var player := _add_player()
	player.press_work(true, true)
	var sprite: AnimatedSprite2D = player.get_node("Visuel")
	assert_eq(sprite.animation, PlayerLook.SEARCH, "A une armoire, le joueur doit fouiller")
	assert_eq(sprite.sprite_frames.get_frame_count(PlayerLook.SEARCH), PlayerLook.SEARCH_FRAMES, "La fouille doit etre animee")
	player.press_work(true)
	player.press_work(true)
	assert_eq(sprite.animation, PlayerLook.WORK, "A son bureau, le joueur doit taper au clavier")


func test_chaque_pas_fait_un_bruit_de_moquette() -> void:
	var visual: AnimatedSprite2D = _add_player().get_node("Visuel")
	visual.play(PlayerLook.WALK)
	visual.frame = 1
	Sfx.played.clear()
	visual.frame = 4
	assert_eq(Sfx.played, [SoundBank.STEP] as Array[String], "Le pied qui touche le sol doit faire un bruit de pas")


func test_entre_deux_pas_pas_de_bruit() -> void:
	var visual: AnimatedSprite2D = _add_player().get_node("Visuel")
	visual.play(PlayerLook.WALK)
	Sfx.played.clear()
	visual.frame = 2
	assert_eq(Sfx.played.size(), 0, "Entre deux pas, aucun bruit")


func test_le_premier_pas_sonne_des_qu_on_se_met_a_marcher() -> void:
	var player := _add_player()
	await wait_physics_frames(2)
	Sfx.played.clear()
	Input.action_press("move_right")
	await wait_physics_frames(1)
	Input.action_release("move_right")
	assert_eq(Sfx.played.count(SoundBank.STEP), 1, "Le premier pas doit sonner tout de suite, une seule fois")
	assert_eq(player.get_node("Visuel").animation, PlayerLook.WALK)


func test_le_joueur_commence_devant() -> void:
	var player := _add_player()
	assert_eq(player.lane(), LaneRules.Lane.LANE_1)
	assert_eq(player.collision_layer, LaneRules.layers(LaneRules.Lane.LANE_1))


func test_au_fond_le_joueur_change_de_calques_et_de_dessin() -> void:
	var player := _add_player()
	var visual: AnimatedSprite2D = player.get_node("Visuel")
	var front_position := visual.position
	var front_scale := visual.scale
	player.set_lane(LaneRules.Lane.LANE_2, false)
	assert_eq(player.lane(), LaneRules.Lane.LANE_2)
	assert_eq(player.collision_layer, LaneRules.layers(LaneRules.Lane.LANE_2), "Les zones de devant ne le voient plus")
	assert_eq(player.collision_mask, LaneRules.mask(LaneRules.Lane.LANE_2), "Murs, portes et bouts du couloir le bloquent")
	assert_eq(player.position.y, LaneRules.LANE_2_Y, "Le corps monte vraiment dans le couloir 2 : la camera le suit")
	assert_eq(visual.position, front_position, "Le dessin reste pose sur les pieds du corps")
	assert_almost_eq(visual.scale.x, front_scale.x * LaneRules.LANE_2_SCALE, 0.001, "Et rapetisse")
	assert_lt(player.z_index, 0, "Il passe derriere la cloison basse")
	player.set_lane(LaneRules.Lane.LANE_1, false)
	assert_eq(player.position.y, 0.0, "Revenu devant, le corps redescend au sol du couloir 1")
	assert_eq(visual.position, front_position, "Revenu devant, il retrouve son dessin")
	assert_eq(visual.scale, front_scale)
	assert_eq(player.z_index, 0)
	assert_eq(player.collision_layer, LaneRules.layers(LaneRules.Lane.LANE_1))


func test_pendant_le_changement_de_couloir_le_joueur_ne_marche_pas() -> void:
	var player := _add_player()
	player.set_lane(LaneRules.Lane.LANE_2)
	assert_true(player.is_switching())
	Input.action_press("move_right")
	await wait_physics_frames(3)
	Input.action_release("move_right")
	assert_eq(player.position.x, 0.0, "Pas de marche pendant le passage d'un couloir a l'autre")
	await wait_seconds(LaneRules.SWITCH_DURATION + 0.05)
	assert_false(player.is_switching())
	assert_almost_eq(player.position.y, LaneRules.LANE_2_Y, 0.5, "Le corps a glisse jusqu'au couloir 2")


func test_le_joueur_s_enfonce_de_dos_et_revient_de_face() -> void:
	var player := _add_player()
	var visual: AnimatedSprite2D = player.get_node("Visuel")
	player.set_lane(LaneRules.Lane.LANE_2)
	await wait_physics_frames(2)
	assert_eq(visual.animation, PlayerLook.WALK_BACK, "Vers le couloir 2, il marche de dos")
	await wait_seconds(LaneRules.SWITCH_DURATION + 0.05)
	assert_eq(visual.animation, PlayerLook.IDLE, "Arrive, il reprend sa pose de profil")
	player.set_lane(LaneRules.Lane.LANE_1)
	await wait_physics_frames(2)
	assert_eq(visual.animation, PlayerLook.WALK_FRONT, "Vers le couloir 1, il revient de face")


func test_une_ombre_suit_le_joueur_et_rapetisse_au_fond() -> void:
	var player := _add_player()
	var shadow: ContactShadow = player.get_node("Ombre")
	assert_eq(shadow.position.y, PlayerLook.FEET_Y, "L'ombre est sous les pieds")
	assert_eq(player.get_child(0), shadow, "Dessinee derriere le joueur")
	var front_size := shadow.size
	player.set_lane(LaneRules.Lane.LANE_2, false)
	assert_almost_eq(shadow.size.x, front_size.x * LaneRules.LANE_2_SCALE, 0.001, "Plus petite au fond")
	player.set_lane(LaneRules.Lane.LANE_1, false)
	assert_almost_eq(shadow.size.x, front_size.x, 0.001)


# Au fond, le dessin du joueur suit la parallaxe du couloir 2 ; devant, jamais de decalage
func test_au_fond_le_dessin_du_joueur_suit_la_parallaxe() -> void:
	var player := _add_player()
	var visual: AnimatedSprite2D = player.get_node("Visuel")
	var shadow: Node2D = player.get_node("Ombre")
	player.set_view_x(300.0)
	assert_eq(visual.position.x, 0.0, "Au couloir 1, aucun decalage")
	player.set_lane(LaneRules.Lane.LANE_2, false)
	player.set_view_x(300.0)
	var expected := DepthRules.offset(player.global_position.x, 300.0, DepthRules.LANE_2_PARALLAX)
	assert_almost_eq(visual.position.x, expected, 0.001, "Au fond, dessine vers le centre de l'ecran")
	assert_almost_eq(shadow.position.x, expected, 0.001, "L'ombre suit")
	assert_almost_eq(player.visual_offset(), expected, 0.001)
	player.set_lane(LaneRules.Lane.LANE_1, false)
	assert_eq(visual.position.x, 0.0, "Revenu devant, plus de decalage")
