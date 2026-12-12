extends GutTest

# Ecran de la roue seul, sans le jeu

const SCENE_PATH := "res://ui/reward_wheel_panel.tscn"


func _add_panel(coins: int, owned: Array = []) -> RewardWheelPanel:
	var panel: RewardWheelPanel = add_child_autofree(load(SCENE_PATH).instantiate())
	var profile := EmployeeProfile.new()
	profile.earn(coins)
	for id: String in owned:
		profile.unlock(id)
	panel.setup(profile)
	panel.open()
	return panel


func test_la_scene_s_instancie_et_ses_boutons_sont_branches() -> void:
	var panel := _add_panel(0)
	assert_true(panel.spin_button.pressed.is_connected(panel.spin))
	assert_true(panel.wear_button.pressed.is_connected(panel._wear))
	assert_true(panel.back_button.pressed.is_connected(panel._close))
	assert_eq(panel.get_node("Titre").text, RewardWheel.TITLE)
	assert_eq(panel.spin_button.text, RewardWheel.SPIN_LABEL)
	assert_false(panel.get_node("Resultat").visible, "Pas de carte du lot avant le premier tour")
	assert_eq(panel.get_node("Statut").text, RewardWheelPanel.MYSTERY_TEXT, "Le lot reste un mystere")


func test_la_roue_montre_une_case_par_lot() -> void:
	var panel := _add_panel(0)
	var wheel: RewardWheelVisual = panel.get_node("Roue")
	assert_eq(wheel.segments, RewardWheel.segments(["classic"]))


func test_back_to_lobby_previent_le_jeu() -> void:
	var panel := _add_panel(0)
	watch_signals(panel)
	panel.back_button.pressed.emit()
	assert_signal_emitted(panel, "closed")


func test_un_tour_previent_le_jeu_pour_sauvegarder() -> void:
	var panel := _add_panel(100)
	watch_signals(panel)
	panel.spin()
	assert_signal_emitted(panel, "changed")
	panel.back_button.pressed.emit()
	assert_signal_not_emitted(panel, "closed", "Pas de retour pendant la rotation")


func test_une_tenue_gagnee_garde_sa_case_grisee_avec_une_coche() -> void:
	var panel := _add_panel(0, ["tie"])
	var wheel: RewardWheelVisual = panel.get_node("Roue")
	assert_eq(wheel.segments.size(), RewardWheel.WHEEL_ORDER.size(), "Aucune case ne disparait")
	var index: int = wheel.segments.map(func(s): return s["id"]).find("tie")
	assert_true(wheel.segments[index]["owned"], "La case de la tenue gagnee est marquee")
	assert_eq(wheel.segments[index]["weight"], 0, "Elle n'est plus jamais tiree")
	assert_eq(wheel.icons()[index].modulate, RewardWheelVisual.OWNED_ICON_TINT, "Son icone est estompee")
	var other: int = wheel.segments.map(func(s): return s["id"]).find("mug")
	assert_eq(wheel.icons()[other].modulate, Color.WHITE, "Une tenue a gagner garde son icone nette")


func test_les_autres_cases_gardent_place_et_couleur_quand_on_gagne() -> void:
	var before := RewardWheel.segments(["classic"])
	var after := RewardWheel.segments(["classic", "tie"])
	var colors_before := RewardWheelVisual.colors_for(before)
	var colors_after := RewardWheelVisual.colors_for(after)
	for i in before.size():
		assert_eq(before[i]["id"], after[i]["id"], "Meme ordre")
		if before[i]["id"] != "tie":
			assert_eq(colors_before[i], colors_after[i], "%s garde sa couleur" % before[i]["id"])
	var tie: int = after.map(func(s): return s["id"]).find("tie")
	assert_ne(colors_after[tie], colors_before[tie], "La case gagnee se grise")


# Toutes les tenues sauf celle-ci : la roue n'a plus qu'elle et les blagues
func _all_but(id: String) -> Array:
	return EmployeeProfile.ICONS.map(func(icon): return icon["id"]).filter(func(other): return other != id)


# Graine qui fait tomber la roue sur la tenue id, pour les tenues possedees
func _seed_for_outfit(id: String, owned: Array) -> int:
	var list := RewardWheel.segments(owned)
	var rng := RandomNumberGenerator.new()
	for seed in 500:
		rng.seed = seed
		if list[RewardWheel.pick(list, rng)]["id"] == id:
			return seed
	return -1


func _win(id: String) -> RewardWheelPanel:
	var owned := _all_but(id)
	var panel := _add_panel(100, owned)
	panel.rng.seed = _seed_for_outfit(id, owned)
	var result := panel.spin()
	assert_eq(result["segment"]["id"], id, "La graine donne " + id)
	return panel


func test_seule_la_moitie_haute_de_la_roue_est_dessinee() -> void:
	var panel := _add_panel(0)
	var wheel: RewardWheelVisual = panel.get_node("Roue")
	assert_true(wheel.top_only, "Grande roue coupee par le bas")
	assert_true(wheel.clip_contents, "La moitie basse est coupee")
	assert_eq(wheel.wheel_center(), Vector2(wheel.size.x / 2.0, wheel.size.y), "Le centre est au milieu du bord bas")
	var outer := wheel.wheel_radius() + RewardWheelVisual.RIM_WIDTH
	assert_true(outer <= wheel.size.x / 2.0, "La roue tient en largeur")
	assert_true(wheel.top_y() >= RewardWheelVisual.POINTER_ROOM - 0.01, "L'aiguille tient au-dessus de la tranche")
	assert_gt(wheel.wheel_radius(), 300.0, "Une grande roue")


func test_les_cases_prennent_la_couleur_de_leur_rarete() -> void:
	var list := RewardWheel.segments(["classic", "hacker"])
	var colors := RewardWheelVisual.colors_for(list)
	for i in list.size():
		var segment: Dictionary = list[i]
		var base: Color
		if segment["kind"] == RewardWheel.JOKE:
			base = RewardWheelVisual.JOKE_COLORS[segment["id"]]
		else:
			base = Rarity.color(segment["rarity"])
		if segment["owned"]:
			assert_eq(colors[i], base.lerp(RewardWheelVisual.OWNED_GREY, RewardWheelVisual.OWNED_MIX), "%s gagnee est grisee" % segment["id"])
		else:
			assert_eq(colors[i], base, "%s a la couleur franche de sa rarete" % segment["id"])


func test_le_son_du_gain_depend_de_la_rarete() -> void:
	assert_eq(RewardWheelPanel.win_sound(Rarity.COMMON), [SoundBank.WHEEL_WIN, 1.0])
	assert_eq(RewardWheelPanel.win_sound(Rarity.RARE)[0], SoundBank.WHEEL_WIN)
	assert_gt(RewardWheelPanel.win_sound(Rarity.RARE)[1], 1.0, "Rare : le carillon plus aigu")
	assert_eq(RewardWheelPanel.win_sound(Rarity.EPIC)[0], SoundBank.WHEEL_EPIC)
	assert_eq(RewardWheelPanel.win_sound(Rarity.LEGENDARY)[0], SoundBank.WHEEL_LEGENDARY)
	assert_eq(RewardWheelPanel.win_sound("")[0], SoundBank.WHEEL_JOKE, "Une blague")


func test_le_fond_s_assombrit_pendant_la_rotation_et_la_revelation() -> void:
	var panel := _add_panel(100)
	var shade: Control = panel.get_node("Obscurite")
	assert_eq(shade.modulate.a, 0.0, "Fond clair au repos")
	Sfx.played.clear()
	panel.spin()
	assert_has(Sfx.played, SoundBank.WHEEL_DRUMROLL, "Roulement pendant la rotation")
	assert_eq(panel.get_node("Statut").text, RewardWheelPanel.SPINNING_TEXT)
	await wait_seconds(RewardWheelPanel.DARKEN_DURATION + 0.1)
	assert_almost_eq(shade.modulate.a, 1.0, 0.01, "Fond sombre pendant la rotation")
	panel.skip_rotation()
	assert_true(panel.is_busy(), "La revelation est en cours")
	assert_true(panel.get_node("Resultat").visible, "La carte du lot apparait")
	assert_true(panel.back_button.disabled, "Pas de retour pendant la revelation")
	assert_true(panel.spin_button.disabled, "Pas de nouveau tour pendant la revelation")
	await wait_frames(2)
	assert_null(get_viewport().gui_get_focus_owner(), "Pas encore de focus")
	assert_almost_eq(shade.modulate.a, 1.0, 0.01, "Toujours sombre pendant les effets")
	panel.skip_reveal()
	assert_false(panel.is_busy())
	await wait_seconds(RewardWheelPanel.DARKEN_DURATION + 0.1)
	assert_eq(shade.modulate.a, 0.0, "Le fond s'eclaircit quand on peut rejouer")
	assert_false(panel.back_button.disabled)


func test_la_revelation_dure_selon_la_rarete() -> void:
	var panel := _win("tie")
	panel.skip_rotation()
	await wait_seconds(Rarity.effect_for(Rarity.COMMON)["duration"] + 0.2)
	assert_false(panel.is_busy(), "Fin de la revelation Common apres sa duree")


func test_une_legendary_a_son_tampon_ses_rayons_et_le_plus_de_confettis() -> void:
	var panel := _win("hacker")
	Sfx.played.clear()
	panel.skip_rotation()
	var tier_label: Label = panel.get_node("Resultat/Rarete")
	assert_eq(tier_label.text, "LEGENDARY")
	assert_eq(tier_label.get_theme_color("font_color"), Rarity.color(Rarity.LEGENDARY), "Etiquette a la couleur de la rarete")
	assert_true(panel.get_node("TamponLegendaire").visible, "Tampon LEGENDARY!")
	assert_eq(panel.get_node("TamponLegendaire").text, Rarity.STAMP_TEXT)
	assert_true(panel.get_node("CadreRayons/Rayons").visible, "Rayons dores derriere la carte")
	assert_has(Sfx.played, SoundBank.WHEEL_LEGENDARY)
	var confetti: PrizeConfetti = panel.get_node("Confettis")
	assert_eq(confetti.show.spawned(), Rarity.effect_for(Rarity.LEGENDARY)["confetti"])
	await wait_seconds(0.8)
	assert_gt(confetti.show.pieces().size(), 0, "Des confettis a l'ecran")


func test_une_common_n_a_que_des_confettis() -> void:
	var panel := _win("tie")
	Sfx.played.clear()
	panel.skip_rotation()
	assert_eq(panel.get_node("Resultat/Rarete").text, "COMMON")
	assert_false(panel.get_node("TamponLegendaire").visible, "Pas de tampon")
	assert_false(panel.get_node("CadreRayons/Rayons").visible, "Pas de rayons")
	assert_has(Sfx.played, SoundBank.WHEEL_WIN)
	assert_eq(panel.get_node("Confettis").show.spawned(), Rarity.effect_for(Rarity.COMMON)["confetti"], "Quelques confettis")


func test_une_blague_n_a_ni_rarete_ni_effet() -> void:
	var owned := _all_but("hacker")
	var panel := _add_panel(100, owned)
	var list := RewardWheel.segments(owned)
	var rng := RandomNumberGenerator.new()
	for seed in 500:
		rng.seed = seed
		if list[RewardWheel.pick(list, rng)]["kind"] == RewardWheel.JOKE:
			panel.rng.seed = seed
			break
	panel.spin()
	panel.skip_rotation()
	assert_false(panel.get_node("Resultat/Rarete").visible, "Pas d'etiquette")
	assert_eq(panel.get_node("Confettis").show.spawned(), 0, "Pas de confettis")


func test_un_nouveau_tour_efface_le_lot_precedent() -> void:
	# Il reste une autre tenue a gagner apres The Hacker
	var owned := _all_but("hacker").filter(func(id): return id != "alien")
	var panel := _add_panel(100, owned)
	panel.rng.seed = _seed_for_outfit("hacker", owned)
	assert_eq(panel.spin()["segment"]["id"], "hacker")
	panel.skip_rotation()
	assert_true(panel.get_node("TamponLegendaire").visible)
	panel.skip_reveal()
	panel._profile.earn(100)
	panel._refresh()
	panel.spin()
	assert_false(panel.get_node("Resultat").visible, "La carte se cache pendant la rotation")
	assert_false(panel.get_node("TamponLegendaire").visible)
	assert_false(panel.get_node("CadreRayons/Rayons").visible)


func test_le_tampon_et_les_rayons_s_effacent_a_la_fin_de_la_revelation() -> void:
	var panel := _win("hacker")
	panel.skip_spin()
	await wait_seconds(RewardWheelPanel.RAYS_FADE + 0.15)
	assert_false(panel.get_node("TamponLegendaire").visible, "Le tampon ne reste pas sur la roue")
	assert_false(panel.get_node("CadreRayons/Rayons").visible)


func test_au_repos_la_roue_reste_immobile() -> void:
	var panel := _add_panel(0)
	var wheel: RewardWheelVisual = panel.get_node("Roue")
	var before := wheel.angle
	await wait_seconds(0.3)
	assert_eq(wheel.angle, before, "La roue ne tourne pas toute seule")
	assert_false(wheel.spinning, "Les ampoules restent allumees")


func test_chaque_case_a_son_icone_droite_pres_du_bord() -> void:
	var panel := _add_panel(0)
	var wheel: RewardWheelVisual = panel.get_node("Roue")
	var icons := wheel.icons()
	assert_eq(icons.size(), wheel.segments.size(), "Une icone par case")
	for i in icons.size():
		var icon := icons[i]
		var segment: Dictionary = wheel.segments[i]
		if segment["kind"] == RewardWheel.JOKE:
			assert_true(icon is JokePrizeIcon, "Le dessin de la blague")
			assert_eq((icon as JokePrizeIcon).prize, segment["id"])
		else:
			assert_true(icon is OutfitPortrait, "Le portrait en couleur de la tenue")
			assert_eq((icon as OutfitPortrait).icon_id, segment["id"])
			assert_true((icon as OutfitPortrait).round, "Decoupe en rond")
		assert_eq(icon.rotation, 0.0, "L'icone reste droite")
		assert_eq(icon.visible, wheel.slice_fade(i) > 0.0, "Cachee seulement contre la coupe")
		var center := icon.position + icon.size / 2.0
		var middle := wheel.slice_start(i) + TAU / wheel.segments.size() / 2.0
		assert_almost_eq(center, wheel.project(middle, wheel.wheel_radius() * RewardWheelVisual.ICON_AT), Vector2(0.5, 0.5), "Pres du bord, sur la face inclinee")
		assert_eq(icon.scale, Vector2(1, RewardWheelVisual.TILT), "Couchee sur la face")
	# Pas de texte sur les cases : rien ne saute pendant la rotation
	for child in wheel.get_children():
		assert_false(child is Label, "Aucun nom sur la roue")


func test_une_icone_s_estompe_avant_la_coupe_du_bas() -> void:
	var panel := _add_panel(0)
	var wheel: RewardWheelVisual = panel.get_node("Roue")
	var count := wheel.segments.size()
	# La case 0 sous l'aiguille, en haut : nette ; une case a l'horizontale : cachee
	wheel.angle = -TAU / count / 2.0
	assert_eq(wheel.slice_fade(0), 1.0)
	var side := int(count / 4.0)
	wheel.angle = -TAU / count * (side + 0.5) + PI / 2.0
	assert_eq(wheel.slice_fade(side), 0.0, "Une icone contre la coupe est cachee")
	assert_false(wheel.icons()[side].visible)
	for i in count:
		var icon := wheel.icons()[i]
		if icon.visible:
			assert_true(icon.get_rect().end.y <= wheel.size.y, "Une icone visible ne passe pas sous la coupe")


func test_les_icones_suivent_la_roue_sans_tourner() -> void:
	var panel := _add_panel(0)
	var wheel: RewardWheelVisual = panel.get_node("Roue")
	wheel.angle += 1.0
	for i in wheel.icons().size():
		var icon := wheel.icons()[i]
		assert_almost_eq(icon.position + icon.size / 2.0, wheel.icon_center(i), Vector2(0.01, 0.01), "L'icone %d suit sa case" % i)
		assert_eq(icon.rotation, 0.0)


func test_le_nom_de_la_case_sous_l_aiguille_s_affiche_au_dessus() -> void:
	var panel := _add_panel(0)
	var wheel: RewardWheelVisual = panel.get_node("Roue")
	var pointer_name: Label = panel.get_node("Pointe")
	var segment: Dictionary = wheel.segments[wheel.segment_under_pointer()]
	assert_eq(pointer_name.text, segment["name"])
	assert_eq(pointer_name.get_theme_color("font_color"), Rarity.color(segment["rarity"]), "A la couleur de sa rarete")
	assert_true(pointer_name.position.y + pointer_name.size.y <= wheel.position.y + 0.5, "Au-dessus de la roue")


func test_le_nom_sous_l_aiguille_marque_une_tenue_gagnee() -> void:
	var panel := _win("tie")
	panel.skip_spin()
	assert_eq(panel.get_node("Pointe").text, EmployeeProfile.icon_name("tie") + RewardWheelPanel.OWNED_SUFFIX)


func test_les_ampoules_font_un_chenillard_pendant_la_rotation() -> void:
	var panel := _win("tie")
	var wheel: RewardWheelVisual = panel.get_node("Roue")
	assert_true(wheel.spinning, "Chenillard pendant la rotation")
	panel.skip_rotation()
	assert_false(wheel.spinning, "Ampoules fixes a l'arret")


func test_un_seul_reflet_fait_le_tour_de_la_roue() -> void:
	var wheel: RewardWheelVisual = autofree(RewardWheelVisual.new())
	wheel.segments = RewardWheel.segments(["classic"])
	# Le reflet est commun a toute la roue et tourne avec elle
	var shine := wheel.shine_angle()
	wheel.angle += 1.0
	assert_almost_eq(wheel.shine_angle() - shine, 1.0, 0.05, "Le reflet suit la roue")


func test_le_projecteur_epouse_la_roue() -> void:
	var panel := _add_panel(100)
	panel.spin()
	var wheel: RewardWheelVisual = panel.get_node("Roue")
	var shade: ColorRect = panel.get_node("Obscurite")
	var material := shade.material as ShaderMaterial
	var offset := wheel.position - shade.position
	var apex: Vector2 = material.get_shader_parameter("apex")
	var back: Vector2 = material.get_shader_parameter("back_center")
	var radii: Vector2 = material.get_shader_parameter("radii")
	assert_almost_eq(apex.x, offset.x + wheel.wheel_center().x, 0.5, "Le faisceau est centre sur la roue")
	assert_lt(apex.y, 0.0, "Il vient d'au-dessus de l'ecran")
	assert_eq(back, offset + wheel.back_center())
	assert_eq(material.get_shader_parameter("face_center"), offset + wheel.wheel_center())
	assert_almost_eq(radii.x, wheel.outer_radii().x + RewardWheelPanel.BEAM_MARGIN, 0.01, "Juste la roue et une petite marge")
	# Le cone touche l'ellipse du dos sans la couper : le point de contact est sur l'ellipse
	var spread: float = material.get_shader_parameter("spread")
	var tangent_y: float = material.get_shader_parameter("tangent_y")
	assert_lt(tangent_y, back.y, "Contact au-dessus du centre")
	var contact := Vector2(apex.x + spread * (tangent_y - apex.y), tangent_y)
	var on_ellipse := pow((contact.x - back.x) / radii.x, 2) + pow((contact.y - back.y) / radii.y, 2)
	assert_almost_eq(on_ellipse, 1.0, 0.001, "Le bord du cone est tangent a la roue")


func test_la_derniere_tenue_n_est_pas_trahie_pendant_la_rotation() -> void:
	var panel := _win("hacker")
	assert_ne(panel.get_node("Raison").text, RewardWheel.ALL_CLAIMED, "Rien ne dit encore que tout est gagne")
	assert_false(panel.displayed_owned().has("hacker"))
	panel.skip_spin()
	assert_eq(panel.get_node("Raison").text, RewardWheel.ALL_CLAIMED, "A l'arret, tout est gagne")


func test_les_confettis_tombent_sur_la_feuille() -> void:
	var panel := _win("mug")
	panel.skip_rotation()
	var confetti: PrizeConfetti = panel.get_node("Confettis")
	var sheet: Control = panel.get_node("Fiche")
	var rect := Rect2(sheet.position - confetti.position, sheet.size)
	for i in 30:
		confetti.show.update(1.0 / 30.0)
	var pieces := confetti.show.pieces()
	assert_gt(pieces.size(), 0)
	for piece: Dictionary in pieces:
		var x: float = piece["position"].x
		assert_true(x >= rect.position.x - ConfettiShow.SWAY and x <= rect.end.x + ConfettiShow.SWAY, "Un confetti reste au-dessus de la feuille")
		assert_true(piece["position"].y < rect.position.y + 1.0 * ConfettiShow.FALL_SPEED.y, "Il part du haut")


func test_les_rayons_sont_coupes_par_la_feuille() -> void:
	var panel := _add_panel(0)
	var frame: Control = panel.get_node("CadreRayons")
	var sheet: Control = panel.get_node("Fiche")
	assert_true(frame.clip_contents, "Les rayons ne sortent pas du cadre")
	assert_eq(frame.get_rect(), sheet.get_rect(), "Le cadre est la feuille")
	var rays: Control = panel.get_node("CadreRayons/Rayons")
	var wheel: RewardWheelVisual = panel.get_node("Roue")
	assert_almost_eq(frame.position + rays.position + rays.size / 2.0, wheel.position + wheel.wheel_center(), Vector2(1, 1), "Le soleil part du moyeu")
	assert_lt(frame.get_index(), wheel.get_index(), "Les rayons passent derriere la roue")


func test_le_focus_reste_sur_les_boutons_de_la_roue() -> void:
	var panel := _add_panel(100)
	var spin := panel.spin_button
	var back := panel.back_button
	assert_eq(spin.find_valid_focus_neighbor(SIDE_RIGHT), back, "Droite depuis Spin : Back to lobby")
	assert_eq(spin.find_valid_focus_neighbor(SIDE_LEFT), back)
	assert_eq(back.find_valid_focus_neighbor(SIDE_LEFT), spin, "Gauche depuis Back : Spin")
	for button: Button in [spin, back]:
		for side in [SIDE_TOP, SIDE_BOTTOM]:
			assert_eq(button.find_valid_focus_neighbor(side), button, "%s ne sort pas de la roue" % button.name)
	assert_eq(back.find_valid_focus_neighbor(SIDE_RIGHT), back)
	assert_eq(spin.find_next_valid_focus(), back, "Tab passe a Back")
	assert_eq(back.find_next_valid_focus(), spin, "Puis revient a Spin")
	assert_eq(spin.find_prev_valid_focus(), back)


func test_wear_it_s_atteint_par_le_bas_puis_revient_a_spin() -> void:
	# Il reste une tenue et assez de pieces apres le tour : Spin reste actif
	var owned := _all_but("tie").filter(func(id): return id != "alien")
	var panel := _add_panel(200, owned)
	panel.rng.seed = _seed_for_outfit("tie", owned)
	assert_eq(panel.spin()["segment"]["id"], "tie")
	panel.skip_spin()
	assert_false(panel.spin_button.disabled)
	assert_eq(panel.spin_button.focus_neighbor_bottom, panel.wear_button.get_path())
	assert_eq(panel.back_button.focus_neighbor_bottom, panel.wear_button.get_path())
	assert_eq(panel.wear_button.focus_neighbor_top, panel.spin_button.get_path())
	assert_eq(panel.wear_button.focus_neighbor_bottom, panel.wear_button.get_path(), "Bas depuis Wear it : on reste")
	assert_eq(panel.wear_button.find_next_valid_focus(), panel.spin_button, "Tab boucle par Wear it")
	panel.open()
	assert_eq(panel.spin_button.focus_neighbor_bottom, panel.spin_button.get_path(), "Wear it cache : plus de voisin vers lui")


func test_le_nom_sous_l_aiguille_attend_que_la_roue_ralentisse() -> void:
	assert_false(RewardWheelPanel.shows_name(0.02), "Trop vite : pas de nom qui clignote")
	assert_true(RewardWheelPanel.shows_name(RewardWheelPanel.NAME_MIN_GAP), "Assez lent : le nom")
	var panel := _add_panel(100)
	panel.spin()
	await wait_frames(10)
	assert_eq(panel.get_node("Pointe").text, RewardWheelPanel.POINTER_FAST_TEXT, "Au depart la roue va trop vite")


func test_la_ligne_d_etat_reste_lisible_dans_le_faisceau() -> void:
	var panel := _add_panel(100)
	panel.spin()
	assert_eq(panel.get_node("Statut").get_theme_color("font_color"), RewardWheelPanel.STATUS_COLOR, "Texte sombre sur le faisceau clair")
	assert_eq(panel.get_node("Libelle").get_theme_color("font_color"), RewardWheelPanel.STATUS_DARK_COLOR, "Texte clair dans le noir")


func test_les_confettis_sont_coupes_par_la_feuille() -> void:
	var panel := _add_panel(0)
	var confetti: Control = panel.get_node("Confettis")
	assert_true(confetti.clip_contents)
	assert_eq(confetti.get_rect(), panel.get_node("Fiche").get_rect())


func test_une_case_gagnee_ne_ressemble_pas_a_une_blague() -> void:
	var owned := EmployeeProfile.ICONS.map(func(icon): return icon["id"])
	var list := RewardWheel.segments(owned)
	var colors := RewardWheelVisual.colors_for(list)
	for i in list.size():
		if list[i]["kind"] != RewardWheel.OUTFIT:
			continue
		assert_lt(colors[i].s, 0.12, "%s gagnee est grise" % list[i]["id"])
		for joke: Color in RewardWheelVisual.JOKE_COLORS.values():
			var distance := Vector3(colors[i].r - joke.r, colors[i].g - joke.g, colors[i].b - joke.b).length()
			assert_gt(distance, 0.12, "%s gagnee se distingue d'une blague" % list[i]["id"])


func test_le_focus_saute_les_boutons_grises() -> void:
	# Plus de piece apres le tour : Spin est grise
	var panel := _win("tie")
	panel.skip_spin()
	assert_true(panel.spin_button.disabled)
	assert_eq(panel.back_button.find_valid_focus_neighbor(SIDE_LEFT), panel.back_button, "Pas de focus sur Spin grise")
	assert_eq(panel.wear_button.focus_neighbor_top, panel.back_button.get_path(), "Haut depuis Wear it : Back")
	panel.wear_button.pressed.emit()
	assert_eq(panel.back_button.focus_neighbor_bottom, panel.back_button.get_path(), "Wearing it! grise n'est plus un voisin")
	assert_eq(panel.back_button.find_next_valid_focus(), panel.back_button)


func test_la_carte_montre_le_personnage_en_pied() -> void:
	var panel := _win("chef")
	panel.skip_rotation()
	var portrait: OutfitPortrait = panel.get_node("Resultat/Photo")
	assert_true(portrait.visible)
	assert_eq(portrait.icon_id, "chef")
	assert_false(portrait.round, "Le personnage entier")
	assert_eq(portrait.backdrop.r, Rarity.color(Rarity.EPIC).r, "Fond a la couleur de la rarete")
	var card: Control = panel.get_node("Resultat")
	assert_true(Rect2(Vector2.ZERO, card.size).encloses(portrait.get_rect()), "Le portrait tient sur la carte")


func test_un_motif_par_rarete() -> void:
	var tie := {"kind": RewardWheel.OUTFIT, "id": "tie", "rarity": Rarity.COMMON, "owned": false}
	assert_eq(RewardWheelVisual.pattern_for(tie), "", "Common : unie")
	assert_eq(RewardWheelVisual.pattern_for({"kind": RewardWheel.OUTFIT, "rarity": Rarity.RARE}), RewardWheelVisual.STRIPES)
	assert_eq(RewardWheelVisual.pattern_for({"kind": RewardWheel.OUTFIT, "rarity": Rarity.EPIC}), RewardWheelVisual.STARS)
	assert_eq(RewardWheelVisual.pattern_for({"kind": RewardWheel.OUTFIT, "rarity": Rarity.LEGENDARY}), RewardWheelVisual.SPARKLES)
	assert_eq(RewardWheelVisual.pattern_for({"kind": RewardWheel.OUTFIT, "rarity": Rarity.LEGENDARY, "owned": true}), "", "Gagnee : plus de motif")
	assert_eq(RewardWheelVisual.pattern_for({"kind": RewardWheel.JOKE, "id": "pizza", "rarity": ""}), "", "Blague : unie")


func test_les_motifs_evitent_le_moyeu_l_icone_et_les_bords_de_case() -> void:
	var icon_lo := RewardWheelVisual.ICON_AT - RewardWheelVisual.ICON_RING_SHARE
	var icon_hi := RewardWheelVisual.ICON_AT + RewardWheelVisual.ICON_RING_SHARE
	for spot: Vector2 in RewardWheelVisual.SPOTS:
		assert_between(spot.x, 0.2, 0.8, "Loin des separateurs")
		assert_gt(spot.y, RewardWheelVisual.HUB_SHARE + 0.1, "Loin du moyeu")
		assert_lt(spot.y, 0.97, "Sous le bord")
		assert_false(spot.y > icon_lo and spot.y < icon_hi, "Pas sous le rond de l'icone")
	for share: float in RewardWheelVisual.STRIPE_RADII:
		assert_gt(share, RewardWheelVisual.HUB_SHARE + 0.1)
		assert_false(share > icon_lo and share < icon_hi, "Une rayure ne passe pas sous l'icone")


func test_au_repos_les_ampoules_ondulent_en_vagues() -> void:
	var levels := []
	for i in RewardWheelVisual.BULBS:
		levels.append(RewardWheelVisual.bulb_level(i, 1.0, false))
	assert_gt(levels.max() - levels.min(), 0.5, "Des ampoules plus vives que d'autres")
	assert_true(levels.min() >= RewardWheelVisual.WAVE_FLOOR, "Aucune ne s'eteint")
	assert_ne(RewardWheelVisual.bulb_level(0, 1.0, false), RewardWheelVisual.bulb_level(0, 1.3, false), "La vague avance")
	var chase := []
	for i in 3:
		chase.append(RewardWheelVisual.bulb_level(i, 0.0, true))
	assert_eq(chase.count(1.0), 1, "En rotation : une ampoule sur trois allumee")


func test_un_eclat_court_sur_le_bord_au_repos() -> void:
	assert_eq(RewardWheelVisual.rim_glint(0.0), 0.0, "Il part a gauche")
	assert_almost_eq(RewardWheelVisual.rim_glint(RewardWheelVisual.GLINT_DURATION / 2.0), 0.5, 0.001)
	assert_eq(RewardWheelVisual.rim_glint(RewardWheelVisual.GLINT_DURATION + 0.1), -1.0, "Pause entre deux passages")
	assert_almost_eq(RewardWheelVisual.rim_glint(RewardWheelVisual.GLINT_PERIOD + 0.2), 0.2 / RewardWheelVisual.GLINT_DURATION, 0.001, "Il revient")


func test_les_eclats_legendary_scintillent_chacun_a_son_rythme() -> void:
	assert_ne(RewardWheelVisual.sparkle_level(0, 0.5), RewardWheelVisual.sparkle_level(1, 0.5))
	assert_between(RewardWheelVisual.sparkle_level(2, 0.9), 0.0, 1.0)


func test_la_roue_est_inclinee_avec_sa_tranche_en_haut() -> void:
	var panel := _add_panel(0)
	var wheel: RewardWheelVisual = panel.get_node("Roue")
	assert_eq(wheel.back_center(), wheel.wheel_center() - Vector2(0, RewardWheelVisual.DEPTH), "Le dos est au-dessus de la face")
	var radii := wheel.outer_radii()
	assert_almost_eq(radii.y, radii.x * RewardWheelVisual.TILT, 0.01, "La face est une ellipse")
	assert_almost_eq(wheel.top_y(), wheel.wheel_center().y - RewardWheelVisual.DEPTH - radii.y, 0.01, "La tranche depasse en haut")
	# Le haut de la face est aplati, les cotes gardent leur largeur
	var r := wheel.wheel_radius()
	assert_almost_eq(wheel.project(-PI / 2.0, r), wheel.wheel_center() - Vector2(0, r * RewardWheelVisual.TILT), Vector2(0.01, 0.01))
	assert_almost_eq(wheel.project(0.0, r), wheel.wheel_center() + Vector2(r, 0), Vector2(0.01, 0.01))


func test_la_roue_inclinee_ne_parait_pas_aplatie() -> void:
	# Vue a peine du dessus : la face reste presque ronde et la tranche fine devant le rayon
	assert_gte(RewardWheelVisual.TILT, 0.9, "Face presque ronde")
	var panel := _add_panel(0)
	var wheel: RewardWheelVisual = panel.get_node("Roue")
	assert_lt(RewardWheelVisual.DEPTH, wheel.wheel_radius() * 0.06, "Tranche fine devant le rayon")


func test_le_decor_est_l_open_space_le_soir() -> void:
	var panel := _add_panel(0)
	var backdrop: RewardsBackdrop = panel.get_node("Fiche")
	assert_false(backdrop.front, "Le decor derriere")
	assert_eq(backdrop.size, Vector2(1152, 648), "Il couvre tout l'ecran du jeu")
	assert_almost_eq(backdrop.get_rect().get_center(), panel.size / 2.0, Vector2(0.01, 0.01))
	var podium: RewardsBackdrop = panel.get_node("Estrade")
	assert_true(podium.front, "L'estrade devant")
	assert_eq(podium.get_rect(), backdrop.get_rect(), "Dessinee dans le meme repere que le decor")
	var wheel: RewardWheelVisual = panel.get_node("Roue")
	assert_gt(podium.get_index(), wheel.get_index(), "L'estrade passe devant la roue")
	assert_lt(podium.position.y + RewardsBackdrop.PODIUM_TOP, wheel.position.y + wheel.size.y, "Elle cache la coupe de la roue")
	assert_lt(podium.position.x + RewardsBackdrop.PODIUM_INSET, wheel.position.x + wheel.wheel_center().x - wheel.outer_radii().x, "Elle est plus large que la roue")


func test_l_estrade_s_assombrit_avec_la_piece() -> void:
	var panel := _add_panel(100)
	var podium: Control = panel.get_node("Estrade")
	assert_eq(podium.modulate, Color.WHITE)
	panel.spin()
	await wait_seconds(RewardWheelPanel.DARKEN_DURATION + 0.1)
	assert_eq(podium.modulate, RewardWheelPanel.PODIUM_DARK)
	panel.skip_spin()
	await wait_seconds(RewardWheelPanel.DARKEN_DURATION + 0.1)
	assert_eq(podium.modulate, Color.WHITE)


func test_la_ville_remplit_la_fenetre_et_les_fanions_pendent() -> void:
	var buildings := RewardsBackdrop.skyline(240.0, 270.0, 3)
	var x := 0.0
	for building: Array in buildings:
		var rect: Rect2 = building[0]
		assert_almost_eq(rect.position.x, x, 0.001, "Pas de trou entre deux immeubles")
		assert_almost_eq(rect.end.y, 270.0, 0.001, "Pose en bas de la fenetre")
		x = rect.end.x
	assert_almost_eq(x, 240.0, 0.001, "Jusqu'au bord")
	var points := RewardsBackdrop.garland_points(Vector2(0, 40), Vector2(300, 40), 20.0, 5)
	assert_eq(points.size(), 5)
	assert_almost_eq(points[2].y, 60.0, 0.01, "Le milieu pend le plus")
	assert_almost_eq(points[0].y, points[4].y, 0.01, "Symetrique")


func test_quand_tout_est_gagne_la_roue_s_assombrit_sans_devenir_transparente() -> void:
	var panel := _add_panel(0, _all_but(""))
	var wheel: Control = panel.get_node("Roue")
	assert_true(panel.get_node("Epuise").visible)
	assert_eq(wheel.modulate, RewardWheelPanel.CLAIMED_WHEEL_TINT)
	assert_eq(wheel.modulate.a, 1.0, "Opaque : la tranche ne se voit pas a travers la face")
	assert_lt(wheel.modulate.v, 0.6, "Assombrie")
