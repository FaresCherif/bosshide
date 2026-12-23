extends GutTest

const FILE := "user://test_key_bindings_unit.cfg"

const R := KeyBindings.Result


func after_each() -> void:
	# Les tests qui appliquent des touches ne doivent pas changer celles des tests suivants
	KeyBindings.new().apply()
	KeyBindings.erase(FILE)


func _keycodes(action: String) -> Array:
	var result := []
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			result.append(event.keycode)
	return result


func test_les_touches_par_defaut_sont_celles_du_projet() -> void:
	for action: String in KeyBindings.ACTIONS:
		var expected := []
		for key: int in KeyBindings.DEFAULTS[action]:
			if key != KEY_NONE:
				expected.append(key)
		assert_eq(_keycodes(action), expected, "Les touches par defaut de %s doivent etre celles de project.godot" % action)


func test_chaque_action_a_un_nom_et_deux_cases() -> void:
	for action: String in KeyBindings.ACTIONS:
		assert_true(InputMap.has_action(action), "%s doit etre une action du projet" % action)
		assert_ne(KeyBindings.NAMES.get(action, ""), "", "%s doit avoir un nom affiche" % action)
		assert_eq(KeyBindings.new().keys(action).size(), KeyBindings.SLOTS)


func test_monter_et_descendre_de_couloir_ont_leurs_touches() -> void:
	assert_true("move_up" in KeyBindings.ACTIONS, "Aller au couloir du fond se remappe")
	assert_true("move_down" in KeyBindings.ACTIONS, "Revenir devant se remappe")
	assert_eq(KeyBindings.DEFAULTS["move_up"], [KEY_UP, KEY_Z])
	assert_eq(KeyBindings.DEFAULTS["move_down"], [KEY_DOWN, KEY_S])
	assert_eq(KeyBindings.NAMES["move_up"], "Step back")
	assert_eq(KeyBindings.NAMES["move_down"], "Step forward")


func test_un_ancien_fichier_sans_les_couloirs_garde_leurs_touches_par_defaut() -> void:
	var config := ConfigFile.new()
	config.set_value(KeyBindings.SECTION, "work", [KEY_SPACE, KEY_NONE])
	config.save(FILE)
	var loaded := KeyBindings.new()
	loaded.load_from(FILE)
	assert_eq(loaded.keys("work"), [KEY_SPACE, KEY_NONE])
	assert_eq(loaded.keys("move_up"), [KEY_UP, KEY_Z])
	assert_eq(loaded.keys("move_down"), [KEY_DOWN, KEY_S])


func test_une_touche_libre_est_assignee() -> void:
	var bindings := KeyBindings.new()
	assert_eq(bindings.assign("grab_key", 0, KEY_G), R.OK)
	assert_eq(bindings.keys("grab_key"), [KEY_G, KEY_NONE])


func test_une_touche_libre_remplit_la_case_secondaire() -> void:
	var bindings := KeyBindings.new()
	assert_eq(bindings.assign("work", 1, KEY_SPACE), R.OK)
	assert_eq(bindings.keys("work"), [KEY_E, KEY_SPACE])


func test_la_meme_touche_ne_change_rien() -> void:
	var bindings := KeyBindings.new()
	assert_eq(bindings.assign("work", 0, KEY_E), R.UNCHANGED)
	assert_eq(bindings.keys("work"), [KEY_E, KEY_NONE])


func test_une_touche_prise_est_echangee_entre_deux_actions() -> void:
	var bindings := KeyBindings.new()
	assert_eq(bindings.holder(KEY_F), {"action": "grab_key", "slot": 0})
	assert_eq(bindings.assign("work", 0, KEY_F), R.SWAPPED)
	assert_eq(bindings.keys("work"), [KEY_F, KEY_NONE], "Travailler prend F")
	assert_eq(bindings.keys("grab_key"), [KEY_E, KEY_NONE], "Prendre la cle recoit l'ancienne touche E")


func test_une_touche_prise_est_echangee_dans_la_meme_action() -> void:
	var bindings := KeyBindings.new()
	assert_eq(bindings.assign("move_left", 0, KEY_Q), R.SWAPPED)
	assert_eq(bindings.keys("move_left"), [KEY_Q, KEY_LEFT])


func test_un_echange_ne_laisse_jamais_une_case_principale_vide() -> void:
	var bindings := KeyBindings.new()
	assert_eq(bindings.assign("work", 1, KEY_F), R.DENIED, "Prendre la cle se retrouverait sans touche")
	assert_eq(bindings.keys("work"), [KEY_E, KEY_NONE], "Rien ne doit changer")
	assert_eq(bindings.keys("grab_key"), [KEY_F, KEY_NONE])
	assert_eq(bindings.assign("work", 1, KEY_E), R.DENIED, "Travailler se retrouverait sans touche principale")


func test_une_touche_secondaire_prise_peut_aller_dans_une_case_vide() -> void:
	var bindings := KeyBindings.new()
	assert_eq(bindings.assign("work", 1, KEY_Q), R.SWAPPED)
	assert_eq(bindings.keys("work"), [KEY_E, KEY_Q])
	assert_eq(bindings.keys("move_left"), [KEY_LEFT, KEY_NONE], "La case secondaire de gauche se vide")


func test_les_touches_reservees_sont_refusees() -> void:
	var bindings := KeyBindings.new()
	for key: int in [KEY_ESCAPE, KEY_BACKSPACE, KEY_DELETE, KEY_0, KEY_5, KEY_9, KEY_KP_0, KEY_KP_9, KEY_NONE]:
		assert_true(KeyBindings.is_reserved(key), "%s doit etre reservee" % OS.get_keycode_string(key))
		assert_eq(bindings.assign("work", 0, key), R.RESERVED)
	assert_eq(bindings.keys("work"), [KEY_E, KEY_NONE], "Une touche reservee ne change rien")


func test_un_chiffre_par_sa_position_est_reserve() -> void:
	# Sur un clavier AZERTY, la touche du 1 donne &, mais le digicode la lit par sa position
	assert_true(KeyBindings.is_reserved(KEY_AMPERSAND, KEY_1), "La touche du 1 doit etre reservee")
	assert_eq(KeyBindings.new().assign("work", 0, KEY_AMPERSAND, KEY_1), R.RESERVED)
	# Verr Num desactive, le 7 du pave numerique donne Debut
	assert_true(KeyBindings.is_reserved(KEY_HOME, KEY_KP_7), "Le 7 du pave numerique doit etre reserve")
	assert_false(KeyBindings.is_reserved(KEY_HOME, KEY_HOME), "La vraie touche Debut reste libre")
	assert_false(KeyBindings.is_reserved(KEY_G, KEY_G))


func test_seule_la_case_secondaire_se_vide() -> void:
	var bindings := KeyBindings.new()
	assert_true(bindings.clear("move_left", 1))
	assert_eq(bindings.keys("move_left"), [KEY_LEFT, KEY_NONE])
	assert_false(bindings.clear("move_left", 0), "La case principale ne doit jamais etre vide")
	assert_eq(bindings.keys("move_left"), [KEY_LEFT, KEY_NONE])


func test_reset_remet_les_touches_par_defaut() -> void:
	var bindings := KeyBindings.new()
	bindings.assign("work", 0, KEY_F)
	bindings.clear("move_right", 1)
	bindings.reset()
	for action: String in KeyBindings.ACTIONS:
		assert_eq(bindings.keys(action), KeyBindings.DEFAULTS[action])


func test_apply_change_les_touches_du_jeu() -> void:
	var bindings := KeyBindings.new()
	bindings.assign("grab_key", 0, KEY_G)
	bindings.assign("restart", 1, KEY_T)
	bindings.apply()
	assert_eq(_keycodes("grab_key"), [KEY_G])
	assert_eq(_keycodes("restart"), [KEY_R, KEY_T])
	var press := InputEventKey.new()
	press.keycode = KEY_G
	press.pressed = true
	assert_true(press.is_action_pressed("grab_key"), "G doit maintenant prendre la cle")


func test_le_libelle_suit_la_touche_du_jeu() -> void:
	assert_eq(KeyBindings.label("grab_key"), "F")
	assert_eq(KeyBindings.label("next_level"), OS.get_keycode_string(KEY_ENTER))
	var bindings := KeyBindings.new()
	bindings.assign("grab_key", 0, KEY_G)
	bindings.apply()
	assert_eq(KeyBindings.label("grab_key"), "G")


func test_format_remplace_les_actions_par_leur_touche() -> void:
	assert_eq(KeyBindings.format("Sit at a desk ({work}). Press {grab_key}."), "Sit at a desk (E). Press F.")
	assert_eq(KeyBindings.format("{restart}: play again - Esc: level select"), "R: play again - Esc: level select")
	assert_eq(KeyBindings.format("No key here"), "No key here")


func test_les_touches_sont_sauvegardees_et_relues() -> void:
	var bindings := KeyBindings.new()
	bindings.assign("grab_key", 0, KEY_G)
	bindings.assign("work", 1, KEY_SPACE)
	bindings.save(FILE)
	var loaded := KeyBindings.new()
	loaded.load_from(FILE)
	for action: String in KeyBindings.ACTIONS:
		assert_eq(loaded.keys(action), bindings.keys(action), "%s doit etre relue" % action)


func test_sans_fichier_les_touches_par_defaut() -> void:
	var loaded := KeyBindings.new()
	loaded.load_from(FILE)
	assert_eq(loaded.keys("work"), [KEY_E, KEY_NONE])


func test_une_valeur_fausse_est_ignoree_une_par_une() -> void:
	var config := ConfigFile.new()
	config.set_value(KeyBindings.SECTION, "grab_key", [KEY_G, KEY_NONE])
	config.set_value(KeyBindings.SECTION, "work", "E")
	config.set_value(KeyBindings.SECTION, "restart", [KEY_ESCAPE, KEY_NONE])
	config.set_value(KeyBindings.SECTION, "move_left", [KEY_NONE, KEY_Q])
	config.set_value(KeyBindings.SECTION, "move_right", [KEY_RIGHT])
	config.save(FILE)
	var loaded := KeyBindings.new()
	loaded.load_from(FILE)
	assert_eq(loaded.keys("grab_key"), [KEY_G, KEY_NONE], "Une valeur juste est relue")
	assert_eq(loaded.keys("work"), [KEY_E, KEY_NONE], "Pas un tableau : touches par defaut")
	assert_eq(loaded.keys("restart"), [KEY_R, KEY_NONE], "Touche reservee : touches par defaut")
	assert_eq(loaded.keys("move_left"), [KEY_LEFT, KEY_Q], "Case principale vide : touches par defaut")
	assert_eq(loaded.keys("move_right"), [KEY_RIGHT, KEY_D], "Mauvaise taille : touches par defaut")


func test_un_fichier_ou_deux_actions_partagent_une_touche_redonne_les_touches_par_defaut() -> void:
	var config := ConfigFile.new()
	config.set_value(KeyBindings.SECTION, "work", [KEY_F, KEY_NONE])
	config.save(FILE)
	var loaded := KeyBindings.new()
	loaded.load_from(FILE)
	for action: String in KeyBindings.ACTIONS:
		assert_eq(loaded.keys(action), KeyBindings.DEFAULTS[action], "F ne doit pas servir a deux actions")


func test_le_volume_et_les_touches_partagent_le_fichier_sans_s_effacer() -> void:
	var bindings := KeyBindings.new()
	bindings.assign("grab_key", 0, KEY_G)
	bindings.save(FILE)
	var sound := SoundSettings.new()
	sound.set_volume(0.3)
	sound.save(FILE)
	bindings.assign("restart", 0, KEY_T)
	bindings.save(FILE)
	var loaded_keys := KeyBindings.new()
	loaded_keys.load_from(FILE)
	var loaded_sound := SoundSettings.new()
	loaded_sound.load_from(FILE)
	assert_eq(loaded_keys.keys("grab_key"), [KEY_G, KEY_NONE], "Sauver le volume ne doit pas effacer les touches")
	assert_eq(loaded_keys.keys("restart"), [KEY_T, KEY_NONE])
	assert_almost_eq(loaded_sound.volume(), 0.3, 0.0001, "Sauver les touches ne doit pas effacer le volume")


func test_siffloter_se_remappe_et_vaut_a_par_defaut() -> void:
	assert_true("whistle" in KeyBindings.ACTIONS, "Siffloter se remappe")
	assert_eq(KeyBindings.DEFAULTS["whistle"], [KEY_A, KEY_NONE])
	assert_eq(KeyBindings.NAMES["whistle"], "Whistle innocently")
