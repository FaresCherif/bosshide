extends GutTest

# Les bruitages du niveau de test des mecaniques : chaque action joue son son (Sfx.played)

const LEVEL_PATH := "res://levels/test_mecaniques.tscn"
const DOOR_CONTACT_OFFSET := -40.0
const LEFT_SECTOR_OFFSET := Vector2(-200, 0)


func before_each() -> void:
	Sfx.played.clear()


func _add_level(time_limit := 0.0) -> Node:
	var scene: PackedScene = load(LEVEL_PATH)
	var level := scene.instantiate()
	level.time_limit = time_limit
	return add_child_autofree(level)


func _pressed(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _key(keycode: Key, physical := KEY_NONE) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = physical
	event.pressed = true
	return event


func _digit_key(digit: int) -> InputEventKey:
	return _key(KEY_0 + digit, KEY_0 + digit)


# Manager de dos, le joueur sur l'armoire de la cle
func _place_player_on_key_behind_manager(level: Node) -> void:
	level.get_node("Manager")._physics_process(ManagerWatch.FACING_DURATION)
	level.get_node("Player").position = level.get_node("Cle").position
	await wait_physics_frames(5)


func _open_keypad(level: Node) -> void:
	level.get_node("Player").position.x = level.get_node("PorteDigicode").position.x + DOOR_CONTACT_OFFSET
	await wait_physics_frames(5)
	level._unhandled_input(_pressed("work"))


func _start_talk(level: Node) -> void:
	level.get_node("Player").position.x = level.get_node("Collegue").position.x
	await wait_physics_frames(5)


func _answer(level: Node, right: bool) -> void:
	var answer: int = level._quiz.question()["answer"]
	level._unhandled_input(_digit_key((answer if right else (answer + 1) % 3) + 1))


func test_fouiller_une_armoire_ouvre_un_tiroir() -> void:
	var level := _add_level()
	await _place_player_on_key_behind_manager(level)
	level._unhandled_input(_pressed("work"))
	assert_has(Sfx.played, SoundBank.SEARCH_DRAWER, "L'armoire doit faire le bruit du tiroir")


func test_travailler_a_son_bureau_fait_crepiter_le_clavier() -> void:
	var level := _add_level()
	await wait_physics_frames(3)
	level._unhandled_input(_pressed("work"))
	assert_true(level.get_node("Player").is_working(), "Le joueur demarre a son bureau")
	assert_has(Sfx.played, SoundBank.TYPE_KEYS, "Le bureau doit faire crepiter le clavier")


func test_arreter_de_travailler_ne_rejoue_pas_le_son() -> void:
	var level := _add_level()
	await wait_physics_frames(3)
	level._unhandled_input(_pressed("work"))
	Sfx.played.clear()
	level._unhandled_input(_pressed("work"))
	assert_eq(Sfx.played.size(), 0, "Reprendre la marche ne doit pas faire de bruit de travail")


func test_prendre_la_cle_scintille() -> void:
	var level := _add_level()
	await _place_player_on_key_behind_manager(level)
	level._unhandled_input(_pressed("grab_key"))
	assert_has(Sfx.played, SoundBank.KEY_GRAB)


func test_ouvrir_la_porte_des_archives_joue_la_serrure_et_la_lumiere() -> void:
	var level := _add_level()
	await _place_player_on_key_behind_manager(level)
	level._unhandled_input(_pressed("grab_key"))
	var player: CharacterBody2D = level.get_node("Player")
	player.position.x = level.get_node("Porte").position.x + DOOR_CONTACT_OFFSET
	await wait_physics_frames(5)
	Sfx.played.clear()
	level._unhandled_input(_pressed("work"))
	assert_has(Sfx.played, SoundBank.DOOR_UNLOCK, "La serrure doit tourner")
	assert_has(Sfx.played, SoundBank.LIGHTS_ON, "La piece noire doit s'eclairer")


func test_lire_le_post_it_le_decolle() -> void:
	var level := _add_level()
	level.get_node("Player").position.x = level.get_node("PostIt").position.x
	await wait_physics_frames(5)
	level._unhandled_input(_pressed("work"))
	assert_has(Sfx.played, SoundBank.POSTIT_PEEL)


func test_chaque_touche_du_digicode_a_sa_tonalite() -> void:
	var level := _add_level()
	await _open_keypad(level)
	level._unhandled_input(_digit_key(4))
	level._unhandled_input(_key(KEY_BACKSPACE))
	assert_eq(Sfx.played.slice(-2), ["keypad_4", "keypad_back"] as Array[String], "Chiffre puis retour")


func test_le_bon_code_sonne_le_carillon() -> void:
	var level := _add_level()
	await _open_keypad(level)
	for digit in level._door_code.code():
		level._unhandled_input(_digit_key(int(digit)))
	Sfx.played.clear()
	level._unhandled_input(_pressed("ui_accept"))
	assert_has(Sfx.played, SoundBank.CODE_RIGHT)
	assert_has(Sfx.played, SoundBank.LIGHTS_ON, "La porte ouverte eclaire la piece")
	assert_does_not_have(Sfx.played, SoundBank.CODE_WRONG)


func test_un_mauvais_code_sonne_le_buzzer() -> void:
	var level := _add_level()
	await _open_keypad(level)
	var code: String = level._door_code.code()
	var wrong := str((int(code[0]) + 1) % 10) + code.substr(1)
	for digit in wrong:
		level._unhandled_input(_digit_key(int(digit)))
	Sfx.played.clear()
	level._unhandled_input(_pressed("ui_accept"))
	assert_has(Sfx.played, SoundBank.CODE_WRONG)
	assert_does_not_have(Sfx.played, SoundBank.CODE_RIGHT)


func test_la_question_du_collegue_fait_une_bulle() -> void:
	var level := _add_level()
	await _start_talk(level)
	assert_has(Sfx.played, SoundBank.QUIZ_BUBBLE)


func test_la_bonne_reponse_fait_ta_da() -> void:
	var level := _add_level()
	await _start_talk(level)
	_answer(level, true)
	assert_has(Sfx.played, SoundBank.QUIZ_RIGHT)
	assert_does_not_have(Sfx.played, SoundBank.QUIZ_WRONG)


func test_la_mauvaise_reponse_fait_le_trombone_triste() -> void:
	var level := _add_level()
	await _start_talk(level)
	_answer(level, false)
	assert_has(Sfx.played, SoundBank.QUIZ_WRONG)
	assert_does_not_have(Sfx.played, SoundBank.QUIZ_RIGHT)


func test_etre_repere_fait_dun_dun_dun_puis_le_tampon() -> void:
	var level := _add_level()
	level.get_node("Player").position = level.get_node("Manager").position + LEFT_SECTOR_OFFSET
	await wait_physics_frames(5)
	assert_has(Sfx.played, SoundBank.BUSTED)
	assert_eq(Sfx.played.count(SoundBank.BUSTED), 1, "Un seul dun dun DUN")
	await wait_seconds(UiFx.STAMP_DURATION + 0.1)
	assert_has(Sfx.played, SoundBank.STAMP, "Le tampon BUSTED! doit claquer")


func test_l_arrivee_joue_la_fanfare_et_le_papier() -> void:
	var level := _add_level()
	level.get_node("Player").position = level.get_node("Arrivee").position
	await wait_physics_frames(5)
	assert_has(Sfx.played, SoundBank.SUCCESS)
	assert_has(Sfx.played, SoundBank.PAPER_UNROLL)


func test_le_coeur_bat_dans_les_dernieres_secondes() -> void:
	_add_level(LevelScore.TIME_WARNING + 0.05)
	await wait_physics_frames(10)
	assert_has(Sfx.played, SoundBank.HEARTBEAT, "Le coeur doit battre en passant sous dix secondes")


func test_sans_limite_le_coeur_ne_bat_pas() -> void:
	_add_level()
	await wait_physics_frames(10)
	assert_does_not_have(Sfx.played, SoundBank.HEARTBEAT)


func test_le_temps_ecoule_fait_dun_dun_dun() -> void:
	_add_level(0.1)
	await wait_physics_frames(15)
	assert_has(Sfx.played, SoundBank.BUSTED)
