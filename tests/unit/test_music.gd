extends GutTest

# Autoload Music : pistes, fondus, pause du niveau sous l'ascenseur, couche tension


func before_each() -> void:
	Music.stop_all()


func after_all() -> void:
	Music.stop_all()


func test_le_bus_de_la_musique_existe_et_va_vers_master() -> void:
	var index := AudioServer.get_bus_index(Music.BUS)
	assert_ne(index, -1, "Le bus Music doit exister")
	assert_eq(AudioServer.get_bus_send(index), &"Master")


func test_les_lecteurs_jouent_sur_le_bus_de_la_musique() -> void:
	for track: String in Music.TRACKS:
		assert_eq(Music.player(track).bus, Music.BUS)
	assert_eq(Music.tension_player().bus, Music.BUS)


func test_rien_ne_joue_au_depart() -> void:
	assert_eq(Music.current, MusicRules.NONE)
	assert_false(Music.is_playing(MusicRules.MENU))


func test_jouer_une_piste_la_rend_courante() -> void:
	Music.play(MusicRules.MENU)
	assert_eq(Music.current, MusicRules.MENU)
	assert_true(Music.is_playing(MusicRules.MENU))
	assert_eq(Music.player(MusicRules.MENU).stream.resource_path, MusicRules.path(MusicRules.MENU))


func test_la_piste_monte_en_fondu() -> void:
	Music.play(MusicRules.MENU)
	assert_eq(Music.fade(MusicRules.MENU), 0.0, "Elle part du silence")
	Music.advance(Music.CROSSFADE / 2.0)
	assert_almost_eq(Music.fade(MusicRules.MENU), 0.5, 0.01)
	Music.advance(Music.CROSSFADE)
	assert_eq(Music.fade(MusicRules.MENU), 1.0)


func test_changer_de_piste_eteint_l_ancienne_en_fondu() -> void:
	Music.play(MusicRules.MENU)
	Music.advance(Music.CROSSFADE)
	Music.play(MusicRules.WHEEL)
	Music.advance(Music.CROSSFADE / 2.0)
	assert_true(Music.is_playing(MusicRules.MENU), "Pendant le fondu, l'ancienne joue encore")
	Music.advance(Music.CROSSFADE)
	assert_false(Music.is_playing(MusicRules.MENU), "Une fois eteinte, elle s'arrete")
	assert_eq(Music.current, MusicRules.WHEEL)


func test_relancer_la_meme_piste_ne_la_redemarre_pas() -> void:
	Music.play(MusicRules.MENU)
	Music.advance(Music.CROSSFADE)
	var starts := Music.starts(MusicRules.MENU)
	Music.play(MusicRules.MENU)
	assert_eq(Music.starts(MusicRules.MENU), starts, "Le menu et la selection s'enchainent sans coupure")
	assert_eq(Music.fade(MusicRules.MENU), 1.0)


func test_le_gain_d_un_ecran_s_applique_a_la_piste() -> void:
	Music.play(MusicRules.MENU, MusicRules.STORY_DB)
	Music.advance(5.0)
	assert_almost_eq(Music.gain_db(MusicRules.MENU), MusicRules.STORY_DB, 0.01)
	Music.play(MusicRules.MENU)
	Music.advance(5.0)
	assert_almost_eq(Music.gain_db(MusicRules.MENU), 0.0, 0.01, "Le bilan remonte la musique")


func test_un_niveau_repart_du_debut_avec_sa_couche_tension() -> void:
	Music.start_level()
	assert_eq(Music.current, MusicRules.LEVEL)
	assert_true(Music.is_playing(MusicRules.LEVEL))
	assert_eq(Music.tension_player().stream.resource_path, MusicRules.TENSION_PATH)
	assert_eq(Music.tension, 0.0)
	var starts := Music.starts(MusicRules.LEVEL)
	Music.start_level()
	assert_eq(Music.starts(MusicRules.LEVEL), starts + 1, "Un rejeu repart du debut")


func test_la_pause_met_le_niveau_en_pause_sous_l_ascenseur() -> void:
	Music.start_level()
	Music.advance(1.0)
	Music.play(MusicRules.MENU)
	assert_true(Music.is_level_paused(), "La musique du niveau attend la fin de la pause")
	assert_eq(Music.current, MusicRules.MENU)
	var starts := Music.starts(MusicRules.LEVEL)
	Music.play(MusicRules.LEVEL)
	assert_false(Music.is_level_paused())
	assert_eq(Music.starts(MusicRules.LEVEL), starts, "Elle reprend la ou elle en etait")
	assert_eq(Music.current, MusicRules.LEVEL)


func test_la_fin_du_niveau_eteint_la_musique_en_fondu() -> void:
	Music.start_level()
	Music.advance(Music.CROSSFADE)
	Music.end_level()
	assert_eq(Music.current, MusicRules.NONE)
	Music.advance(Music.END_FADE / 2.0)
	assert_true(Music.is_playing(MusicRules.LEVEL), "Le fondu dure un instant")
	Music.advance(Music.END_FADE)
	assert_false(Music.is_playing(MusicRules.LEVEL))


func test_la_musique_de_fin_entre_apres_le_jingle() -> void:
	Music.start_level()
	Music.advance(Music.CROSSFADE)
	Music.end_level(MusicRules.SUCCESS, 1.0)
	assert_eq(Music.queued(), MusicRules.SUCCESS)
	Music.advance(0.5)
	assert_eq(Music.current, MusicRules.NONE, "Pendant le jingle, rien d'autre")
	assert_false(Music.is_playing(MusicRules.SUCCESS))
	Music.advance(0.6)
	assert_eq(Music.current, MusicRules.SUCCESS, "Apres le jingle, la musique de fin")
	assert_true(Music.is_playing(MusicRules.SUCCESS))
	assert_eq(Music.queued(), MusicRules.NONE)
	Music.advance(Music.CROSSFADE)
	assert_eq(Music.fade(MusicRules.SUCCESS), 1.0, "Elle monte en fondu")


func test_quitter_l_ecran_de_fin_pendant_le_jingle_annule_la_musique_de_fin() -> void:
	Music.start_level()
	Music.end_level(MusicRules.FAILURE, 1.0)
	Music.start_level()
	Music.advance(2.0)
	assert_eq(Music.current, MusicRules.LEVEL, "Un rejeu pendant le jingle garde le jazz")
	assert_false(Music.is_playing(MusicRules.FAILURE))
	Music.end_level(MusicRules.FAILURE, 1.0)
	Music.play(MusicRules.MENU)
	Music.advance(2.0)
	assert_eq(Music.current, MusicRules.MENU, "Mission list pendant le jingle garde l'ascenseur")
	assert_false(Music.is_playing(MusicRules.FAILURE))


func test_le_niveau_suivant_eteint_la_musique_de_fin() -> void:
	Music.start_level()
	Music.end_level(MusicRules.SUCCESS, 0.0)
	assert_eq(Music.current, MusicRules.SUCCESS, "Sans delai, elle entre tout de suite")
	Music.advance(Music.CROSSFADE)
	Music.start_level()
	Music.advance(Music.CROSSFADE)
	assert_false(Music.is_playing(MusicRules.SUCCESS))
	assert_eq(Music.current, MusicRules.LEVEL)


func test_la_tension_monte_et_redescend() -> void:
	Music.start_level()
	Music.set_tension(true)
	Music.advance(MusicRules.RISE_TIME)
	assert_eq(Music.tension, 1.0)
	Music.set_tension(false)
	Music.advance(MusicRules.FALL_TIME)
	assert_eq(Music.tension, 0.0)


func test_la_couche_tension_suit_son_niveau() -> void:
	Music.start_level()
	Music.advance(Music.CROSSFADE)
	assert_lt(Music.tension_player().volume_db, -60.0, "Sans tension, la couche est muette")
	Music.set_tension(true)
	Music.advance(MusicRules.RISE_TIME)
	assert_almost_eq(Music.tension_player().volume_db, Music.player(MusicRules.LEVEL).volume_db, 0.01, "Pleine, elle a le volume du niveau")


func test_la_fin_du_niveau_remet_la_tension_a_zero() -> void:
	Music.start_level()
	Music.set_tension(true)
	Music.advance(MusicRules.RISE_TIME)
	Music.end_level()
	Music.start_level()
	assert_eq(Music.tension, 0.0)


func test_tout_arreter() -> void:
	Music.play(MusicRules.MENU)
	Music.start_level()
	Music.stop_all()
	assert_eq(Music.current, MusicRules.NONE)
	for track: String in Music.TRACKS:
		assert_false(Music.is_playing(track))
	assert_eq(Music.queued(), MusicRules.NONE)


# Le jeu etait muet sur itch.io : AudioServer.add_bus() met le bus au mauvais endroit dans un navigateur
func test_le_bus_music_est_ajoute_apres_master_meme_sur_le_web() -> void:
	assert_eq(AudioServer.get_bus_name(0), "Master")
	var index := AudioServer.get_bus_index(Music.BUS)
	assert_gt(index, 0)
	assert_eq(AudioServer.get_bus_send(index), &"Master")
	var code := ""
	for line in FileAccess.get_file_as_string("res://audio/music.gd").split("\n"):
		if not line.strip_edges().begins_with("#"):
			code += line + "\n"
	assert_false(code.contains("add_bus("), "bus_count += 1 donne le bon ordre dans un navigateur, pas add_bus()")
	assert_string_contains(code, "AudioServer.bus_count += 1")
