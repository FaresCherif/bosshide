extends GutTest

# Scene de test du sifflement et de la RH : lancee a la main avec F6, hors de Game.LEVELS.
# Sert aussi a verifier le sifflement dans un niveau (level.gd).
const SCENE_PATH := "res://levels/test_sifflet.tscn"
const DOOR_STUB := preload("res://tests/doubles/door_stub.gd")
const HR_SCRIPT := preload("res://manager/hr_manager.gd")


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


func _move_player(level: Node, x: float) -> void:
	level.get_node("Player").position.x = x
	await wait_physics_frames(3)


func _hr(level: Node) -> Node2D:
	return level.get_node("ManagerRH")


func test_la_scene_a_le_minimum_pour_un_niveau() -> void:
	var level: Node = autofree(load(SCENE_PATH).instantiate())
	for name in ["Player", "ManagerRH", "Bureaux/Bureau1", "Affiche", "Arrivee", "Interface"]:
		assert_not_null(level.get_node_or_null(name), "La scene doit contenir " + name)
	assert_false(Game.LEVELS.has(SCENE_PATH), "La scene de test ne doit pas etre dans le jeu")


func test_le_joueur_demarre_a_portee_de_sifflet_avec_une_armoire_derriere_lui() -> void:
	var level: Node = await _add_level()
	var player_x: float = level.get_node("Player").position.x
	var hr_x: float = _hr(level).position.x
	var desk_x: float = level.get_node("Bureaux/Bureau1").position.x
	assert_lte(absf(hr_x - player_x), Whistle.RADIUS, "La RH entend le joueur depuis le depart")
	assert_gt(absf(hr_x - player_x), HR_SCRIPT.ZONE_WIDTH / 2.0 + 50.0, "Le joueur n'est pas dans sa zone au depart")
	assert_between(player_x - desk_x, 60.0, 150.0, "Une armoire juste derriere lui pour se cacher apres avoir siffle")
	var camera_left: float = player_x - 768.0 / 2.0
	assert_lt(hr_x, maxf(camera_left, -580.0) + 768.0 - 60.0, "La RH est a l'ecran des le depart")
	var others := level.find_children("*", "", true, false).filter(func(n: Node) -> bool:
		return n.is_in_group("managers") and not n.is_in_group("hr_managers"))
	assert_eq(others.size(), 0, "Pas d'autre manager")


func test_l_affiche_nomme_la_touche_du_sifflet() -> void:
	var level: Node = await _add_level()
	assert_string_contains(level.get_node("Affiche").displayed_text(), KeyBindings.label("whistle"))


func test_le_sifflet_du_hud_s_affiche_avec_une_rh() -> void:
	var level: Node = await _add_level()
	var indicator: Label = level.get_node("Interface/IndicateurSifflet")
	assert_true(indicator.visible, "Le niveau a une RH : le sifflet est au HUD")
	assert_string_contains(indicator.text, KeyBindings.label("whistle"), "Il nomme la touche")
	assert_eq(indicator.get_node("Icone").progress, 1.0, "Pret au depart")


func test_siffler_attire_la_rh_vers_le_joueur() -> void:
	var level: Node = await _add_level()
	var player: Node2D = level.get_node("Player")
	_press(level, "whistle")
	assert_true(_hr(level).is_alerted(), "La RH a entendu")
	assert_false(_hr(level).is_front(), "Elle se tourne de profil pour aller voir")
	assert_true(level.get_node("Player/NotesSifflet").is_playing(), "Des notes montent au-dessus du joueur")
	assert_true(level.get_node("OndeSifflet").is_playing(), "Une onde part au sol")
	assert_has(Sfx.played, SoundBank.WHISTLE)
	assert_has(Sfx.played, SoundBank.HR_HEARS)
	await wait_seconds(0.3)
	assert_lt(_hr(level).position.x, 100.0, "Elle marche vers le joueur")
	assert_eq(level.get_node("Interface/IndicateurSifflet/Icone").progress < 1.0, true, "Le sifflet du HUD se recharge")
	assert_true(player.is_busy(), "Le joueur siffle encore : immobile")


func test_le_joueur_est_immobile_une_seconde() -> void:
	var level: Node = await _add_level()
	var player: Node2D = level.get_node("Player")
	_press(level, "whistle")
	var start := player.position.x
	Input.action_press("move_right")
	await wait_seconds(0.5)
	assert_almost_eq(player.position.x, start, 0.5, "Pendant qu'il siffle, il ne bouge pas")
	await wait_seconds(Whistle.FREEZE)
	Input.action_release("move_right")
	assert_false(player.is_busy(), "Apres 1 s, il est libre")
	assert_gt(player.position.x, start, "Il peut de nouveau marcher")


func test_pendant_le_sifflement_on_ne_travaille_pas() -> void:
	var level: Node = await _add_level()
	await _move_player(level, -450.0)
	_press(level, "whistle")
	_press(level, "work")
	assert_false(level.get_node("Player").is_working(), "On finit de siffler avant de travailler")


func test_on_ne_siffle_pas_en_travaillant() -> void:
	var level: Node = await _add_level()
	await _move_player(level, -450.0)
	_press(level, "work")
	assert_true(level.get_node("Player").is_working())
	Sfx.played.clear()
	_press(level, "whistle")
	assert_false(level.get_node("Player/NotesSifflet").is_playing(), "Au travail, on ne siffle pas")
	assert_does_not_have(Sfx.played, SoundBank.WHISTLE)
	assert_eq(level.get_node("Interface/IndicateurSifflet/Icone").progress, 1.0, "Le sifflet reste pret")


func test_il_faut_attendre_5_secondes_entre_deux_sifflements() -> void:
	var level: Node = await _add_level()
	_press(level, "whistle")
	await wait_seconds(Whistle.FREEZE + 0.1)
	Sfx.played.clear()
	_press(level, "whistle")
	assert_does_not_have(Sfx.played, SoundBank.WHISTLE, "Le sifflet n'est pas encore recharge")


func test_trop_loin_la_rh_n_entend_rien() -> void:
	var level: Node = await _add_level()
	await _move_player(level, _hr(level).position.x - Whistle.RADIUS - 50.0)
	_press(level, "whistle")
	assert_false(_hr(level).is_alerted(), "Hors du rayon, elle reste a son poste")


func test_une_porte_fermee_arrete_le_sifflement() -> void:
	var level: Node = await _add_level()
	var door: Node2D = add_child_autofree(DOOR_STUB.new())
	door.position.x = -100.0
	level._doors.append(door)
	_press(level, "whistle")
	assert_false(_hr(level).is_alerted(), "Derriere une porte fermee, elle n'entend rien")


func test_reperee_par_la_rh_l_avertissement_coche_sa_case() -> void:
	var level: Node = await _add_level()
	await _move_player(level, _hr(level).position.x)
	await wait_physics_frames(3)
	assert_true(level.get_node("Interface/MessageGameOver").visible, "Dans sa bande, la RH repere le joueur")
	assert_string_contains(level.get_node("Interface/MessageGameOver/Formulaire").text, "[X] HR (in person)")
	assert_false(level.get_node("Interface/IndicateurSifflet").visible, "Le sifflet du HUD disparait a la fin du niveau")


func test_cache_a_l_armoire_la_rh_passe_sans_le_voir_puis_rentre() -> void:
	var level: Node = await _add_level()
	var hr := _hr(level)
	var post: float = hr.position.x
	_press(level, "whistle")
	await wait_seconds(Whistle.FREEZE + 0.05)
	await _move_player(level, -450.0)
	_press(level, "work")
	assert_true(level.get_node("Player").is_working())
	# Aller (430 px a 150 px/s), recherche, retour
	await wait_seconds(2.9 + HrDuty.SEARCH_TIME + 2.9)
	assert_false(level.get_node("Interface/MessageGameOver").visible, "Au travail, le joueur n'est pas repere")
	assert_almost_eq(hr.position.x, post, 0.5, "La RH est rentree a son poste")
	assert_true(hr.is_front(), "Et s'est remise de face")
