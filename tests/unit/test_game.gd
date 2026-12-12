extends GutTest

const GAME_SCENE_PATH := "res://Game.tscn"


# Chaque partie demarre sans sauvegarde (le hook GUT la detourne vers un fichier de test)
func before_each() -> void:
	SaveData.erase()
	SoundSettings.erase()


# Les touches changees par un test ne doivent pas suivre les suivants
func after_each() -> void:
	KeyBindings.new().apply()


func after_all() -> void:
	SaveData.erase()
	SoundSettings.erase()
	AudioServer.set_bus_volume_db(0, 0.0)
	AudioServer.set_bus_mute(0, false)


# Clock in demarre le niveau tout de suite : le delai du badge et les scenes animees
# (intro, fin) ont leurs propres tests
func _add_game() -> Node:
	var scene: PackedScene = load(GAME_SCENE_PATH)
	var game: Node = add_child_autofree(scene.instantiate())
	game.clock_in_delay = 0.0
	game.story_enabled = false
	return game


# Appuie sur Play : le jeu demarre sur le menu, sans niveau charge
func _add_game_playing() -> Node:
	var game := _add_game()
	_button(game, "MenuPrincipal/Boutons/Jouer").pressed.emit()
	return game


func _button(game: Node, path: String) -> Button:
	return game.get_node("Interface/" + path)


func _pressed(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _level(game: Node) -> Node:
	return game.get_node_or_null("Niveau")


func test_play_lance_le_premier_niveau() -> void:
	var game := _add_game_playing()
	var level := _level(game)
	assert_not_null(level, "Le jeu doit charger un niveau")
	assert_eq(level.scene_file_path, Game.LEVELS[0], "Le jeu doit commencer au niveau 1")
	assert_eq(game.get_node("Interface/Niveau").text, "Level 1/%d" % Game.LEVELS.size())
	assert_false(game.get_node("Interface/FinDuJeu").visible, "L'ecran de fin doit etre cache")


func test_les_signaux_du_niveau_sont_connectes() -> void:
	var game := _add_game_playing()
	var level := _level(game)
	assert_true(level.succeeded.is_connected(game._on_level_succeeded), "La reussite doit prevenir le jeu")
	assert_true(level.restart_requested.is_connected(game._on_level_restart_requested), "La relance doit prevenir le jeu")
	assert_true(level.next_requested.is_connected(game._on_level_next_requested), "Le niveau suivant doit prevenir le jeu")


func test_le_niveau_suivant_est_charge() -> void:
	var game := _add_game_playing()
	_level(game).next_requested.emit()
	var level := _level(game)
	assert_eq(level.scene_file_path, Game.LEVELS[1], "Le niveau 2 doit etre charge")
	assert_eq(game.get_node("Interface/Niveau").text, "Level 2/%d" % Game.LEVELS.size())
	assert_true(level.next_requested.is_connected(game._on_level_next_requested), "Le nouveau niveau doit etre connecte")


func test_relancer_recharge_le_meme_niveau() -> void:
	var game := _add_game_playing()
	var old_level := _level(game)
	old_level.restart_requested.emit()
	var level := _level(game)
	assert_ne(level, old_level, "Un nouveau niveau doit etre instancie")
	assert_eq(level.scene_file_path, Game.LEVELS[0], "Le meme niveau doit etre recharge")


func _finish_all_levels(game: Node, score: int) -> void:
	for i in Game.LEVELS.size():
		var level := _level(game)
		level.succeeded.emit(score)
		level.next_requested.emit()


func test_apres_le_dernier_niveau_l_ecran_de_fin_affiche_le_total() -> void:
	var game := _add_game_playing()
	_finish_all_levels(game, 300)

	var end_screen: Control = game.get_node("Interface/FinDuJeu")
	assert_true(end_screen.visible, "L'ecran de fin doit s'afficher")
	assert_string_contains(end_screen.get_node("Diplome/Total").text, str(300 * Game.LEVELS.size()), "Le total doit s'afficher")
	assert_null(_level(game), "Aucun niveau ne doit rester charge")


func test_r_sur_l_ecran_de_fin_revient_au_premier_niveau() -> void:
	var game := _add_game_playing()
	_finish_all_levels(game, 300)

	game._unhandled_input(_pressed("restart"))

	assert_false(game.get_node("Interface/FinDuJeu").visible, "L'ecran de fin doit se cacher")
	assert_eq(_level(game).scene_file_path, Game.LEVELS[0], "Le jeu doit reprendre au niveau 1")


func test_r_pendant_le_jeu_n_est_pas_gere_par_le_jeu() -> void:
	var game := _add_game_playing()
	var level := _level(game)
	game._unhandled_input(_pressed("restart"))
	assert_eq(_level(game), level, "Pendant un niveau, R est gere par le niveau")


func _screen(game: Node, screen_name: String) -> Control:
	return game.get_node("Interface/" + screen_name)


func _level_button(game: Node, number: int) -> Button:
	return game.get_node("Interface/Selecteur/Niveaux").get_child(number - 1)


func _open_selector(game: Node) -> void:
	_button(game, "MenuPrincipal/Boutons/Choisir").pressed.emit()


func test_au_lancement_le_menu_est_affiche() -> void:
	var game := _add_game()
	await wait_frames(1)
	assert_true(_screen(game, "MenuPrincipal").visible, "Le menu doit s'afficher au lancement")
	assert_false(_screen(game, "Selecteur").visible, "Le selecteur doit etre cache")
	assert_false(game.get_node("Interface/Niveau").visible, "Le numero de niveau doit etre cache")
	assert_null(_level(game), "Aucun niveau ne doit etre charge")
	assert_eq(game.get_viewport().gui_get_focus_owner(), _button(game, "MenuPrincipal/Boutons/Jouer"), "Play doit avoir le focus")
	assert_eq(game.get_node("Interface/MenuPrincipal/Badge/Titre").text, "BossHide")


func test_les_signaux_des_boutons_sont_connectes() -> void:
	var game := _add_game()
	assert_true(_button(game, "MenuPrincipal/Boutons/Jouer").pressed.is_connected(game._on_jouer_pressed))
	assert_true(_button(game, "MenuPrincipal/Boutons/Choisir").pressed.is_connected(game._on_choisir_pressed))
	assert_true(_button(game, "MenuPrincipal/Boutons/Quitter").pressed.is_connected(game._on_quitter_pressed))
	assert_true(_button(game, "Selecteur/Retour").pressed.is_connected(game._on_retour_pressed))


func test_le_signal_menu_du_niveau_est_connecte() -> void:
	var game := _add_game_playing()
	assert_true(_level(game).menu_requested.is_connected(game._on_level_menu_requested), "Echap dans le niveau doit prevenir le jeu")


func test_play_cache_le_menu() -> void:
	var game := _add_game_playing()
	assert_false(_screen(game, "MenuPrincipal").visible, "Le menu doit se cacher en jeu")
	assert_true(game.get_node("Interface/Niveau").visible, "Le numero de niveau doit s'afficher en jeu")


func test_le_selecteur_propose_seulement_le_niveau_1_au_depart() -> void:
	var game := _add_game()
	_open_selector(game)

	assert_true(_screen(game, "Selecteur").visible, "Le selecteur doit s'ouvrir")
	assert_false(_screen(game, "MenuPrincipal").visible, "Le menu doit se cacher")
	assert_eq(game.get_node("Interface/Selecteur/Niveaux").get_child_count(), Game.LEVELS.size(), "Un bouton par niveau")
	assert_false(_level_button(game, 1).disabled, "Le niveau 1 doit etre jouable")
	assert_eq(_level_button(game, 1).text, "Level 1")
	assert_true(_level_button(game, 2).disabled, "Le niveau 2 doit etre verrouille")
	assert_string_contains(_level_button(game, 2).text, "locked")


func test_back_revient_au_menu() -> void:
	var game := _add_game()
	_open_selector(game)
	_button(game, "Selecteur/Retour").pressed.emit()
	assert_true(_screen(game, "MenuPrincipal").visible, "Back doit revenir au menu")
	assert_false(_screen(game, "Selecteur").visible, "Le selecteur doit se cacher")


func test_echap_dans_le_selecteur_revient_au_menu() -> void:
	var game := _add_game()
	_open_selector(game)
	game._unhandled_input(_pressed("ui_cancel"))
	assert_true(_screen(game, "MenuPrincipal").visible, "Echap doit revenir au menu")


func test_un_bouton_de_niveau_charge_ce_niveau() -> void:
	var game := _add_game()
	_open_selector(game)
	_level_button(game, 1).pressed.emit()
	assert_eq(_level(game).scene_file_path, Game.LEVELS[0], "Le niveau choisi doit etre charge")
	assert_false(_screen(game, "Selecteur").visible, "Le selecteur doit se cacher en jeu")


func test_echap_dans_un_niveau_ramene_au_selecteur() -> void:
	var game := _add_game_playing()
	_level(game).menu_requested.emit()
	assert_null(_level(game), "Le niveau doit etre decharge")
	assert_true(_screen(game, "Selecteur").visible, "Le selecteur doit s'ouvrir")
	assert_false(game.get_node("Interface/Niveau").visible, "Le numero de niveau doit se cacher")


func test_reussir_le_niveau_1_debloque_le_niveau_2() -> void:
	var game := _add_game_playing()
	_level(game).succeeded.emit(500)
	_level(game).menu_requested.emit()

	assert_false(_level_button(game, 2).disabled, "Le niveau 2 doit etre debloque")
	assert_eq(_level_button(game, 2).text, "Level 2")
	_level_button(game, 2).pressed.emit()
	assert_eq(_level(game).scene_file_path, Game.LEVELS[1], "Le niveau 2 doit etre charge")


func test_echap_sur_l_ecran_de_fin_ouvre_le_selecteur() -> void:
	var game := _add_game_playing()
	_finish_all_levels(game, 300)

	game._unhandled_input(_pressed("ui_cancel"))

	assert_false(game.get_node("Interface/FinDuJeu").visible, "L'ecran de fin doit se cacher")
	assert_true(_screen(game, "Selecteur").visible, "Le selecteur doit s'ouvrir")


func test_l_ecran_de_fin_mentionne_echap() -> void:
	var game := _add_game_playing()
	_finish_all_levels(game, 300)
	assert_string_contains(game.get_node("Interface/FinDuJeu/Aide").text, "Esc")


func test_le_selecteur_affiche_le_meilleur_score_des_niveaux_reussis() -> void:
	var game := _add_game_playing()
	_level(game).succeeded.emit(500)
	_level(game).menu_requested.emit()

	var text := _level_button(game, 1).text
	assert_string_contains(text, "Level 1")
	assert_string_contains(text, "Best: 500", "Le meilleur score doit s'afficher")
	assert_false(_level_button(game, 2).text.contains("Best"), "Un niveau pas encore reussi n'a pas de score")


func test_un_moins_bon_score_ne_change_pas_l_affichage() -> void:
	var game := _add_game_playing()
	_level(game).succeeded.emit(500)
	_level(game).restart_requested.emit()
	_level(game).succeeded.emit(300)
	_level(game).menu_requested.emit()

	assert_string_contains(_level_button(game, 1).text, "Best: 500", "Le meilleur score doit rester affiche")


func _pause(game: Node) -> void:
	_level(game).pause_requested.emit()


func test_les_signaux_de_la_pause_sont_connectes() -> void:
	var game := _add_game_playing()
	assert_true(_level(game).pause_requested.is_connected(game._on_level_pause_requested), "Echap en jeu doit prevenir le jeu")
	assert_true(_button(game, "Pause/Boutons/Reprendre").pressed.is_connected(game._on_reprendre_pressed))
	assert_true(_button(game, "Pause/Boutons/Selection").pressed.is_connected(game._on_selection_pressed))
	assert_true(_button(game, "Pause/Boutons/Menu").pressed.is_connected(game._on_menu_pressed))


func test_la_pause_est_cachee_au_depart() -> void:
	var game := _add_game_playing()
	assert_false(_screen(game, "Pause").visible, "Le menu de pause doit etre cache en jeu")


func test_la_pause_fige_le_niveau_sans_le_decharger() -> void:
	var game := _add_game_playing()
	var level := _level(game)
	_pause(game)

	assert_true(_screen(game, "Pause").visible, "Le menu de pause doit s'afficher")
	assert_eq(_level(game), level, "Le niveau doit rester charge")
	assert_eq(level.process_mode, Node.PROCESS_MODE_DISABLED, "Le niveau doit etre fige")


func test_le_chrono_ne_bouge_pas_pendant_la_pause() -> void:
	var game := _add_game_playing()
	await wait_physics_frames(5)
	_pause(game)
	var chrono: Label = _level(game).get_node("Interface/Chrono")
	var text := chrono.text

	await wait_physics_frames(10)

	assert_eq(chrono.text, text, "Le chrono doit etre fige pendant la pause")


func test_resume_reprend_le_meme_niveau_au_meme_endroit() -> void:
	var game := _add_game_playing()
	var level := _level(game)
	level.get_node("Player").position.x = -1000.0
	_pause(game)

	_button(game, "Pause/Boutons/Reprendre").pressed.emit()

	assert_false(_screen(game, "Pause").visible, "Le menu de pause doit se cacher")
	assert_eq(_level(game), level, "Le meme niveau doit reprendre")
	assert_eq(level.process_mode, Node.PROCESS_MODE_INHERIT, "Le niveau doit etre reactive")
	assert_eq(level.get_node("Player").position.x, -1000.0, "Le joueur doit etre au meme endroit")


func test_echap_dans_la_pause_reprend_le_niveau() -> void:
	var game := _add_game_playing()
	var level := _level(game)
	_pause(game)

	game._unhandled_input(_pressed("ui_cancel"))

	assert_false(_screen(game, "Pause").visible, "Echap doit fermer la pause")
	assert_eq(level.process_mode, Node.PROCESS_MODE_INHERIT, "Le niveau doit etre reactive")


func test_level_select_depuis_la_pause_abandonne_le_niveau() -> void:
	var game := _add_game_playing()
	_pause(game)
	_button(game, "Pause/Boutons/Selection").pressed.emit()
	assert_true(_screen(game, "Selecteur").visible, "Le selecteur doit s'ouvrir")
	assert_false(_screen(game, "Pause").visible, "La pause doit se cacher")
	assert_null(_level(game), "Le niveau doit etre abandonne")


func test_main_menu_depuis_la_pause_abandonne_le_niveau() -> void:
	var game := _add_game_playing()
	_pause(game)
	_button(game, "Pause/Boutons/Menu").pressed.emit()
	assert_true(_screen(game, "MenuPrincipal").visible, "Le menu principal doit s'ouvrir")
	assert_null(_level(game), "Le niveau doit etre abandonne")


func _press_escape() -> void:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	Input.parse_input_event(event)
	var release := InputEventAction.new()
	release.action = "ui_cancel"
	release.pressed = false
	Input.parse_input_event(release)
	# En headless, les evenements restent en tampon tant que rien ne les vide
	Input.flush_buffered_events()


func test_un_vrai_appui_sur_echap_ouvre_la_pause_sans_la_refermer() -> void:
	var game := _add_game_playing()
	await wait_frames(2)

	_press_escape()
	await wait_frames(2)

	assert_true(_screen(game, "Pause").visible, "Un seul appui doit laisser la pause ouverte")
	assert_eq(_level(game).process_mode, Node.PROCESS_MODE_DISABLED, "Le niveau doit rester fige")


func test_l_ecran_de_reussite_connait_le_numero_du_niveau() -> void:
	var game := _add_game_playing()
	var screen: Control = _level(game).get_node("Interface/MessageSucces")
	assert_string_contains(screen.get_node("Titre").text, "Level 1 complete!")
	assert_eq(screen.get_node("Boutons/Suivant").text, "Next mission", "Le niveau 1 n'est pas le dernier")


func test_le_dernier_niveau_propose_finish() -> void:
	var game := _add_game_playing()
	for i in Game.LEVELS.size() - 1:
		_level(game).succeeded.emit(500)
		_level(game).next_requested.emit()
	assert_eq(_level(game).get_node("Interface/MessageSucces/Boutons/Suivant").text, "Clock out")


func test_la_premiere_reussite_affiche_un_record() -> void:
	var game := _add_game_playing()
	_level(game).succeeded.emit(700)
	var record: Label = _level(game).get_node("Interface/MessageSucces/Record")
	assert_true(record.visible, "Le meilleur score doit s'afficher")
	assert_eq(record.text, "New best! Best: 700")


func test_un_score_plus_faible_n_affiche_pas_de_record() -> void:
	var game := _add_game_playing()
	_level(game).succeeded.emit(700)
	_level(game).restart_requested.emit()
	_level(game).succeeded.emit(400)
	var record: Label = _level(game).get_node("Interface/MessageSucces/Record")
	assert_eq(record.text, "Best: 700", "Le record de la session doit rester affiche sans New best")


# En headless la fenetre est minuscule : on place la scene dans un viewport a la taille du jeu
func _screen_size() -> Vector2i:
	return Vector2i(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"))


func _add_in_game_viewport(node: Node) -> Node:
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = _screen_size()
	viewport.add_child(node)
	return node


func _assert_inside_screen(screen: Control) -> void:
	var bounds := Rect2(Vector2.ZERO, Vector2(_screen_size()))
	for node in screen.find_children("*", "Control", true, false):
		var control := node as Control
		if control.is_visible_in_tree():
			assert_true(bounds.encloses(control.get_global_rect()), "%s doit rester dans l'ecran : %s" % [control.name, control.get_global_rect()])


func test_le_menu_a_un_slogan_et_des_boutons_a_theme() -> void:
	var game := _add_game()
	assert_eq(game.get_node("Interface/MenuPrincipal/Slogan").text, "Productivity is a state of mind. Yours is in the toilets.")
	assert_eq(_button(game, "MenuPrincipal/Boutons/Jouer").text, "Clock in")
	assert_eq(_button(game, "MenuPrincipal/Boutons/Choisir").text, "Pick a mission")
	assert_eq(_button(game, "MenuPrincipal/Boutons/Quitter").text, "Resign")


func test_le_selecteur_a_des_textes_a_theme() -> void:
	var game := _add_game()
	_open_selector(game)
	assert_eq(game.get_node("Interface/Selecteur/Titre").text, "Today's missions")
	assert_eq(_button(game, "Selecteur/Retour").text, "Back to lobby")
	assert_string_contains(_level_button(game, 2).text, "locked by HR")


func test_la_pause_est_une_pause_cafe() -> void:
	var game := _add_game()
	assert_eq(game.get_node("Interface/Pause/Titre").text, "Coffee break")
	assert_eq(_button(game, "Pause/Boutons/Reprendre").text, "Back to work")
	assert_eq(_button(game, "Pause/Boutons/Selection").text, "Change mission")
	assert_eq(_button(game, "Pause/Boutons/Menu").text, "Go home early")


func test_l_ecran_final_est_un_bilan_annuel() -> void:
	var game := _add_game_playing()
	_finish_all_levels(game, 300)
	var diploma: Control = game.get_node("Interface/FinDuJeu/Diplome")
	assert_string_contains(diploma.get_node("Total").text, "Annual review: %d points." % (300 * Game.LEVELS.size()))
	assert_string_contains(diploma.get_node("Recompense").text, "Your reward: more work.")


func test_le_fond_moquette_cache_le_vide_hors_des_niveaux() -> void:
	var game := _add_game()
	var background: Control = game.get_node("Interface/Fond")
	assert_true(background.visible, "Le menu doit avoir un fond")
	_open_selector(game)
	assert_true(background.visible, "Le selecteur doit avoir un fond")
	_level_button(game, 1).pressed.emit()
	assert_false(background.visible, "Le fond ne doit pas cacher le niveau")


func test_le_numero_de_niveau_reste_lisible_sur_le_decor() -> void:
	var game := _add_game()
	assert_eq(game.get_node("Interface/Niveau").theme_type_variation, &"HudLabel")


func test_les_menus_tiennent_dans_l_ecran() -> void:
	var scene: PackedScene = load(GAME_SCENE_PATH)
	var game: Node = _add_in_game_viewport(scene.instantiate())
	await wait_frames(2)
	_assert_inside_screen(_screen(game, "MenuPrincipal"))
	_open_selector(game)
	await wait_frames(2)
	_assert_inside_screen(_screen(game, "Selecteur"))
	_level_button(game, 1).pressed.emit()
	_pause(game)
	await wait_frames(2)
	_assert_inside_screen(_screen(game, "Pause"))


func _add_game_in_viewport() -> Node:
	var scene: PackedScene = load(GAME_SCENE_PATH)
	var game: Node = _add_in_game_viewport(scene.instantiate())
	game.story_enabled = false
	return game


func test_la_selection_est_un_tableau_en_liege() -> void:
	var game := _add_game_in_viewport()
	_open_selector(game)
	await wait_frames(2)
	var board: CorkBoard = game.get_node("Interface/Selecteur/Tableau")
	var cork := board.cork_rect()
	cork.position += board.global_position
	var grid: Control = game.get_node("Interface/Selecteur/Niveaux")
	assert_true(cork.encloses(grid.get_global_rect()), "Les post-its doivent etre sur le liege")
	assert_lt(board.get_index(), grid.get_index(), "Le tableau doit etre derriere les post-its")


func test_chaque_niveau_est_un_post_it_punaise_et_penche() -> void:
	var game := _add_game_in_viewport()
	_open_selector(game)
	await wait_frames(2)
	for i in Game.LEVELS.size():
		var button := _level_button(game, i + 1)
		assert_eq(button.theme_type_variation, &"StickyButton", "Le niveau %d doit etre un post-it" % (i + 1))
		assert_true(button.get_node_or_null("Punaise") is PushPin, "Le niveau %d doit etre punaise" % (i + 1))
		assert_ne(button.rotation, 0.0, "Le post-it %d doit etre penche" % (i + 1))
		assert_almost_eq(button.rotation, Game.TILTS[i % Game.TILTS.size()], 0.0001, "Chaque niveau a toujours le meme angle")
		assert_eq(button.pivot_offset, button.size / 2.0, "Le post-it doit pencher autour de son centre")


func test_le_tampon_locked_suit_le_verrouillage() -> void:
	var game := _add_game()
	_open_selector(game)
	var stamp_1: Label = _level_button(game, 1).get_node("Tampon")
	var stamp_2: Label = _level_button(game, 2).get_node("Tampon")
	assert_eq(stamp_2.text, "LOCKED")
	assert_false(stamp_1.visible, "Le niveau 1 est debloque : pas de tampon")
	assert_true(stamp_2.visible, "Le niveau 2 est verrouille : tampon LOCKED")
	_button(game, "Selecteur/Retour").pressed.emit()
	_button(game, "MenuPrincipal/Boutons/Jouer").pressed.emit()
	_level(game).succeeded.emit(500)
	_level(game).menu_requested.emit()
	assert_false(stamp_2.visible, "Une fois debloque, le niveau 2 perd son tampon")


func test_les_post_its_sont_centres() -> void:
	var game := _add_game_in_viewport()
	_open_selector(game)
	await wait_frames(2)
	var grid: Control = game.get_node("Interface/Selecteur/Niveaux")
	var center := grid.get_global_rect().get_center().x
	assert_almost_eq(center, _screen_size().x / 2.0, 1.0, "La grille de niveaux doit etre centree")


func _badge(game: Node) -> Control:
	return game.get_node("Interface/MenuPrincipal/Badge")


func test_le_menu_est_un_badge_d_employe() -> void:
	var game := _add_game()
	var badge := _badge(game)
	assert_true(badge.get_node("Photo") is IdPhoto, "Le badge doit avoir une photo d'identite")
	assert_true(badge.get_node("CodeBarre") is Barcode, "Le badge doit avoir un code-barre")
	assert_string_contains(badge.get_node("Infos").text, "Employee #4012")
	assert_eq(badge.get_node("Voyant").color, Game.LED_RED, "Le voyant doit etre rouge au depart")
	assert_false(badge.get_node("Acces").visible, "ACCESS GRANTED doit etre cache au depart")


func test_le_badge_se_balance_au_bout_du_cordon() -> void:
	var game := _add_game()
	assert_eq(_badge(game).pivot_offset, Game.BADGE_PIVOT, "Le badge doit pendre au haut de son cordon")


func test_clock_in_valide_le_badge_avant_de_lancer_le_niveau() -> void:
	var game := _add_game()
	game.clock_in_delay = 0.2
	var play := _button(game, "MenuPrincipal/Boutons/Jouer")
	play.pressed.emit()
	assert_null(_level(game), "Le niveau ne doit pas demarrer avant la fin du bip")
	assert_true(_badge(game).get_node("Acces").visible, "ACCESS GRANTED doit s'afficher")
	assert_eq(_badge(game).get_node("Voyant").color, Game.LED_GREEN, "Le voyant doit passer au vert")
	for path in ["Jouer", "Choisir", "Quitter"]:
		assert_true(_button(game, "MenuPrincipal/Boutons/" + path).disabled, path + " doit etre inactif pendant le bip")
	await wait_seconds(0.4)
	assert_not_null(_level(game), "Le niveau 1 doit demarrer apres le bip")
	assert_eq(_level(game).scene_file_path, Game.LEVELS[0])
	assert_false(_screen(game, "MenuPrincipal").visible, "Le menu doit se cacher")


func test_un_double_clock_in_ne_lance_qu_un_niveau() -> void:
	var game := _add_game()
	game.clock_in_delay = 0.1
	game._on_jouer_pressed()
	game._on_jouer_pressed()
	await wait_seconds(0.3)
	var levels := game.get_children().filter(func(child): return child.name.begins_with(Game.LEVEL_NODE_NAME))
	assert_eq(levels.size(), 1, "Un seul niveau doit etre charge")


func test_revenir_au_menu_remet_le_badge_a_zero() -> void:
	var game := _add_game_playing()
	_pause(game)
	_button(game, "Pause/Boutons/Menu").pressed.emit()
	assert_eq(_badge(game).get_node("Voyant").color, Game.LED_RED, "Le voyant doit redevenir rouge")
	assert_false(_badge(game).get_node("Acces").visible, "ACCESS GRANTED doit se cacher")
	assert_false(_button(game, "MenuPrincipal/Boutons/Jouer").disabled, "Clock in doit etre de nouveau actif")


func test_les_boutons_du_menu_sont_en_ligne() -> void:
	var game := _add_game_in_viewport()
	await wait_frames(2)
	var play := _button(game, "MenuPrincipal/Boutons/Jouer").get_global_rect()
	var quit := _button(game, "MenuPrincipal/Boutons/Quitter").get_global_rect()
	assert_eq(play.position.y, quit.position.y, "Les boutons doivent etre sur la meme ligne")
	assert_lt(play.position.x, quit.position.x, "Clock in doit etre a gauche de Resign")


func _photo_button(game: Node) -> Button:
	return game.get_node("Interface/MenuPrincipal/Badge/BoutonPhoto")


func _picker(game: Node) -> Control:
	return game.get_node("Interface/MenuPrincipal/ChoixPhoto")


func _icon_button(game: Node, id: String) -> Button:
	var index := EmployeeProfile.ICONS.map(func(icon): return icon["id"]).find(id)
	return _picker(game).get_node("Icones").get_child(index)


func test_cliquer_la_photo_ouvre_le_choix_des_icones() -> void:
	var game := _add_game()
	assert_false(_picker(game).visible, "Le choix doit etre cache au depart")
	_photo_button(game).pressed.emit()
	await wait_frames(2)
	assert_true(_picker(game).visible, "Le choix doit s'ouvrir")
	assert_eq(_picker(game).get_node("Icones").get_child_count(), EmployeeProfile.ICONS.size(), "Une icone par bouton")
	assert_eq(game.get_viewport().gui_get_focus_owner(), _icon_button(game, "classic"), "Le focus doit etre sur l'icone actuelle")
	for path in ["Jouer", "Choisir", "Broyeuse", "Quitter"]:
		assert_true(_button(game, "MenuPrincipal/Boutons/" + path).disabled, path + " doit etre inactif pendant le choix")
	assert_true(_photo_button(game).disabled, "La photo doit etre inactive pendant le choix")


func test_choisir_une_icone_change_la_photo_du_badge() -> void:
	var game := _add_game()
	# Le mug se gagne a la roue des recompenses
	game._profile.unlock("mug")
	_photo_button(game).pressed.emit()
	_icon_button(game, "mug").pressed.emit()
	await wait_frames(2)
	assert_eq(_badge(game).get_node("Photo").icon_id, "mug", "Le badge doit montrer le mug")
	assert_false(_picker(game).visible, "Le choix doit se fermer")
	assert_false(_button(game, "MenuPrincipal/Boutons/Jouer").disabled, "Le menu doit redevenir actif")
	assert_eq(game.get_viewport().gui_get_focus_owner(), _photo_button(game), "Le focus doit revenir sur la photo")


func test_echap_et_keep_this_one_ferment_sans_rien_changer() -> void:
	var game := _add_game()
	_photo_button(game).pressed.emit()
	game._unhandled_input(_pressed("ui_cancel"))
	assert_false(_picker(game).visible, "Echap doit fermer le choix")
	assert_true(_screen(game, "MenuPrincipal").visible, "Le menu doit rester affiche")
	_photo_button(game).pressed.emit()
	_picker(game).get_node("Garder").pressed.emit()
	assert_false(_picker(game).visible, "Keep this one doit fermer le choix")
	assert_eq(_badge(game).get_node("Photo").icon_id, "classic", "L'icone ne doit pas changer")


func test_l_icone_est_gardee_et_passee_au_niveau() -> void:
	var game := _add_game()
	# Le mug se gagne a la roue des recompenses
	game._profile.unlock("mug")
	_photo_button(game).pressed.emit()
	_icon_button(game, "mug").pressed.emit()
	_button(game, "MenuPrincipal/Boutons/Jouer").pressed.emit()
	assert_eq(_level(game).get_node("Interface/MessageGameOver/PhotoIdentite").icon_id, "mug", "L'avertissement RH doit montrer l'icone choisie")
	assert_eq(_level(game).get_node("BureauPerso/Visuel/Photo").icon_id, "mug", "Le bureau du joueur doit montrer l'icone choisie")
	_pause(game)
	_button(game, "Pause/Boutons/Menu").pressed.emit()
	assert_eq(_badge(game).get_node("Photo").icon_id, "mug", "Le choix doit durer toute la session")


func test_haut_depuis_le_menu_mene_a_la_photo() -> void:
	var game := _add_game()
	var play := _button(game, "MenuPrincipal/Boutons/Jouer")
	assert_eq(play.get_node(play.focus_neighbor_top), _photo_button(game), "Haut depuis Clock in doit mener a la photo")
	assert_eq(_photo_button(game).get_node(_photo_button(game).focus_neighbor_bottom), play, "Bas depuis la photo doit revenir a Clock in")


func test_le_choix_des_icones_tient_dans_l_ecran() -> void:
	var game := _add_game_in_viewport()
	await wait_frames(1)
	game._open_photo_picker()
	await wait_frames(2)
	_assert_inside_screen(_picker(game))


func _decor(game: Node) -> Control:
	return game.get_node("Interface/MenuPrincipal/Decor")


func test_le_menu_est_accroche_a_un_mur_de_bureau() -> void:
	var game := _add_game()
	var decor := _decor(game)
	assert_lt(decor.get_index(), _badge(game).get_index(), "Le mur doit etre derriere le badge")
	assert_true(decor.get_node("Horloge") is OfficeClock, "Le mur doit avoir une horloge")
	assert_string_contains(decor.get_node("Affiche/Titre").text, "TEAMWORK")
	assert_eq(decor.get_node("EmployeDuMois/Photo").icon_id, "tie", "L'employe du mois est le patron")
	assert_string_contains(decor.get_node("EmployeDuMois/Nom").text, "The Boss (again)")
	assert_string_contains(decor.get_node("PanneauWC/Texte").text, "TOILETS")
	assert_string_contains(decor.get_node("PanneauWC/Scotch").text, "OUT OF ORDER")


func test_les_objets_du_mur_ne_cachent_pas_le_menu() -> void:
	var game := _add_game_in_viewport()
	await wait_frames(2)
	var menu := "Interface/MenuPrincipal/"
	var busy := [
		game.get_node(menu + "Badge/Carte").get_global_rect(),
		game.get_node(menu + "Slogan").get_global_rect(),
		game.get_node(menu + "Boutons").get_global_rect(),
	]
	for object_name in ["Horloge", "EmployeDuMois", "Affiche", "PanneauWC"]:
		var rect: Rect2 = _decor(game).get_node(object_name).get_global_rect()
		for zone in busy:
			assert_false(rect.intersects(zone), "%s ne doit pas cacher le menu %s" % [object_name, zone])


func test_les_boutons_du_menu_sont_des_objets_du_mur() -> void:
	var game := _add_game_in_viewport()
	await wait_frames(2)
	var expected := {
		"Jouer": ["time_clock", &"TimeClockButton", "Clock in"],
		"Choisir": ["clipboard", &"ClipboardButton", "Pick a mission"],
		"Broyeuse": ["shredder", &"ShredderButton", "Shred my file"],
		"Quitter": ["alarm", &"AlarmButton", "Resign"],
	}
	var heights := []
	for name in expected:
		var button := _button(game, "MenuPrincipal/Boutons/" + name)
		assert_true(button is WallDeviceButton, name + " doit etre un objet du mur")
		assert_eq(button.device, expected[name][0])
		assert_eq(button.theme_type_variation, expected[name][1])
		assert_eq(button.text, expected[name][2], "Le texte du bouton ne change pas")
		heights.append(button.size.y)
	assert_gte(heights[0], 100.0, "Les objets doivent etre assez grands")
	assert_eq(heights[0], heights[1], "Les objets doivent avoir la meme hauteur")
	assert_eq(heights[1], heights[2], "Les objets doivent avoir la meme hauteur")
	assert_eq(heights[2], heights[3], "Les objets doivent avoir la meme hauteur")


func test_les_objets_interactifs_du_menu_brillent() -> void:
	var game := _add_game()
	for path in ["Boutons/Jouer", "Boutons/Choisir", "Boutons/Broyeuse", "Boutons/Quitter", "Badge/BoutonPhoto"]:
		var button: Button = game.get_node("Interface/MenuPrincipal/" + path)
		assert_true(button is GlowButton, path + " doit briller au survol")
		assert_eq(button.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND, path + " doit montrer une main")
	assert_string_contains(_badge(game).get_node("MentionPhoto").text, "Click to change")


func test_une_reussite_est_sauvegardee_et_relue_au_lancement() -> void:
	var game := _add_game_playing()
	_level(game).succeeded.emit(650)
	assert_true(FileAccess.file_exists(SaveData.path), "La reussite doit ecrire la sauvegarde")
	var next_game := _add_game()
	_open_selector(next_game)
	assert_false(_level_button(next_game, 2).disabled, "Le niveau 2 doit rester debloque au lancement suivant")
	assert_string_contains(_level_button(next_game, 1).text, "Best: 650", "Le meilleur score doit etre relu")


func test_l_icone_choisie_est_relue_au_lancement() -> void:
	var game := _add_game()
	# Cette photo se gagne a la roue des recompenses
	game._profile.unlock("plant")
	_photo_button(game).pressed.emit()
	_icon_button(game, "plant").pressed.emit()
	var next_game := _add_game()
	assert_eq(_badge(next_game).get_node("Photo").icon_id, "plant", "Le badge doit montrer l'icone sauvegardee")


func _shred_dialog(game: Node) -> Control:
	return game.get_node("Interface/MenuPrincipal/ConfirmationBroyage")


func _shred_button(game: Node) -> Button:
	return _button(game, "MenuPrincipal/Boutons/Broyeuse")


# Partie avec le niveau 1 reussi et une icone choisie, sauvegardee
func _add_game_with_progress() -> Node:
	var game := _add_game_playing()
	_level(game).succeeded.emit(650)
	_level(game).menu_requested.emit()
	_show_main_menu(game)
	# Cette photo se gagne a la roue des recompenses
	game._profile.unlock("mug")
	_photo_button(game).pressed.emit()
	_icon_button(game, "mug").pressed.emit()
	return game


func _show_main_menu(game: Node) -> void:
	_button(game, "Selecteur/Retour").pressed.emit()


func test_la_broyeuse_est_un_objet_du_mur() -> void:
	var game := _add_game()
	var shredder := _shred_button(game)
	assert_true(shredder is WallDeviceButton, "La broyeuse doit etre un objet du mur")
	assert_eq(shredder.device, "shredder")
	assert_eq(shredder.theme_type_variation, &"ShredderButton")
	assert_eq(shredder.text, "Shred my file")
	assert_lt(_button(game, "MenuPrincipal/Boutons/Choisir").get_index(), shredder.get_index(), "La broyeuse doit etre apres Pick a mission")
	assert_lt(shredder.get_index(), _button(game, "MenuPrincipal/Boutons/Quitter").get_index(), "La broyeuse doit etre avant Resign")


func test_la_broyeuse_ouvre_une_confirmation() -> void:
	var game := _add_game()
	assert_false(_shred_dialog(game).visible, "La confirmation doit etre cachee au depart")
	_shred_button(game).pressed.emit()
	await wait_frames(2)
	assert_true(_shred_dialog(game).visible, "La confirmation doit s'ouvrir")
	assert_eq(game.get_viewport().gui_get_focus_owner(), _shred_dialog(game).get_node("Garder"), "Le focus doit etre sur Keep it")
	for path in ["Jouer", "Choisir", "Broyeuse", "Quitter"]:
		assert_true(_button(game, "MenuPrincipal/Boutons/" + path).disabled, path + " doit etre inactif pendant la confirmation")
	assert_true(_photo_button(game).disabled, "La photo doit etre inactive pendant la confirmation")


func test_keep_it_et_echap_ne_broient_rien() -> void:
	var game := _add_game_with_progress()
	_shred_button(game).pressed.emit()
	_shred_dialog(game).get_node("Garder").pressed.emit()
	assert_false(_shred_dialog(game).visible, "Keep it doit fermer la confirmation")
	assert_false(_shred_button(game).disabled, "Le menu doit redevenir actif")
	_shred_button(game).pressed.emit()
	game._unhandled_input(_pressed("ui_cancel"))
	assert_false(_shred_dialog(game).visible, "Echap doit fermer la confirmation")
	assert_true(_screen(game, "MenuPrincipal").visible, "Le menu doit rester affiche")
	assert_true(FileAccess.file_exists(SaveData.path), "La sauvegarde doit rester")
	assert_eq(_badge(game).get_node("Photo").icon_id, "mug", "La photo ne doit pas changer")
	_open_selector(game)
	assert_false(_level_button(game, 2).disabled, "Le niveau 2 doit rester debloque")


func test_shred_it_efface_toute_la_progression() -> void:
	var game := _add_game_with_progress()
	_shred_button(game).pressed.emit()
	_shred_dialog(game).get_node("Broyer").pressed.emit()
	await wait_frames(2)
	assert_false(_shred_dialog(game).visible, "La confirmation doit se fermer")
	assert_false(FileAccess.file_exists(SaveData.path), "La sauvegarde doit etre supprimee")
	assert_eq(_badge(game).get_node("Photo").icon_id, EmployeeProfile.DEFAULT_ICON, "La photo doit redevenir classique")
	assert_eq(game.get_viewport().gui_get_focus_owner(), _shred_button(game), "Le focus doit revenir sur la broyeuse")
	_open_selector(game)
	assert_true(_level_button(game, 2).disabled, "Le niveau 2 doit etre de nouveau verrouille")
	assert_false(_level_button(game, 1).text.contains("Best"), "Le meilleur score doit etre efface")
	var next_game := _add_game()
	assert_eq(_badge(next_game).get_node("Photo").icon_id, EmployeeProfile.DEFAULT_ICON, "Un nouveau lancement repart de zero")


func test_la_confirmation_tient_dans_l_ecran() -> void:
	var game := _add_game_in_viewport()
	await wait_frames(1)
	_shred_button(game).pressed.emit()
	await wait_frames(2)
	_assert_inside_screen(_shred_dialog(game))
	var shredder := _shred_button(game).get_global_rect()
	var play := _button(game, "MenuPrincipal/Boutons/Jouer").get_global_rect()
	assert_eq(shredder.position.y, play.position.y, "La broyeuse doit etre sur la ligne des boutons")
	_assert_inside_screen(_screen(game, "MenuPrincipal/Boutons"))


func test_resign_n_existe_pas_sur_le_web() -> void:
	assert_false(Game.can_quit(true), "Un navigateur ne peut pas fermer l'onglet : pas de Resign sur le web")
	assert_true(Game.can_quit(false), "Resign doit quitter le jeu sur PC")


func test_resign_reste_visible_hors_du_web() -> void:
	var game := _add_game()
	assert_true(_button(game, "MenuPrincipal/Boutons/Quitter").visible, "Hors du web, Resign doit etre affiche")


func _menu_volume(game: Node) -> HSlider:
	return game.get_node("Interface/MenuPrincipal/HautParleur/Volume")


func _pause_volume(game: Node) -> HSlider:
	return game.get_node("Interface/Pause/Son/Volume")


func test_clock_in_fait_le_bruit_de_la_pointeuse() -> void:
	var game := _add_game()
	Sfx.played.clear()
	_button(game, "MenuPrincipal/Boutons/Jouer").pressed.emit()
	assert_has(Sfx.played, SoundBank.CLOCK_IN, "La carte doit passer dans la pointeuse")
	assert_does_not_have(Sfx.played, SoundBank.CLICK, "Clock in n'a pas besoin du clic")


func test_la_pause_fait_couler_le_cafe() -> void:
	var game := _add_game_playing()
	Sfx.played.clear()
	_pause(game)
	assert_has(Sfx.played, SoundBank.COFFEE)


func test_shred_it_lance_le_moteur_de_la_broyeuse() -> void:
	var game := _add_game()
	_shred_button(game).pressed.emit()
	Sfx.played.clear()
	_shred_dialog(game).get_node("Broyer").pressed.emit()
	assert_has(Sfx.played, SoundBank.SHREDDER)
	assert_does_not_have(Sfx.played, SoundBank.CLICK, "Shred it n'a pas besoin du clic")


func test_les_autres_boutons_font_un_clic() -> void:
	var game := _add_game()
	_open_selector(game)
	Sfx.played.clear()
	_button(game, "Selecteur/Retour").pressed.emit()
	assert_eq(Sfx.played, [SoundBank.CLICK] as Array[String], "Back to lobby doit cliquer")
	_open_selector(game)
	Sfx.played.clear()
	_level_button(game, 1).pressed.emit()
	assert_has(Sfx.played, SoundBank.CLICK, "Un post-it de niveau doit cliquer")
	Sfx.played.clear()
	_level(game).get_node("Interface/MessageGameOver").find_children("*", "Button", true, false)[0].pressed.emit()
	assert_has(Sfx.played, SoundBank.CLICK, "Les boutons du niveau doivent cliquer")


func test_le_menu_a_un_haut_parleur_au_mur() -> void:
	var game := _add_game()
	assert_true(game.get_node("Interface/MenuPrincipal/HautParleur") is PaSpeaker, "Le volume se regle sur un haut-parleur du mur")
	assert_eq(_menu_volume(game).value, SoundSettings.DEFAULT_VOLUME, "Le volume par defaut")
	assert_eq(_pause_volume(game).value, SoundSettings.DEFAULT_VOLUME, "Le volume par defaut")


func test_le_curseur_de_la_pause_est_sous_ses_boutons() -> void:
	var game := _add_game()
	var menu_button := _button(game, "Pause/Boutons/Menu")
	var slider := _pause_volume(game)
	assert_eq(menu_button.get_node(menu_button.focus_neighbor_bottom), slider, "Bas depuis Go home early doit aller au volume")
	assert_eq(slider.get_node(slider.focus_neighbor_top), menu_button, "Haut depuis le volume doit revenir a Go home early")


func test_le_curseur_du_menu_regle_le_volume_partout() -> void:
	var game := _add_game()
	Sfx.played.clear()
	_menu_volume(game).value = 0.3
	assert_almost_eq(_pause_volume(game).value, 0.3, 0.001, "Les deux curseurs doivent rester d'accord")
	assert_almost_eq(AudioServer.get_bus_volume_db(0), linear_to_db(0.3), 0.01, "Le volume doit s'appliquer au bus")
	assert_false(AudioServer.is_bus_mute(0))
	assert_has(Sfx.played, SoundBank.CLICK, "Chaque reglage fait un clic pour entendre le niveau")


func test_le_curseur_de_la_pause_coupe_le_son_a_zero() -> void:
	var game := _add_game_playing()
	_pause(game)
	_pause_volume(game).value = 0.0
	assert_eq(_menu_volume(game).value, 0.0, "Les deux curseurs doivent rester d'accord")
	assert_true(AudioServer.is_bus_mute(0), "A zero le son doit etre coupe")
	_pause_volume(game).value = 0.5
	assert_false(AudioServer.is_bus_mute(0), "Le son doit revenir")


func test_le_volume_est_relu_au_lancement() -> void:
	var game := _add_game()
	_menu_volume(game).value = 0.4
	var next_game := _add_game()
	assert_almost_eq(_menu_volume(next_game).value, 0.4, 0.001, "Le volume doit etre sauvegarde")
	assert_almost_eq(_pause_volume(next_game).value, 0.4, 0.001, "Le volume doit etre sauvegarde")


func test_broyer_son_dossier_garde_le_volume() -> void:
	var game := _add_game()
	_menu_volume(game).value = 0.25
	_shred_button(game).pressed.emit()
	_shred_dialog(game).get_node("Broyer").pressed.emit()
	var next_game := _add_game()
	assert_almost_eq(_menu_volume(next_game).value, 0.25, 0.001, "Broyer son dossier ne doit pas toucher au volume")


func test_le_son_de_la_pause_est_court() -> void:
	var stream: AudioStreamWAV = load(SoundBank.path(SoundBank.COFFEE))
	assert_lt(stream.get_length(), 0.6, "La machine a cafe ne doit pas trainer")


func test_reprendre_le_travail_repose_la_tasse() -> void:
	var game := _add_game_playing()
	_pause(game)
	Sfx.played.clear()
	_button(game, "Pause/Boutons/Reprendre").pressed.emit()
	assert_eq(Sfx.played, [SoundBank.COFFEE_DONE] as Array[String], "Back to work repose la tasse, sans clic en plus")
	_pause(game)
	Sfx.played.clear()
	game._unhandled_input(_pressed("ui_cancel"))
	assert_eq(Sfx.played, [SoundBank.COFFEE_DONE] as Array[String], "Echap repose aussi la tasse")


func _navigate(action: String) -> void:
	Input.parse_input_event(_pressed(action))
	Input.flush_buffered_events()


func test_circuler_entre_les_options_au_clavier_fait_un_petit_bruit() -> void:
	var game := _add_game()
	await wait_frames(2)
	assert_eq(game.get_viewport().gui_get_focus_owner(), _button(game, "MenuPrincipal/Boutons/Jouer"))
	Sfx.played.clear()
	_navigate("ui_right")
	assert_eq(game.get_viewport().gui_get_focus_owner(), _button(game, "MenuPrincipal/Boutons/Choisir"), "La fleche doit passer a l'option suivante")
	assert_eq(Sfx.played, [SoundBank.FOCUS] as Array[String], "Changer d'option doit faire un petit bruit")


func test_le_focus_place_par_le_jeu_ne_fait_pas_de_bruit() -> void:
	Sfx.played.clear()
	var game := _add_game_playing()
	await wait_frames(2)
	_pause(game)
	await wait_frames(2)
	assert_eq(game.get_viewport().gui_get_focus_owner(), _button(game, "Pause/Boutons/Reprendre"))
	assert_does_not_have(Sfx.played, SoundBank.FOCUS, "Le focus donne a l'ouverture ne doit pas sonner")


func test_survoler_une_option_fait_un_petit_bruit() -> void:
	var game := _add_game()
	Sfx.played.clear()
	_button(game, "MenuPrincipal/Boutons/Choisir").mouse_entered.emit()
	assert_eq(Sfx.played, [SoundBank.FOCUS] as Array[String], "Survoler une option doit faire un petit bruit")


func test_survoler_une_option_inactive_ne_fait_rien() -> void:
	var game := _add_game()
	_open_selector(game)
	Sfx.played.clear()
	_level_button(game, 2).mouse_entered.emit()
	assert_eq(Sfx.played.size(), 0, "Un niveau verrouille ne doit pas sonner")


func test_changer_de_photo_fait_le_declic_d_un_appareil_photo() -> void:
	var game := _add_game()
	# Le mug se gagne a la roue des recompenses
	game._profile.unlock("mug")
	_photo_button(game).pressed.emit()
	Sfx.played.clear()
	_icon_button(game, "mug").pressed.emit()
	assert_eq(Sfx.played, [SoundBank.PHOTO_SNAP] as Array[String], "Changer de photo doit faire clic-clac, sans clic en plus")


func test_choisir_un_menu_depuis_l_ecran_de_menu_fait_la_pointeuse() -> void:
	for path in ["Boutons/Choisir", "Boutons/Broyeuse", "Badge/BoutonPhoto"]:
		var game := _add_game()
		Sfx.played.clear()
		_button(game, "MenuPrincipal/" + path).pressed.emit()
		assert_eq(Sfx.played, [SoundBank.CLOCK_IN] as Array[String], path + " doit faire le bruit de la pointeuse")


func test_resign_fait_aussi_la_pointeuse() -> void:
	# Appuyer sur Resign quitterait les tests : on verifie seulement son branchement
	var game := _add_game()
	var resign := _button(game, "MenuPrincipal/Boutons/Quitter")
	assert_true(resign.pressed.is_connected(game._play_clock_in), "Resign doit faire le bruit de la pointeuse")
	assert_false(resign.pressed.is_connected(game._play_click), "Resign ne doit pas cliquer en plus")



# Ecran de fin : diplome encadre « Employee of the Year »
func _end_screen(game: Node) -> Control:
	return game.get_node("Interface/FinDuJeu")


func test_l_ecran_de_fin_est_un_diplome() -> void:
	var game := _add_game_playing()
	_finish_all_levels(game, 300)
	var diploma: Control = _end_screen(game).get_node("Diplome")
	assert_true(diploma is AnnualDiploma, "Le diplome doit etre dessine par AnnualDiploma")
	assert_eq(diploma.get_node("Titre").text, LevelResult.ANNUAL_TITLE)
	assert_eq(diploma.get_node("Signature").text, "- The Boss")
	assert_eq(diploma.get_node("Sceau").text, LevelResult.ANNUAL_SEAL)


func test_le_diplome_porte_la_photo_du_badge() -> void:
	var game := _add_game()
	# Cette photo se gagne a la roue des recompenses
	game._profile.unlock("mug")
	game._choose_icon("mug")
	_button(game, "MenuPrincipal/Boutons/Jouer").pressed.emit()
	_finish_all_levels(game, 300)
	var photo: IdPhoto = _end_screen(game).get_node("Diplome/Photo")
	assert_eq(photo.icon_id, "mug", "La photo du badge doit etre sur le diplome")
	assert_true(photo.clip_contents, "La silhouette ne doit pas deborder de la photo")


func test_le_diplome_a_deux_boutons_et_play_again_a_le_focus() -> void:
	var game := _add_game_playing()
	_finish_all_levels(game, 300)
	await wait_frames(2)
	var replay := _button(game, "FinDuJeu/Boutons/Rejouer")
	assert_eq(replay.text, "Play again")
	assert_eq(_button(game, "FinDuJeu/Boutons/Selection").text, "Mission list")
	assert_eq(game.get_viewport().gui_get_focus_owner(), replay, "Play again doit avoir le focus")


func test_play_again_revient_au_premier_niveau() -> void:
	var game := _add_game_playing()
	_finish_all_levels(game, 300)
	_button(game, "FinDuJeu/Boutons/Rejouer").pressed.emit()
	assert_false(_end_screen(game).visible, "L'ecran de fin doit se cacher")
	assert_eq(_level(game).scene_file_path, Game.LEVELS[0], "Le jeu doit reprendre au niveau 1")


func test_mission_list_ouvre_le_selecteur() -> void:
	var game := _add_game_playing()
	_finish_all_levels(game, 300)
	_button(game, "FinDuJeu/Boutons/Selection").pressed.emit()
	assert_false(_end_screen(game).visible, "L'ecran de fin doit se cacher")
	assert_true(_screen(game, "Selecteur").visible, "Le selecteur doit s'ouvrir")


func test_le_premier_bilan_est_un_record() -> void:
	var game := _add_game_playing()
	_finish_all_levels(game, 300)
	var total := 300 * Game.LEVELS.size()
	assert_eq(_end_screen(game).get_node("Diplome/Record").text, "New record! Best: %d" % total)


func test_un_bilan_plus_faible_garde_le_record_sans_new_record() -> void:
	var game := _add_game_playing()
	_finish_all_levels(game, 300)
	game._unhandled_input(_pressed("restart"))
	_finish_all_levels(game, 100)
	var best := 300 * Game.LEVELS.size()
	assert_string_contains(_end_screen(game).get_node("Diplome/Total").text, str(100 * Game.LEVELS.size()))
	assert_eq(_end_screen(game).get_node("Diplome/Record").text, "Best: %d" % best, "Le record doit rester sans New record")


func test_le_meilleur_total_est_sauvegarde() -> void:
	var game := _add_game_playing()
	_finish_all_levels(game, 300)
	var sequence := LevelSequence.new(Game.LEVELS)
	SaveData.load_into(sequence, EmployeeProfile.new())
	assert_eq(sequence.best_total(), 300 * Game.LEVELS.size(), "Le meilleur total doit etre dans la sauvegarde")


func test_le_diplome_tient_dans_l_ecran() -> void:
	var game := _add_game_in_viewport()
	game.clock_in_delay = 0.0
	_button(game, "MenuPrincipal/Boutons/Jouer").pressed.emit()
	_finish_all_levels(game, 300)
	await wait_seconds(1.5)
	_assert_inside_screen(_end_screen(game))


func test_shred_it_efface_le_meilleur_total() -> void:
	var game := _add_game_playing()
	_finish_all_levels(game, 300)
	_button(game, "FinDuJeu/Boutons/Selection").pressed.emit()
	_show_main_menu(game)
	_shred_button(game).pressed.emit()
	_shred_dialog(game).get_node("Broyer").pressed.emit()
	assert_eq(game._sequence.best_total(), 0, "Le broyeur doit effacer le meilleur total")


# Scenes animees : l'intro apres Clock in, la fin avant le bilan annuel
func _add_game_with_story() -> Node:
	var game := _add_game()
	game.story_enabled = true
	return game


func _story(game: Node) -> Cutscene:
	return game.get_node_or_null(Game.STORY_NODE_NAME)


func test_clock_in_joue_l_intro_avant_le_niveau_1() -> void:
	var game := _add_game_with_story()
	_button(game, "MenuPrincipal/Boutons/Jouer").pressed.emit()
	assert_not_null(_story(game), "L'intro doit se jouer")
	assert_eq(_story(game).scene_file_path, Game.INTRO_SCENE)
	assert_null(_level(game), "Le niveau 1 attend la fin de l'intro")
	assert_false(_screen(game, "MenuPrincipal").visible, "Le menu doit se cacher")
	assert_false(_screen(game, "Fond").visible, "Le fond cache la scene")


func test_la_fin_de_l_intro_lance_le_niveau_1() -> void:
	var game := _add_game_with_story()
	_button(game, "MenuPrincipal/Boutons/Jouer").pressed.emit()
	_story(game).finished.emit()
	await wait_frames(1)
	assert_null(_story(game), "L'intro doit etre retiree")
	assert_eq(_level(game).scene_file_path, Game.LEVELS[0], "Le niveau 1 doit demarrer")


func test_echap_pendant_l_intro_lance_le_niveau_1() -> void:
	var game := _add_game_with_story()
	_button(game, "MenuPrincipal/Boutons/Jouer").pressed.emit()
	_story(game)._unhandled_input(_pressed("ui_cancel"))
	await wait_frames(1)
	assert_null(_story(game), "Echap doit passer l'intro")
	assert_not_null(_level(game), "Le niveau 1 doit demarrer")


func test_l_intro_porte_la_photo_du_badge() -> void:
	var game := _add_game_with_story()
	# Cette photo se gagne a la roue des recompenses
	game._profile.unlock("mug")
	game._choose_icon("mug")
	_button(game, "MenuPrincipal/Boutons/Jouer").pressed.emit()
	assert_string_contains(_story(game).actor_node("player").texture_path(), "/player/mug/", "Le joueur de l'intro a la photo du badge")


func test_le_niveau_1_du_selecteur_n_a_pas_d_intro() -> void:
	var game := _add_game_with_story()
	_open_selector(game)
	_level_button(game, 1).pressed.emit()
	assert_null(_story(game), "Pas d'intro depuis le selecteur")
	assert_eq(_level(game).scene_file_path, Game.LEVELS[0])


func _finish_all_levels_with_story(game: Node, score: int) -> void:
	_button(game, "MenuPrincipal/Boutons/Jouer").pressed.emit()
	_story(game).skip()
	await wait_frames(1)
	_finish_all_levels(game, score)


func test_apres_le_dernier_niveau_la_fin_passe_avant_le_diplome() -> void:
	var game := _add_game_with_story()
	await _finish_all_levels_with_story(game, 300)
	assert_not_null(_story(game), "La fin doit se jouer")
	assert_eq(_story(game).scene_file_path, Game.ENDING_SCENE)
	assert_false(_end_screen(game).visible, "Le diplome attend la fin de la scene")
	_story(game).skip()
	await wait_frames(1)
	assert_null(_story(game), "La fin doit etre retiree")
	assert_true(_end_screen(game).visible, "Le diplome doit s'afficher")
	assert_string_contains(_end_screen(game).get_node("Diplome/Total").text, str(300 * Game.LEVELS.size()))


func test_r_sur_le_diplome_relance_le_niveau_1_sans_intro() -> void:
	var game := _add_game_with_story()
	await _finish_all_levels_with_story(game, 300)
	_story(game).skip()
	await wait_frames(1)
	game._unhandled_input(_pressed("restart"))
	assert_null(_story(game), "Pas d'intro en rejouant depuis le diplome")
	assert_eq(_level(game).scene_file_path, Game.LEVELS[0])


func _key_form(game: Node) -> KeyForm:
	return game.get_node("Interface/Touches")


func _keyboard_button(game: Node) -> Button:
	return _button(game, "MenuPrincipal/Clavier")


func _key_press(keycode: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = true
	return event


func _remap(game: Node, action: String, slot: int, keycode: int) -> void:
	_key_form(game).slot_button(action, slot).pressed.emit()
	_key_form(game)._input(_key_press(keycode))


func test_le_menu_a_un_clavier_au_mur() -> void:
	var game := _add_game()
	var keyboard := _keyboard_button(game)
	assert_true(keyboard is WallDeviceButton, "Le clavier doit etre un objet du mur")
	assert_eq(keyboard.device, "keyboard")
	assert_eq(keyboard.theme_type_variation, &"KeyboardButton")
	assert_eq(keyboard.text, "Remap keys")
	assert_true(keyboard is GlowButton, "Le clavier doit briller au survol")
	assert_eq(keyboard.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND)
	assert_false(_key_form(game).visible, "Le formulaire doit etre cache au depart")


func test_le_clavier_du_mur_ne_cache_rien() -> void:
	var game := _add_game_in_viewport()
	await wait_frames(2)
	var menu := "Interface/MenuPrincipal/"
	var keyboard := _keyboard_button(game).get_global_rect()
	assert_true(Rect2(0, 0, 1152, 560).encloses(keyboard), "Le clavier doit rester sur le mur, au-dessus de la plinthe")
	for path in ["Badge/Carte", "Slogan", "Boutons", "HautParleur", "Decor/Horloge", "Decor/EmployeDuMois", "Decor/Affiche", "Decor/PanneauWC"]:
		assert_false(keyboard.intersects(game.get_node(menu + path).get_global_rect()), "Le clavier ne doit pas chevaucher " + path)


func test_le_clavier_du_mur_ouvre_le_formulaire() -> void:
	var game := _add_game()
	Sfx.played.clear()
	_keyboard_button(game).pressed.emit()
	await wait_frames(2)
	assert_true(_key_form(game).visible, "Le formulaire doit s'ouvrir")
	assert_true(game.get_node("Interface/MenuPrincipal").visible, "Le menu reste visible dessous")
	assert_has(Sfx.played, SoundBank.CLOCK_IN, "Comme les autres objets du mur, la pointeuse sonne")
	for button: Button in [_button(game, "MenuPrincipal/Boutons/Jouer"), _keyboard_button(game), _photo_button(game)]:
		assert_true(button.disabled, button.name + " doit etre inactif sous le formulaire")
	assert_eq(game.get_viewport().gui_get_focus_owner(), _key_form(game).get_node("Boutons/Envoyer"), "Le focus doit etre sur Submit")


func test_echap_ferme_le_formulaire_et_rend_le_focus_au_clavier() -> void:
	var game := _add_game()
	_keyboard_button(game).pressed.emit()
	game._unhandled_input(_pressed("ui_cancel"))
	await wait_frames(2)
	assert_false(_key_form(game).visible, "Echap doit fermer le formulaire")
	assert_false(_keyboard_button(game).disabled, "Le menu doit redevenir actif")
	assert_eq(game.get_viewport().gui_get_focus_owner(), _keyboard_button(game), "Le focus doit revenir au clavier")


func test_submit_ferme_le_formulaire() -> void:
	var game := _add_game()
	_keyboard_button(game).pressed.emit()
	_key_form(game).get_node("Boutons/Envoyer").pressed.emit()
	assert_false(_key_form(game).visible)
	assert_true(game.get_node("Interface/MenuPrincipal").visible, "On revient au menu")


func test_bas_depuis_clock_in_mene_au_clavier() -> void:
	var game := _add_game()
	var play := _button(game, "MenuPrincipal/Boutons/Jouer")
	var keyboard := _keyboard_button(game)
	assert_eq(play.get_node(play.focus_neighbor_bottom), keyboard)
	assert_eq(keyboard.get_node(keyboard.focus_neighbor_top), play)
	assert_eq(keyboard.get_node(keyboard.focus_neighbor_right), play)


func test_la_pause_ouvre_le_formulaire_et_y_revient() -> void:
	var game := _add_game_playing()
	_pause(game)
	var pause_button := _button(game, "Pause/Boutons/Touches")
	assert_eq(pause_button.text, "Keyboard settings")
	assert_lt(pause_button.get_index(), _button(game, "Pause/Boutons/Menu").get_index(), "Go home early reste en dernier, au-dessus du volume")
	pause_button.pressed.emit()
	assert_true(_key_form(game).visible, "La pause doit ouvrir le formulaire")
	assert_false(game.get_node("Interface/MenuPrincipal").visible, "Le menu principal ne s'affiche pas en plein niveau")
	assert_eq(_level(game).process_mode, Node.PROCESS_MODE_DISABLED, "Le niveau reste fige")
	game._unhandled_input(_pressed("ui_cancel"))
	await wait_frames(2)
	assert_false(_key_form(game).visible)
	assert_true(game.get_node("Interface/Pause").visible, "On revient a la pause")
	assert_eq(_level(game).process_mode, Node.PROCESS_MODE_DISABLED, "Le niveau reste en pause")
	assert_eq(game.get_viewport().gui_get_focus_owner(), pause_button, "Le focus revient sur Keyboard settings")


func test_une_touche_changee_sert_au_jeu_et_est_relue_au_lancement() -> void:
	var game := _add_game()
	_keyboard_button(game).pressed.emit()
	_remap(game, "grab_key", 0, KEY_G)
	assert_eq(KeyBindings.label("grab_key"), "G", "La touche doit servir tout de suite")
	KeyBindings.new().apply()
	var next_game := _add_game()
	assert_eq(KeyBindings.label("grab_key"), "G", "La touche doit etre relue au lancement")
	assert_eq(_key_form(next_game).slot_button("grab_key", 0).text, "G")


func test_broyer_son_dossier_garde_les_touches() -> void:
	var game := _add_game()
	_keyboard_button(game).pressed.emit()
	_remap(game, "restart", 0, KEY_T)
	_key_form(game).get_node("Boutons/Envoyer").pressed.emit()
	_shred_button(game).pressed.emit()
	_shred_dialog(game).get_node("Broyer").pressed.emit()
	KeyBindings.new().apply()
	_add_game()
	assert_eq(KeyBindings.label("restart"), "T", "Broyer son dossier ne doit pas toucher aux touches")


func test_changer_une_touche_en_pause_met_a_jour_les_textes_du_niveau() -> void:
	var game := _add_game_playing()
	_pause(game)
	_button(game, "Pause/Boutons/Touches").pressed.emit()
	_remap(game, "restart", 0, KEY_T)
	var help: Label = _level(game).get_node("Interface/MessageGameOver/Aide")
	assert_string_starts_with(help.text, "T:", "L'aide du game over doit nommer la nouvelle touche")


func test_rejouer_en_pause_relance_la_mission() -> void:
	var game := _add_game_playing()
	var frozen := _level(game)
	_pause(game)
	Sfx.played.clear()
	game._unhandled_input(_pressed("restart"))
	var level := _level(game)
	assert_ne(level, frozen, "La mission doit etre rechargee")
	assert_eq(level.scene_file_path, Game.LEVELS[0], "C'est la meme mission")
	assert_eq(level.process_mode, Node.PROCESS_MODE_INHERIT, "La nouvelle mission n'est pas figee")
	assert_false(game.get_node("Interface/Pause").visible, "La pause doit se fermer")
	assert_eq(Sfx.played, [SoundBank.COFFEE_DONE] as Array[String], "La tasse est reposee")


func test_la_touche_rejouer_choisie_relance_la_mission_en_pause() -> void:
	# Le jeu relit les touches sauvegardees a son lancement
	var bindings := KeyBindings.new()
	bindings.assign("restart", 0, KEY_T)
	bindings.save()
	var game := _add_game_playing()
	var frozen := _level(game)
	_pause(game)
	game._unhandled_input(_key_press(KEY_T))
	assert_ne(_level(game), frozen, "T doit relancer la mission")


func test_la_pause_indique_la_touche_pour_rejouer() -> void:
	var game := _add_game_playing()
	_pause(game)
	var help: Label = game.get_node("Interface/Pause/Aide")
	assert_true(help is KeyHintLabel, "L'aide de la pause doit suivre les touches")
	assert_eq(help.text, "R: redo the mission - Esc: back to work")
	_button(game, "Pause/Boutons/Touches").pressed.emit()
	_remap(game, "restart", 0, KEY_T)
	assert_eq(help.text, "T: redo the mission - Esc: back to work", "L'aide suit la nouvelle touche")


func test_l_aide_de_la_pause_tient_sur_la_fiche() -> void:
	var game := _add_game_in_viewport()
	game.clock_in_delay = 0.0
	_button(game, "MenuPrincipal/Boutons/Jouer").pressed.emit()
	_pause(game)
	await wait_frames(3)
	var sheet: Rect2 = game.get_node("Interface/Pause/Fiche").get_global_rect()
	assert_true(Rect2(0, 0, 1152, 648).encloses(sheet), "La fiche de la pause doit tenir dans l'ecran")
	for path in ["Titre", "Boutons", "Son", "Aide"]:
		assert_true(sheet.encloses(game.get_node("Interface/Pause/" + path).get_global_rect()), path + " doit rester sur la fiche")


func test_la_sortie_par_le_placard_est_connectee() -> void:
	var game := _add_game_playing()
	assert_true(_level(game).closet_found.is_connected(_sequence_of(game).record_closet), "Le placard trouve doit prevenir le jeu")


func _sequence_of(game: Node) -> LevelSequence:
	return game._sequence


func test_un_placard_trouve_met_un_balai_sur_le_post_it_et_est_sauvegarde() -> void:
	var game := _add_game_playing()
	_level(game).closet_found.emit()
	_level(game).succeeded.emit(900)
	_level(game).menu_requested.emit()
	assert_true(_level_button(game, 1).get_node("Balai").visible, "Le post-it du niveau 1 montre le balai")
	assert_false(_level_button(game, 2).get_node("Balai").visible, "Pas de balai sur un niveau dont le placard n'est pas trouve")
	var next_game := _add_game()
	_open_selector(next_game)
	assert_true(_level_button(next_game, 1).get_node("Balai").visible, "La decouverte doit etre relue au lancement suivant")
