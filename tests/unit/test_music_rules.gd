extends GutTest

# Regles de la musique : quelle piste sur quel ecran, quand la couche tension monte, son fondu


func test_le_menu_et_ses_ecrans_jouent_l_ascenseur() -> void:
	for screen in ["MENU", "PHOTO", "SHRED", "SELECTOR"]:
		assert_eq(MusicRules.track_for(screen), MusicRules.MENU, "%s doit jouer l'ascenseur" % screen)


func test_la_pause_cafe_joue_l_ascenseur() -> void:
	assert_eq(MusicRules.track_for("PAUSE"), MusicRules.MENU)


func test_les_scenes_et_le_bilan_jouent_l_ascenseur() -> void:
	assert_eq(MusicRules.track_for("STORY"), MusicRules.MENU)
	assert_eq(MusicRules.track_for("END"), MusicRules.MENU)


func test_un_niveau_joue_le_jazz() -> void:
	assert_eq(MusicRules.track_for("LEVEL"), MusicRules.LEVEL)


func test_la_roue_a_sa_musique() -> void:
	assert_eq(MusicRules.track_for("WHEEL"), MusicRules.WHEEL)


func test_le_formulaire_des_touches_garde_la_piste_de_l_ecran_d_ou_il_vient() -> void:
	assert_eq(MusicRules.track_for("KEYS", "MENU"), MusicRules.MENU)
	assert_eq(MusicRules.track_for("KEYS", "PAUSE"), MusicRules.MENU)


func test_un_ecran_inconnu_ne_joue_rien() -> void:
	assert_eq(MusicRules.track_for("CAFETERIA"), MusicRules.NONE)


func test_chaque_piste_a_son_fichier() -> void:
	for track in [MusicRules.MENU, MusicRules.LEVEL, MusicRules.WHEEL, MusicRules.SUCCESS, MusicRules.FAILURE]:
		assert_ne(MusicRules.path(track), "", "La piste %s doit avoir un fichier" % track)
	assert_eq(MusicRules.path(MusicRules.NONE), "")
	assert_ne(MusicRules.TENSION_PATH, MusicRules.path(MusicRules.LEVEL), "La tension est un fichier a part")


func test_la_fin_du_niveau_a_sa_musique() -> void:
	assert_eq(MusicRules.end_track(true), MusicRules.SUCCESS, "Le ticket de reussite a sa musique")
	assert_eq(MusicRules.end_track(false), MusicRules.FAILURE, "L'avertissement RH a la sienne")
	assert_ne(MusicRules.SUCCESS, MusicRules.FAILURE)


func test_la_musique_de_fin_attend_la_fin_du_jingle() -> void:
	var fanfare: AudioStreamWAV = load(SoundBank.path(SoundBank.SUCCESS))
	var busted: AudioStreamWAV = load(SoundBank.path(SoundBank.BUSTED))
	assert_gte(MusicRules.end_delay(true), fanfare.get_length(), "La fanfare joue seule")
	assert_gte(MusicRules.end_delay(false), busted.get_length(), "Le dun dun DUN joue seul")


func test_l_ascenseur_est_plus_doux_sous_les_scenes() -> void:
	assert_lt(MusicRules.gain_db_for("STORY"), 0.0, "Sous les scenes, la musique doit etre plus douce")
	assert_eq(MusicRules.gain_db_for("MENU"), 0.0)
	assert_eq(MusicRules.gain_db_for("END"), 0.0)


func test_rien_ne_fait_monter_la_tension() -> void:
	assert_false(MusicRules.tension_wanted(false, false, false, false))


func test_chaque_declencheur_fait_monter_la_tension() -> void:
	assert_true(MusicRules.tension_wanted(true, false, false, false), "Dans la zone d'un Boss")
	assert_true(MusicRules.tension_wanted(false, true, false, false), "Patrouille ou RH proche")
	assert_true(MusicRules.tension_wanted(false, false, true, false), "Patrouille ou RH attiree")
	assert_true(MusicRules.tension_wanted(false, false, false, true), "Dernieres secondes du chrono")


func test_dans_la_zone_d_un_boss() -> void:
	assert_true(MusicRules.in_zone(0.0, 600.0))
	assert_true(MusicRules.in_zone(-300.0, 600.0), "Au bord de la zone")
	assert_false(MusicRules.in_zone(301.0, 600.0), "Juste a cote, hors de la zone")


func test_un_manager_proche_dans_le_meme_couloir() -> void:
	assert_true(MusicRules.manager_near(0.0, true))
	assert_true(MusicRules.manager_near(MusicRules.NEAR_DISTANCE, true), "A la limite, encore proche")
	assert_true(MusicRules.manager_near(-MusicRules.NEAR_DISTANCE + 1.0, true), "Des deux cotes")
	assert_false(MusicRules.manager_near(MusicRules.NEAR_DISTANCE + 1.0, true), "Trop loin")


func test_un_manager_de_l_autre_couloir_n_est_pas_proche() -> void:
	assert_false(MusicRules.manager_near(10.0, false))


func test_la_tension_monte_en_fondu() -> void:
	var level := MusicRules.step(0.0, true, MusicRules.RISE_TIME / 2.0)
	assert_almost_eq(level, 0.5, 0.001, "A mi-temps de la montee, la tension est a moitie")
	assert_eq(MusicRules.step(level, true, MusicRules.RISE_TIME), 1.0, "Elle ne depasse pas 1")


func test_la_tension_redescend_plus_lentement() -> void:
	assert_gt(MusicRules.FALL_TIME, MusicRules.RISE_TIME)
	var level := MusicRules.step(1.0, false, MusicRules.FALL_TIME / 4.0)
	assert_almost_eq(level, 0.75, 0.001)
	assert_eq(MusicRules.step(level, false, MusicRules.FALL_TIME), 0.0, "Elle ne descend pas sous 0")


func test_le_niveau_de_tension_donne_le_volume_de_la_couche() -> void:
	assert_eq(MusicRules.tension_db(0.0), MusicRules.SILENT_DB, "A zero, la couche est muette")
	assert_almost_eq(MusicRules.tension_db(1.0), 0.0, 0.001, "Au maximum, pleine")
	assert_lt(MusicRules.tension_db(0.3), MusicRules.tension_db(0.7))
