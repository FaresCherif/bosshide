extends GutTest

const A := InteractionHint.Action


func after_each() -> void:
	# Remet les touches du projet apres les tests qui en changent
	KeyBindings.new().apply()


func _state(overrides: Dictionary) -> Dictionary:
	var state := {
		"can_act": true, "at_keypad": false, "on_post_it": false, "at_door": false,
		"door_open": false, "has_key": false, "on_key": false, "working": false, "on_desk": false,
		"at_closet": false, "has_janitor_keys": false, "on_janitor_keys": false,
	}
	state.merge(overrides, true)
	return state


func test_rien_a_portee() -> void:
	assert_eq(InteractionHint.resolve(_state({})), A.NONE)


func test_le_digicode_passe_avant_tout() -> void:
	assert_eq(InteractionHint.resolve(_state({"at_keypad": true, "on_post_it": true, "on_desk": true})), A.TYPE_CODE)


func test_le_post_it_passe_avant_la_porte_et_le_bureau() -> void:
	assert_eq(InteractionHint.resolve(_state({"on_post_it": true, "on_desk": true})), A.READ_CODE)


func test_la_porte_s_ouvre_avec_la_cle() -> void:
	assert_eq(InteractionHint.resolve(_state({"at_door": true, "has_key": true})), A.OPEN_DOOR)


func test_la_porte_est_verrouillee_sans_la_cle() -> void:
	assert_eq(InteractionHint.resolve(_state({"at_door": true})), A.LOCKED_DOOR)


func test_une_porte_ouverte_n_est_plus_une_interaction() -> void:
	assert_eq(InteractionHint.resolve(_state({"at_door": true, "door_open": true, "has_key": true})), A.NONE)
	assert_eq(InteractionHint.resolve(_state({"at_door": true, "door_open": true})), A.NONE)


# La cle se prend avec F : sur son armoire, E fait fouiller comme ailleurs
func test_e_sur_le_bureau_de_la_cle_fait_travailler() -> void:
	assert_eq(InteractionHint.resolve(_state({"on_key": true, "on_desk": true})), A.WORK)


func test_f_prend_la_cle_a_portee() -> void:
	assert_true(InteractionHint.can_grab_key(_state({"on_key": true, "on_desk": true})), "Sur la cle, F la prend")
	assert_true(InteractionHint.can_grab_key(_state({"on_key": true, "on_desk": true, "working": true})), "Meme en fouillant l'armoire")
	assert_false(InteractionHint.can_grab_key(_state({"on_desk": true})), "Loin de la cle, F ne fait rien")
	assert_false(InteractionHint.can_grab_key(_state({"can_act": false, "on_key": true})), "Rien quand le joueur ne peut pas agir")
	assert_eq(InteractionHint.grab_key_label(), OS.get_keycode_string(KEY_F), "La touche dessinee est F")


func test_le_bureau() -> void:
	assert_eq(InteractionHint.resolve(_state({"on_desk": true})), A.WORK)
	assert_eq(InteractionHint.resolve(_state({"on_desk": true, "working": true})), A.STOP_WORK)


func test_rien_quand_le_joueur_ne_peut_pas_agir() -> void:
	assert_eq(InteractionHint.resolve(_state({"can_act": false, "on_desk": true, "at_keypad": true})), A.NONE)


func test_les_libelles() -> void:
	assert_eq(InteractionHint.label(A.TYPE_CODE), "E: type the code")
	assert_eq(InteractionHint.label(A.READ_CODE), "E: read the post-it")
	assert_eq(InteractionHint.label(A.OPEN_DOOR), "E: open the door")
	assert_eq(InteractionHint.label(A.LOCKED_DOOR), "Locked - find the key")
	assert_eq(InteractionHint.label(A.WORK), "E: pretend to work")
	assert_eq(InteractionHint.label(A.STOP_WORK), "E: stop pretending")
	assert_eq(InteractionHint.label(A.NONE), "")


func test_les_libelles_suivent_les_touches_choisies() -> void:
	var bindings := KeyBindings.new()
	bindings.assign("grab_key", 0, KEY_G)
	bindings.assign("work", 0, KEY_SPACE)
	bindings.apply()
	assert_eq(InteractionHint.grab_key_label(), "G", "La touche dessinee au-dessus de la cle suit grab_key")
	assert_eq(InteractionHint.label(A.WORK), "Space: pretend to work", "Les aides suivent la touche de travail")


func test_le_placard_s_ouvre_avec_le_trousseau() -> void:
	assert_eq(InteractionHint.resolve(_state({"at_closet": true, "has_janitor_keys": true})), A.ENTER_CLOSET)


func test_le_placard_est_ferme_sans_le_trousseau() -> void:
	assert_eq(InteractionHint.resolve(_state({"at_closet": true})), A.LOCKED_CLOSET)
	assert_eq(InteractionHint.resolve(_state({"at_closet": true, "can_act": false, "has_janitor_keys": true})), A.NONE)


func test_un_etat_sans_placard_reste_valable() -> void:
	# Les niveaux sans placard ne remplissent pas ces cles
	var state := {
		"can_act": true, "at_keypad": false, "on_post_it": false, "at_door": false,
		"door_open": false, "has_key": false, "on_key": false, "working": false, "on_desk": true,
	}
	assert_eq(InteractionHint.resolve(state), A.WORK)
	assert_false(InteractionHint.can_grab_key(state))


func test_f_prend_aussi_le_trousseau() -> void:
	assert_true(InteractionHint.can_grab_key(_state({"on_janitor_keys": true})), "Devant le trousseau, F le prend")
	assert_false(InteractionHint.can_grab_key(_state({"on_janitor_keys": true, "can_act": false})))


# Touche E dessinee au-dessus d'une porte : seulement quand E agit sur elle
func test_la_touche_de_la_porte_s_affiche_avec_la_cle() -> void:
	assert_eq(InteractionHint.door_prompt(_state({"at_door": true, "has_key": true})), A.OPEN_DOOR)


func test_la_touche_de_la_porte_s_affiche_au_digicode() -> void:
	assert_eq(InteractionHint.door_prompt(_state({"at_keypad": true})), A.TYPE_CODE)


func test_pas_de_touche_devant_une_porte_verrouillee_ou_ouverte() -> void:
	assert_eq(InteractionHint.door_prompt(_state({"at_door": true})), A.NONE, "Sans la cle, E ne l'ouvre pas")
	assert_eq(InteractionHint.door_prompt(_state({"at_door": true, "has_key": true, "door_open": true})), A.NONE, "Deja ouverte")


func test_pas_de_touche_de_porte_quand_e_fait_autre_chose() -> void:
	assert_eq(InteractionHint.door_prompt(_state({"at_door": true, "has_key": true, "on_post_it": true})), A.NONE, "E lit le post-it")
	assert_eq(InteractionHint.door_prompt(_state({"at_keypad": true, "can_act": false})), A.NONE, "Le joueur ne peut pas agir")
