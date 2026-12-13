extends GutTest

# Musique du jeu : l'ascenseur sur le menu et la pause, le jazz pendant un niveau, la roue funky,
# et le curseur Music (haut-parleur du menu, pause cafe)

const GAME_SCENE_PATH := "res://Game.tscn"


func before_each() -> void:
	SaveData.erase()
	SoundSettings.erase()
	Music.stop_all()


func after_all() -> void:
	SaveData.erase()
	SoundSettings.erase()
	Music.stop_all()
	var music_bus := AudioServer.get_bus_index(Music.BUS)
	AudioServer.set_bus_volume_db(music_bus, 0.0)
	AudioServer.set_bus_mute(music_bus, false)


func _add_game() -> Node:
	var scene: PackedScene = load(GAME_SCENE_PATH)
	var game: Node = add_child_autofree(scene.instantiate())
	game.clock_in_delay = 0.0
	game.story_enabled = false
	return game


func _add_game_playing() -> Node:
	var game := _add_game()
	_button(game, "MenuPrincipal/Boutons/Jouer").pressed.emit()
	return game


func _button(game: Node, path: String) -> Button:
	return game.get_node("Interface/" + path)


func _level(game: Node) -> Node:
	return game.get_node_or_null("Niveau")


func _menu_music(game: Node) -> HSlider:
	return game.get_node("Interface/MenuPrincipal/HautParleur/Musique")


func _pause_music(game: Node) -> HSlider:
	return game.get_node("Interface/Pause/Musique/Volume")


func test_le_menu_joue_l_ascenseur() -> void:
	_add_game()
	assert_eq(Music.current, MusicRules.MENU)


func test_un_niveau_joue_le_jazz_depuis_le_debut() -> void:
	var game := _add_game_playing()
	assert_eq(Music.current, MusicRules.LEVEL)
	var starts := Music.starts(MusicRules.LEVEL)
	_level(game).restart_requested.emit()
	assert_eq(Music.starts(MusicRules.LEVEL), starts + 1, "Un rejeu repart du debut de la musique")


func test_la_pause_joue_l_ascenseur_puis_le_jazz_reprend() -> void:
	var game := _add_game_playing()
	var starts := Music.starts(MusicRules.LEVEL)
	_level(game).pause_requested.emit()
	assert_eq(Music.current, MusicRules.MENU, "La pause cafe joue l'ascenseur")
	assert_true(Music.is_level_paused(), "Le jazz attend la fin de la pause")
	_button(game, "Pause/Boutons/Reprendre").pressed.emit()
	assert_eq(Music.current, MusicRules.LEVEL)
	assert_eq(Music.starts(MusicRules.LEVEL), starts, "Le jazz reprend la ou il en etait")


func test_le_formulaire_des_touches_ouvert_en_pause_garde_l_ascenseur() -> void:
	var game := _add_game_playing()
	_level(game).pause_requested.emit()
	_button(game, "Pause/Boutons/Touches").pressed.emit()
	assert_eq(Music.current, MusicRules.MENU)
	assert_true(Music.is_level_paused())


func test_quitter_le_niveau_par_la_pause_revient_a_l_ascenseur() -> void:
	var game := _add_game_playing()
	_level(game).pause_requested.emit()
	_button(game, "Pause/Boutons/Menu").pressed.emit()
	assert_eq(Music.current, MusicRules.MENU)


func _succeed(game: Node) -> void:
	_level(game).get_node("Player").position = _level(game).get_node("Arrivee").position
	await wait_physics_frames(5)
	Music.advance(MusicRules.end_delay(true))


func test_mission_list_depuis_la_reussite_ramene_l_ascenseur() -> void:
	var game := _add_game_playing()
	await _succeed(game)
	assert_eq(Music.current, MusicRules.SUCCESS, "Le ticket a sa musique")
	_level(game).menu_requested.emit()
	assert_eq(Music.current, MusicRules.MENU)


func test_la_mission_suivante_relance_le_jazz() -> void:
	var game := _add_game_playing()
	await _succeed(game)
	var starts := Music.starts(MusicRules.LEVEL)
	_level(game).next_requested.emit()
	assert_eq(Music.current, MusicRules.LEVEL)
	assert_eq(Music.starts(MusicRules.LEVEL), starts + 1, "Le jazz repart du debut")


func test_la_roue_a_sa_musique_baissee_pendant_le_tirage() -> void:
	var game := _add_game()
	_button(game, "MenuPrincipal/Roue").pressed.emit()
	assert_eq(Music.current, MusicRules.WHEEL)
	var panel: RewardWheelPanel = game.get_node("Interface/MenuPrincipal/RoueGrande")
	panel.busy_changed.emit(true)
	Music.advance(5.0)
	assert_almost_eq(Music.gain_db(MusicRules.WHEEL), MusicRules.WHEEL_BUSY_DB, 0.01, "Le tambour passe devant")
	panel.busy_changed.emit(false)
	Music.advance(5.0)
	assert_almost_eq(Music.gain_db(MusicRules.WHEEL), 0.0, 0.01)
	game._close_wheel()
	assert_eq(Music.current, MusicRules.MENU, "Retour au menu : l'ascenseur")


func test_le_choix_de_mission_garde_l_ascenseur() -> void:
	var game := _add_game()
	var starts := Music.starts(MusicRules.MENU)
	_button(game, "MenuPrincipal/Boutons/Choisir").pressed.emit()
	assert_eq(Music.current, MusicRules.MENU)
	assert_eq(Music.starts(MusicRules.MENU), starts, "L'ascenseur continue sans coupure")


func test_les_curseurs_music_existent_au_volume_par_defaut() -> void:
	var game := _add_game()
	assert_almost_eq(_menu_music(game).value, SoundSettings.DEFAULT_MUSIC_VOLUME, 0.001)
	assert_almost_eq(_pause_music(game).value, SoundSettings.DEFAULT_MUSIC_VOLUME, 0.001)


func test_le_curseur_music_ne_regle_que_la_musique() -> void:
	var game := _add_game()
	var master_db := AudioServer.get_bus_volume_db(0)
	Sfx.played.clear()
	_menu_music(game).value = 0.3
	var music_bus := AudioServer.get_bus_index(Music.BUS)
	assert_almost_eq(AudioServer.get_bus_volume_db(music_bus), linear_to_db(0.3), 0.01, "Le bus Music suit le curseur")
	assert_almost_eq(AudioServer.get_bus_volume_db(0), master_db, 0.01, "Le volume general ne bouge pas")
	assert_almost_eq(_pause_music(game).value, 0.3, 0.001, "Les deux curseurs restent d'accord")
	assert_has(Sfx.played, SoundBank.CLICK)


func test_le_curseur_music_a_zero_coupe_la_musique() -> void:
	var game := _add_game()
	_pause_music(game).value = 0.0
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(Music.BUS)))
	assert_false(AudioServer.is_bus_mute(0), "Les bruitages restent")


func test_le_volume_de_la_musique_est_relu_au_lancement() -> void:
	var game := _add_game()
	_menu_music(game).value = 0.45
	var next_game := _add_game()
	assert_almost_eq(_menu_music(next_game).value, 0.45, 0.001)


func test_les_curseurs_music_sont_sous_le_volume() -> void:
	var game := _add_game()
	var menu_volume: HSlider = game.get_node("Interface/MenuPrincipal/HautParleur/Volume")
	assert_eq(menu_volume.get_node(menu_volume.focus_neighbor_bottom), _menu_music(game), "Bas depuis le volume du menu")
	assert_eq(_menu_music(game).get_node(_menu_music(game).focus_neighbor_top), menu_volume)
	var pause_volume: HSlider = game.get_node("Interface/Pause/Son/Volume")
	assert_eq(pause_volume.get_node(pause_volume.focus_neighbor_bottom), _pause_music(game), "Bas depuis le volume de la pause")
	assert_eq(_pause_music(game).get_node(_pause_music(game).focus_neighbor_top), pause_volume)


func test_le_curseur_music_du_menu_suit_les_boutons() -> void:
	var game := _add_game()
	game._set_menu_enabled(false)
	assert_false(_menu_music(game).editable, "Une boite de dialogue ouverte fige aussi la musique")
	game._set_menu_enabled(true)
	assert_true(_menu_music(game).editable)
