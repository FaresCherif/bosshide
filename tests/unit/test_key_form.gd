extends GutTest

# Formulaire RH des touches : affichage et saisie seulement, les regles sont dans KeyBindings

const SCENE_PATH := "res://ui/key_form.tscn"

var _bindings: KeyBindings


func before_each() -> void:
	_bindings = KeyBindings.new()


func after_each() -> void:
	KeyBindings.new().apply()
	KeyBindings.erase()


func _add_form() -> KeyForm:
	var form: KeyForm = add_child_autofree(load(SCENE_PATH).instantiate())
	form.setup(_bindings)
	form.open()
	return form


func _key(keycode: int, physical: int = KEY_NONE) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = physical if physical != KEY_NONE else keycode
	event.pressed = true
	return event


func _press_slot(form: KeyForm, action: String, slot: int, keycode: int, physical: int = KEY_NONE) -> void:
	form.slot_button(action, slot).pressed.emit()
	form._input(_key(keycode, physical))


func test_la_scene_s_instancie() -> void:
	var form := _add_form()
	assert_true(form is KeyForm, "Le formulaire doit utiliser son script")
	assert_true(form.visible)
	assert_string_contains(form.get_node("Titre").text.to_lower(), "keyboard", "Le titre parle du clavier")


func test_une_ligne_par_action_avec_deux_touches() -> void:
	var form := _add_form()
	for action: String in KeyBindings.ACTIONS:
		assert_eq(form.get_node("Lignes/%s/Nom" % action).text, KeyBindings.NAMES[action])
		for slot in KeyBindings.SLOTS:
			assert_not_null(form.slot_button(action, slot), "%s doit avoir la case %d" % [action, slot])
	assert_eq(form.slot_button("work", 0).text, "E")
	assert_eq(form.slot_button("work", 1).text, KeyForm.EMPTY_TEXT, "Une case vide l'affiche")
	assert_eq(form.slot_button("move_left", 0).text, OS.get_keycode_string(KEY_LEFT))


func test_une_case_cliquee_attend_une_touche() -> void:
	var form := _add_form()
	form.slot_button("grab_key", 0).pressed.emit()
	assert_true(form.is_listening())
	assert_eq(form.slot_button("grab_key", 0).text, KeyForm.LISTEN_TEXT)


func test_la_touche_pressee_est_assignee_appliquee_et_sauvegardee() -> void:
	var form := _add_form()
	watch_signals(form)
	_press_slot(form, "grab_key", 0, KEY_G)
	assert_false(form.is_listening(), "Une fois la touche choisie, la case n'ecoute plus")
	assert_eq(_bindings.keys("grab_key"), [KEY_G, KEY_NONE])
	assert_eq(form.slot_button("grab_key", 0).text, "G")
	assert_eq(KeyBindings.label("grab_key"), "G", "Le jeu doit utiliser la nouvelle touche tout de suite")
	assert_signal_emitted(form, "bindings_changed")
	var saved := KeyBindings.new()
	saved.load_from()
	assert_eq(saved.keys("grab_key"), [KEY_G, KEY_NONE], "La touche doit etre sauvegardee")


func test_un_echange_est_annonce() -> void:
	var form := _add_form()
	_press_slot(form, "work", 0, KEY_F)
	assert_eq(form.slot_button("grab_key", 0).text, "E", "L'autre action affiche la touche recue")
	assert_eq(form.get_node("Note").text, KeyForm.NOTE_SWAPPED % KeyBindings.NAMES["grab_key"])


func test_une_touche_reservee_est_refusee_et_la_case_ecoute_encore() -> void:
	var form := _add_form()
	watch_signals(form)
	_press_slot(form, "work", 0, KEY_AMPERSAND, KEY_1)
	assert_eq(_bindings.keys("work"), [KEY_E, KEY_NONE])
	assert_eq(form.get_node("Note").text, KeyForm.NOTE_RESERVED)
	assert_true(form.is_listening(), "Le joueur peut essayer une autre touche")
	assert_signal_not_emitted(form, "bindings_changed")
	assert_eq(Sfx.played.back(), SoundBank.CODE_WRONG, "Un refus fait le buzzer")


func test_un_refus_est_annonce() -> void:
	var form := _add_form()
	_press_slot(form, "work", 1, KEY_F)
	assert_eq(form.get_node("Note").text, KeyForm.NOTE_DENIED % KeyBindings.NAMES["grab_key"])
	assert_eq(_bindings.keys("grab_key"), [KEY_F, KEY_NONE])


func test_echap_annule_l_ecoute_sans_fermer() -> void:
	var form := _add_form()
	watch_signals(form)
	_press_slot(form, "work", 0, KEY_ESCAPE)
	assert_false(form.is_listening())
	assert_eq(_bindings.keys("work"), [KEY_E, KEY_NONE])
	assert_eq(form.slot_button("work", 0).text, "E")
	assert_signal_not_emitted(form, "closed", "Echap pendant l'ecoute ne ferme pas le formulaire")


func test_suppr_vide_la_case_secondaire_seulement() -> void:
	var form := _add_form()
	_press_slot(form, "move_left", 1, KEY_DELETE)
	assert_eq(_bindings.keys("move_left"), [KEY_LEFT, KEY_NONE])
	assert_eq(form.slot_button("move_left", 1).text, KeyForm.EMPTY_TEXT)
	_press_slot(form, "move_left", 0, KEY_DELETE)
	assert_eq(_bindings.keys("move_left"), [KEY_LEFT, KEY_NONE], "La case principale ne se vide pas")
	assert_eq(form.get_node("Note").text, KeyForm.NOTE_DENIED % KeyBindings.NAMES["move_left"])


func test_reset_remet_les_touches_par_defaut() -> void:
	var form := _add_form()
	_press_slot(form, "grab_key", 0, KEY_G)
	watch_signals(form)
	form.get_node("Boutons/Reset").pressed.emit()
	assert_eq(_bindings.keys("grab_key"), [KEY_F, KEY_NONE])
	assert_eq(form.slot_button("grab_key", 0).text, "F")
	assert_eq(KeyBindings.label("grab_key"), "F")
	assert_signal_emitted(form, "bindings_changed")


func test_submit_ferme_le_formulaire() -> void:
	var form := _add_form()
	watch_signals(form)
	form.get_node("Boutons/Envoyer").pressed.emit()
	assert_signal_emitted(form, "closed")


func test_hors_ecoute_les_touches_passent() -> void:
	var form := _add_form()
	var event := _key(KEY_G)
	form._input(event)
	assert_eq(_bindings.keys("grab_key"), [KEY_F, KEY_NONE], "Sans case qui ecoute, une touche ne change rien")


func test_le_formulaire_tient_dans_l_ecran_du_jeu() -> void:
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = Vector2i(1152, 648)
	var form: KeyForm = load(SCENE_PATH).instantiate()
	viewport.add_child(form)
	form.setup(_bindings)
	form.open()
	await wait_process_frames(3)
	var screen := Rect2(Vector2.ZERO, Vector2(1152, 648))
	var sheet: Control = form.get_node("Fiche")
	assert_true(screen.encloses(sheet.get_global_rect()), "La fiche doit tenir dans l'ecran")
	for node: Control in [form.get_node("Titre"), form.get_node("Lignes"), form.get_node("Note"), form.get_node("Boutons")]:
		assert_true(sheet.get_global_rect().encloses(node.get_global_rect()), "%s doit rester sur la fiche" % node.name)


func test_les_lignes_des_couloirs_sont_dans_le_formulaire() -> void:
	var form := _add_form()
	assert_eq(form.get_node("Lignes").get_child_count(), KeyBindings.ACTIONS.size(), "Une ligne par action, couloirs compris")
	assert_eq(form.get_node("Lignes/move_up/Nom").text, "Step back")
	assert_eq(form.slot_button("move_up", 0).text, OS.get_keycode_string(KEY_UP))
	assert_eq(form.slot_button("move_down", 1).text, "S")


func test_les_lignes_ne_depassent_pas_leur_cadre() -> void:
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = Vector2i(1152, 648)
	var form: KeyForm = load(SCENE_PATH).instantiate()
	viewport.add_child(form)
	form.setup(_bindings)
	form.open()
	await wait_process_frames(3)
	var rows: VBoxContainer = form.get_node("Lignes")
	var planned := rows.offset_bottom - rows.offset_top
	assert_lte(rows.get_combined_minimum_size().y, planned, "Les 9 lignes tiennent dans la place prevue par la scene")
	assert_lte(rows.get_global_rect().end.y, form.get_node("Note").get_global_rect().position.y, "Les lignes ne passent pas sous la note")
