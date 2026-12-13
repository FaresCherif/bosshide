extends GutTest

# Roue des recompenses dans le jeu : pieces gagnees aux reussites, objet du mur, ecran de la roue,
# tenues verrouillees dans le choix de photo et broyeuse

const GAME_SCENE_PATH := "res://Game.tscn"


func before_each() -> void:
	SaveData.erase()
	SoundSettings.erase()


func after_all() -> void:
	SaveData.erase()
	SoundSettings.erase()


func _add_game() -> Game:
	var scene: PackedScene = load(GAME_SCENE_PATH)
	var game: Game = add_child_autofree(scene.instantiate())
	game.clock_in_delay = 0.0
	game.story_enabled = false
	return game


func _wall_wheel(game: Node) -> Button:
	return game.get_node("Interface/MenuPrincipal/Roue")


func _panel(game: Node) -> RewardWheelPanel:
	return game.get_node("Interface/MenuPrincipal/RoueGrande")


func _level(game: Node) -> Node:
	return game.get_node_or_null("Niveau")


func _cancel() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	return event


# Graine qui fait tomber la roue sur une case du genre voulu, pour les tenues possedees
func _seed_for(kind: String, owned: Array) -> int:
	var list := RewardWheel.segments(owned)
	var rng := RandomNumberGenerator.new()
	for seed in 200:
		rng.seed = seed
		if list[RewardWheel.pick(list, rng)]["kind"] == kind:
			return seed
	return -1


func _loaded_profile() -> EmployeeProfile:
	var profile := EmployeeProfile.new()
	SaveData.load_into(LevelSequence.new(Game.LEVELS), profile)
	return profile


func test_la_roue_est_un_objet_du_mur_qui_montre_le_solde() -> void:
	var game := _add_game()
	var wheel := _wall_wheel(game)
	assert_true(wheel is WallDeviceButton, "La roue est un objet du mur")
	assert_eq(wheel.device, "wheel")
	assert_true(wheel in game._menu_buttons(), "La roue est un choix du menu, inactif avec les autres")
	assert_string_contains(wheel.text, "Rewards")
	assert_string_contains(wheel.text, "0 coins")


func test_la_roue_est_atteinte_au_clavier() -> void:
	var game := _add_game()
	var wheel := _wall_wheel(game)
	var resign: Button = game.get_node("Interface/MenuPrincipal/Boutons/Quitter")
	var photo: Button = game.get_node("Interface/MenuPrincipal/Badge/BoutonPhoto")
	assert_eq(resign.get_node(resign.focus_neighbor_top), wheel, "Haut depuis Resign mene a la roue")
	assert_eq(wheel.get_node(wheel.focus_neighbor_bottom), resign, "Bas depuis la roue revient a Resign")
	assert_eq(photo.get_node(photo.focus_neighbor_right), wheel, "Droite depuis la photo mene a la roue")
	assert_eq(wheel.get_node(wheel.focus_neighbor_right), wheel, "Droite depuis la roue ne file pas sur le volume")


func test_cliquer_la_roue_ouvre_l_ecran_de_la_roue() -> void:
	var game := _add_game()
	assert_false(_panel(game).visible, "L'ecran de la roue est cache au depart")
	Sfx.played.clear()
	_wall_wheel(game).pressed.emit()
	await wait_frames(2)
	assert_has(Sfx.played, SoundBank.CLOCK_IN, "Comme les autres objets du mur, la pointeuse sonne")
	assert_true(_panel(game).visible, "L'ecran de la roue s'ouvre")
	assert_true(game.get_node("Interface/MenuPrincipal").visible, "Le menu reste visible dessous")
	for button in game._menu_buttons():
		assert_true(button.disabled, "%s inactif pendant la roue" % button.name)
	assert_eq(_panel(game).get_node("Solde").text, "0 coins")


func test_la_case_gagnee_reste_grisee_apres_le_lot() -> void:
	var game := _add_game()
	game._profile.earn(100)
	_wall_wheel(game).pressed.emit()
	_panel(game).rng.seed = _seed_for(RewardWheel.OUTFIT, ["classic"])
	var result := _panel(game).spin()
	var wheel: RewardWheelVisual = _panel(game).get_node("Roue")
	var index: int = wheel.segments.map(func(s): return s["id"]).find(result["segment"]["id"])
	assert_false(wheel.segments[index]["owned"], "Pendant la rotation, rien ne trahit le lot")
	_panel(game).skip_spin()
	await wait_seconds(0.5)
	assert_eq(wheel.segments.size(), result["count"], "La case gagnee ne disparait pas")
	assert_eq(wheel.segments[index]["id"], result["segment"]["id"], "Elle reste a sa place")
	assert_true(wheel.segments[index]["owned"], "Elle est marquee gagnee")
	assert_eq(wheel.segment_under_pointer(), index, "La roue ne saute pas")


func test_sans_100_pieces_on_ne_peut_pas_tourner() -> void:
	var game := _add_game()
	game._profile.earn(99)
	_wall_wheel(game).pressed.emit()
	await wait_frames(2)
	assert_true(_panel(game).spin_button.disabled, "Spin est inactif sous 100 pieces")
	assert_eq(_panel(game).get_node("Raison").text, RewardWheel.NOT_ENOUGH)
	assert_eq(game.get_viewport().gui_get_focus_owner(), _panel(game).back_button, "Le focus va sur Back to lobby")
	assert_eq(_panel(game).spin(), {}, "Rien ne se passe")
	assert_eq(game._profile.coins(), 99)


func test_echap_et_back_to_lobby_ferment_la_roue() -> void:
	var game := _add_game()
	_wall_wheel(game).pressed.emit()
	game._unhandled_input(_cancel())
	await wait_frames(2)
	assert_false(_panel(game).visible, "Echap ferme la roue")
	assert_false(_wall_wheel(game).disabled, "Le menu redevient actif")
	assert_eq(game.get_viewport().gui_get_focus_owner(), _wall_wheel(game), "Le focus revient sur la roue du mur")
	_wall_wheel(game).pressed.emit()
	_panel(game).back_button.pressed.emit()
	assert_false(_panel(game).visible, "Back to lobby ferme la roue")


func test_un_tour_paie_100_pieces_et_sauvegarde_tout_de_suite() -> void:
	var game := _add_game()
	game._profile.earn(250)
	_wall_wheel(game).pressed.emit()
	_panel(game).rng.seed = _seed_for(RewardWheel.OUTFIT, ["classic"])
	var result := _panel(game).spin()
	assert_eq(result["segment"]["kind"], RewardWheel.OUTFIT)
	assert_true(_panel(game).is_spinning(), "La roue tourne")
	assert_true(_panel(game).spin_button.disabled, "Pas de second tour pendant la rotation")
	assert_true(_panel(game).back_button.disabled, "Pas de retour pendant la rotation")
	assert_eq(game._profile.coins(), 150)
	assert_string_contains(_wall_wheel(game).text, "150 coins", "Le solde du mur suit")
	var saved := _loaded_profile()
	assert_eq(saved.coins(), 150, "Le tour est sauve avant la fin de la rotation")
	assert_true(saved.owns(result["segment"]["id"]), "La tenue gagnee est sauvee tout de suite")


func test_echap_pendant_la_rotation_ne_ferme_pas() -> void:
	var game := _add_game()
	game._profile.earn(100)
	_wall_wheel(game).pressed.emit()
	_panel(game).spin()
	game._unhandled_input(_cancel())
	assert_true(_panel(game).visible, "On attend le lot")
	_panel(game).skip_spin()
	game._unhandled_input(_cancel())
	assert_false(_panel(game).visible, "Apres le lot, Echap ferme")


func test_la_roue_cliquette_et_s_arrete_sur_le_lot() -> void:
	var game := _add_game()
	game._profile.earn(100)
	_wall_wheel(game).pressed.emit()
	_panel(game).rng.seed = _seed_for(RewardWheel.OUTFIT, ["classic"])
	Sfx.played.clear()
	var result := _panel(game).spin()
	await wait_frames(10)
	assert_has(Sfx.played, SoundBank.WHEEL_TICK, "Les picots cliquettent sous l'aiguille")
	_panel(game).skip_spin()
	var wheel: RewardWheelVisual = _panel(game).get_node("Roue")
	assert_eq(RewardWheel.segment_at(wheel.angle, result["count"]), result["index"], "L'aiguille montre la case gagnee")
	assert_has(Sfx.played, SoundBank.WHEEL_WIN)
	var card: Control = _panel(game).get_node("Resultat")
	assert_true(card.visible, "La carte du lot s'affiche")
	assert_eq(card.get_node("Texte").text, RewardWheel.result_line(result["segment"]))
	assert_eq(card.get_node("Photo").icon_id, result["segment"]["id"], "La photo de la tenue gagnee")
	assert_true(_panel(game).wear_button.visible)


func test_wear_it_met_la_tenue_sur_le_badge() -> void:
	var game := _add_game()
	game._profile.earn(100)
	_wall_wheel(game).pressed.emit()
	_panel(game).rng.seed = _seed_for(RewardWheel.OUTFIT, ["classic"])
	var result := _panel(game).spin()
	_panel(game).skip_spin()
	await wait_frames(2)
	assert_eq(game.get_viewport().gui_get_focus_owner(), _panel(game).wear_button, "Le focus va sur Wear it")
	Sfx.played.clear()
	_panel(game).wear_button.pressed.emit()
	var id: String = result["segment"]["id"]
	assert_eq(game.get_node("Interface/MenuPrincipal/Badge/Photo").icon_id, id, "Le badge porte la tenue")
	assert_eq(game._profile.icon_id(), id)
	assert_eq(_loaded_profile().icon_id(), id, "Le choix est sauve")
	assert_eq(Sfx.played, [SoundBank.PHOTO_SNAP] as Array[String], "Clic-clac de la photo, sans clic en plus")
	assert_true(_panel(game).wear_button.disabled, "Deja portee")


func test_une_case_blague_n_a_pas_de_tenue() -> void:
	var game := _add_game()
	game._profile.earn(100)
	_wall_wheel(game).pressed.emit()
	await wait_frames(2)
	_panel(game).rng.seed = _seed_for(RewardWheel.JOKE, ["classic"])
	Sfx.played.clear()
	var result := _panel(game).spin()
	await wait_frames(2)
	assert_eq(_panel(game).get_node("Solde").text, "0 coins", "Pendant la rotation, le remboursement ne trahit pas le lot")
	assert_string_contains(_wall_wheel(game).text, "0 coins", "Le mur non plus")
	assert_null(game.get_viewport().gui_get_focus_owner(), "Rien n'a le focus pendant la rotation")
	_panel(game).skip_spin()
	assert_eq(_panel(game).get_node("Solde").text, RewardWheel.balance_line(result["segment"]["refund"]), "Le remboursement apparait a l'arret")
	assert_string_contains(_wall_wheel(game).text, RewardWheel.balance_line(result["segment"]["refund"]))
	assert_has(Sfx.played, SoundBank.WHEEL_JOKE)
	assert_false(_panel(game).wear_button.visible, "Rien a porter")
	assert_false(_panel(game).get_node("Resultat/Photo").visible)
	assert_true(_panel(game).get_node("Resultat/Blague").visible, "Le lot blague est dessine")
	assert_eq(game._profile.coins(), result["segment"]["refund"])
	assert_eq(game._profile.owned(), ["classic"])


func test_quand_tout_est_gagne_spin_est_inactif() -> void:
	var game := _add_game()
	for icon in EmployeeProfile.ICONS:
		game._profile.unlock(icon["id"])
	game._profile.earn(500)
	_wall_wheel(game).pressed.emit()
	assert_true(_panel(game).spin_button.disabled)
	assert_eq(_panel(game).get_node("Raison").text, RewardWheel.ALL_CLAIMED)
	assert_true(_panel(game).get_node("Epuise").visible, "Un tampon ALL CLAIMED sur la roue")
	assert_eq(_panel(game).get_node("Statut").text, RewardWheelPanel.ALL_CLAIMED_TEXT, "Plus de lot mystere")
	assert_false(_panel(game).get_node("Resultat").visible)


func test_les_tenues_pas_gagnees_sont_verrouillees_dans_le_choix_de_photo() -> void:
	var game := _add_game()
	game._profile.unlock("hacker")
	game.get_node("Interface/MenuPrincipal/Badge/BoutonPhoto").pressed.emit()
	var icons: GridContainer = game.get_node("Interface/MenuPrincipal/ChoixPhoto/Icones")
	assert_eq(icons.get_child_count(), 14, "Une photo par tenue")
	for button: Button in icons.get_children():
		var owned: bool = button.name in ["classic", "hacker"]
		assert_false(button.disabled, "%s : atteignable au clavier, meme verrouillee" % button.name)
		assert_eq(button.get_node("Tampon").visible, not owned, "%s : tampon LOCKED si verrouillee" % button.name)
	Sfx.played.clear()
	icons.get_node("tie").pressed.emit()
	assert_eq(game._profile.icon_id(), "classic", "Une tenue verrouillee ne se porte pas")
	assert_eq(Sfx.played, [SoundBank.CODE_WRONG] as Array[String], "Le buzzer, sans clic ni photo")
	assert_true(game.get_node("Interface/MenuPrincipal/ChoixPhoto").visible, "Le choix reste ouvert")
	assert_string_contains(game.get_node("Interface/MenuPrincipal/ChoixPhoto/Note").text, "Middle Manager is locked", "La note explique ou la gagner")
	await wait_seconds(Game.PICKER_LOCKED_NOTE_TIME + 0.2)
	assert_eq(game.get_node("Interface/MenuPrincipal/ChoixPhoto/Note").text, Game.PICKER_NOTE, "La note redevient normale")
	icons.get_node("hacker").pressed.emit()
	assert_eq(game._profile.icon_id(), "hacker", "Une tenue gagnee se porte")


func test_le_tampon_locked_et_les_noms_tiennent_dans_les_post_its() -> void:
	var size := Vector2i(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"))
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = size
	var game: Game = load(GAME_SCENE_PATH).instantiate()
	game.story_enabled = false
	viewport.add_child(game)
	await wait_frames(1)
	game._open_photo_picker()
	await wait_frames(2)
	var icons: GridContainer = game.get_node("Interface/MenuPrincipal/ChoixPhoto/Icones")
	for button: Button in icons.get_children():
		var post_it := button.get_global_rect()
		var stamp: Label = button.get_node("Tampon")
		# Coins du tampon tourne
		var xform := stamp.get_global_transform()
		for corner in [Vector2.ZERO, Vector2(stamp.size.x, 0), stamp.size, Vector2(0, stamp.size.y)]:
			assert_true(post_it.grow(1).has_point(xform * corner), "%s : le tampon LOCKED reste sur le post-it" % button.name)
		var name_label: Label = button.get_node("Nom")
		assert_true(post_it.encloses(name_label.get_global_rect()), "%s : le nom reste sur le post-it (%s dans %s)" % [button.name, name_label.get_global_rect(), post_it])
		var font := name_label.get_theme_font("font")
		var width := font.get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_label.get_theme_font_size("font_size")).x
		assert_lte(width, name_label.size.x, "%s : le nom tient en entier" % button.name)


func test_une_reussite_rapporte_des_pieces_et_la_moitie_au_rejeu() -> void:
	var game := _add_game()
	game.get_node("Interface/MenuPrincipal/Boutons/Jouer").pressed.emit()
	_level(game).succeeded.emit(800)
	var line: Label = _level(game).get_node("Interface/MessageSucces/Pieces")
	assert_true(line.visible, "Le ticket imprime les pieces")
	assert_eq(line.text, "+45 coins", "800 points au niveau 1 : 40 + 5")
	assert_eq(game._profile.coins(), 45)
	_level(game).restart_requested.emit()
	_level(game).succeeded.emit(800)
	line = _level(game).get_node("Interface/MessageSucces/Pieces")
	assert_eq(line.text, RewardWheel.coins_line(22, true), "Un niveau deja reussi paie la moitie")
	assert_eq(game._profile.coins(), 67)
	assert_eq(_loaded_profile().coins(), 67, "Les pieces sont sauvees")
	assert_string_contains(_wall_wheel(game).text, "67 coins")


func test_la_broyeuse_efface_pieces_et_tenues() -> void:
	var game := _add_game()
	game._profile.earn(300)
	game._profile.unlock("chef")
	game._profile.select("chef")
	game._save()
	game.get_node("Interface/MenuPrincipal/Boutons/Broyeuse").pressed.emit()
	game.get_node("Interface/MenuPrincipal/ConfirmationBroyage/Broyer").pressed.emit()
	assert_eq(game._profile.coins(), 0)
	assert_eq(game._profile.owned(), ["classic"])
	assert_string_contains(_wall_wheel(game).text, "0 coins", "Le mur montre le solde efface")


func test_l_ecran_de_la_roue_tient_dans_l_ecran() -> void:
	var size := Vector2i(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"))
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = size
	var game: Game = load(GAME_SCENE_PATH).instantiate()
	game.story_enabled = false
	viewport.add_child(game)
	game._profile.earn(100)
	await wait_frames(1)
	game._open_wheel()
	game._wheel_panel.spin()
	game._wheel_panel.skip_spin()
	await wait_frames(20)
	var bounds := Rect2(Vector2.ZERO, Vector2(size))
	for node in _panel(game).find_children("*", "Control", true, false):
		var control := node as Control
		if control.is_visible_in_tree():
			assert_true(bounds.encloses(control.get_global_rect()), "%s doit rester dans l'ecran : %s" % [control.name, control.get_global_rect()])
	var sheet: Rect2 = _panel(game).get_node("Fiche").get_global_rect()
	for path in ["Roue", "Solde", "Tourner", "Raison", "Statut", "Resultat", "Retour"]:
		assert_true(sheet.encloses(_panel(game).get_node(path).get_global_rect()), path + " doit etre sur la feuille")
	var wall: Button = _wall_wheel(game)
	for other in ["Badge/Carte", "Decor/Affiche", "Boutons"]:
		assert_false(wall.get_global_rect().intersects(game.get_node("Interface/MenuPrincipal/" + other).get_global_rect()), "La roue du mur ne chevauche pas " + other)


func test_echap_pendant_la_revelation_ne_ferme_pas() -> void:
	var game := _add_game()
	game._profile.earn(100)
	_wall_wheel(game).pressed.emit()
	_panel(game).spin()
	_panel(game).skip_rotation()
	game._unhandled_input(_cancel())
	assert_true(_panel(game).visible, "On regarde le lot jusqu'au bout")
	_panel(game).skip_reveal()
	game._unhandled_input(_cancel())
	assert_false(_panel(game).visible)


func test_les_post_its_montrent_la_rarete() -> void:
	var size := Vector2i(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"))
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = size
	var game: Game = load(GAME_SCENE_PATH).instantiate()
	game.story_enabled = false
	viewport.add_child(game)
	await wait_frames(1)
	game._open_photo_picker()
	await wait_frames(3)
	var icons: Node = game.get_node("Interface/MenuPrincipal/ChoixPhoto/Icones")
	assert_false(icons.get_node("classic/Rarete").visible, "The Classic n'a pas de rarete")
	for id in ["tie", "mug", "chef", "alien"]:
		var post_it: Control = icons.get_node(id)
		var band: Label = post_it.get_node("Rarete")
		var tier := Rarity.of(id)
		assert_true(band.visible, id + " montre sa rarete")
		assert_eq(band.text, Rarity.label(tier))
		assert_eq(band.get_meta(&"tier"), tier)
		assert_true(post_it.get_global_rect().grow(0.5).encloses(band.get_global_rect()), id + " : le bandeau tient dans le post-it")
		assert_false(band.get_global_rect().intersects(post_it.get_node("Nom").get_global_rect()), id + " : le bandeau ne couvre pas le nom")


# La roue est mise en avant a chaque reussite : son bouton toujours, une notification si un tour est payable
func _offer(game: Node) -> Button:
	return _level(game).get_node("Interface/MessageSucces/Roue")


func test_une_reussite_montre_la_roue_avec_une_notification_si_un_tour_est_payable() -> void:
	var game := _add_game()
	game._profile.earn(80)
	game.get_node("Interface/MenuPrincipal/Boutons/Jouer").pressed.emit()
	_level(game).succeeded.emit(800)
	var offer := _offer(game)
	assert_true(offer.visible, "Le bouton de la roue est sur l'ecran de reussite")
	assert_true(offer.get_node("Notification").visible, "80 + 45 = 125 pieces : un tour est payable")
	assert_true(offer.get_node("PostIt").visible)
	assert_string_contains(offer.text, "125 coins", "Le solde est sur la roue")


func test_sans_assez_de_pieces_la_roue_n_a_pas_de_notification() -> void:
	var game := _add_game()
	game.get_node("Interface/MenuPrincipal/Boutons/Jouer").pressed.emit()
	_level(game).succeeded.emit(800)
	var offer := _offer(game)
	assert_true(offer.visible, "Le bouton reste la")
	assert_false(offer.get_node("Notification").visible, "45 pieces : pas assez pour un tour")
	assert_false(offer.get_node("PostIt").visible)


func test_le_bouton_de_la_roue_ouvre_la_roue_au_dessus_du_menu() -> void:
	var game := _add_game()
	game._profile.earn(200)
	game.get_node("Interface/MenuPrincipal/Boutons/Jouer").pressed.emit()
	_level(game).succeeded.emit(800)
	_offer(game).pressed.emit()
	await wait_frames(2)
	assert_null(_level(game), "Le niveau est decharge")
	assert_eq(game._screen, Game.Screen.WHEEL, "L'ecran de la roue est ouvert")
	assert_true(_panel(game).visible)
	assert_true(game.get_node("Interface/MenuPrincipal").visible, "Par-dessus le menu")
