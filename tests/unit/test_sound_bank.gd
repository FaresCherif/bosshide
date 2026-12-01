extends GutTest


func test_chaque_son_a_son_fichier_wav() -> void:
	for id: String in SoundBank.IDS:
		var stream: Resource = load(SoundBank.path(id))
		assert_true(stream is AudioStreamWAV, "Le son %s doit avoir son fichier WAV" % id)


func test_un_son_inconnu_n_a_pas_de_fichier() -> void:
	assert_false(SoundBank.has("inconnu"), "Un son inconnu ne doit pas exister")
	assert_eq(SoundBank.path("inconnu"), "", "Un son inconnu ne doit pas avoir de chemin")


func test_chaque_chiffre_du_digicode_a_sa_tonalite() -> void:
	for digit in 10:
		var id := SoundBank.keypad_sound(str(digit))
		assert_eq(id, "keypad_%d" % digit, "Chaque chiffre doit avoir sa tonalite")
		assert_true(SoundBank.has(id), "La tonalite doit exister")


func test_la_touche_retour_a_sa_tonalite() -> void:
	assert_eq(SoundBank.keypad_sound("back"), "keypad_back")


func test_la_touche_ok_n_a_pas_de_tonalite() -> void:
	assert_eq(SoundBank.keypad_sound("ok"), "", "OK joue le bon ou le mauvais code, pas une tonalite")


func test_fouiller_une_armoire_ouvre_un_tiroir() -> void:
	assert_eq(SoundBank.work_sound(true), SoundBank.SEARCH_DRAWER)


func test_travailler_au_bureau_fait_crepiter_le_clavier() -> void:
	assert_eq(SoundBank.work_sound(false), SoundBank.TYPE_KEYS)
