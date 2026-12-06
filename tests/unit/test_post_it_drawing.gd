extends GutTest


func test_les_lignes_sont_regulieres_sous_la_marge() -> void:
	var style := RuledStickyStyle.new()
	style.top_margin = 40.0
	style.bottom_margin = 20.0
	style.spacing = 30.0
	assert_eq(style.line_positions(Rect2(0, 0, 300, 200)), PackedFloat32Array([40.0, 70.0, 100.0, 130.0, 160.0]), "Une ligne tous les 30 px entre les marges")


func test_les_lignes_suivent_le_haut_du_rectangle() -> void:
	var style := RuledStickyStyle.new()
	style.top_margin = 40.0
	style.bottom_margin = 20.0
	style.spacing = 30.0
	assert_eq(style.line_positions(Rect2(10, 100, 300, 100)), PackedFloat32Array([140.0, 170.0]), "Les lignes partent du haut du post-it")


func test_sans_place_il_n_y_a_pas_de_ligne() -> void:
	var style := RuledStickyStyle.new()
	assert_eq(style.line_positions(Rect2(0, 0, 300, 10)).size(), 0, "Une feuille trop petite n'a pas de ligne")


func test_la_punaise_tient_dans_sa_boite() -> void:
	var pin: PushPin = autofree(PushPin.new())
	pin.size = Vector2(40, 40)
	assert_lte(pin.head_radius() * 2.0, pin.size.x, "La tete de la punaise doit tenir dans sa boite")
	assert_gt(pin.head_radius(), 0.0)


func test_le_liege_est_dans_le_cadre() -> void:
	var board: CorkBoard = autofree(CorkBoard.new())
	board.size = Vector2(800, 600)
	board.frame_width = 20.0
	assert_eq(board.cork_rect(), Rect2(20, 20, 760, 560), "Le liege doit etre entoure du cadre")


func test_les_grains_du_liege_sont_fixes_et_dans_le_liege() -> void:
	var board: CorkBoard = autofree(CorkBoard.new())
	board.size = Vector2(800, 600)
	var grains := board.speckles()
	assert_eq(grains.size(), board.speckle_count, "Le liege doit avoir tous ses grains")
	assert_eq(grains, board.speckles(), "Les grains ne doivent pas bouger d'une image a l'autre")
	for grain in grains:
		assert_true(board.cork_rect().has_point(grain), "Chaque grain doit etre dans le liege")


func test_le_code_barre_est_fixe_et_tient_dans_sa_largeur() -> void:
	var barcode: Barcode = autofree(Barcode.new())
	barcode.size = Vector2(170, 30)
	var widths := barcode.bar_widths()
	assert_gt(widths.size(), 10, "Le code-barre doit avoir des barres")
	assert_eq(widths, barcode.bar_widths(), "Le code-barre ne doit pas changer")
	var total := 0.0
	for width in widths:
		total += width
	assert_lte(total, barcode.size.x, "Les barres doivent tenir dans la largeur")


func test_la_photo_d_identite_s_instancie() -> void:
	var photo: IdPhoto = autofree(IdPhoto.new())
	photo.size = Vector2(120, 150)
	assert_gt(photo.head_radius(), 0.0, "La silhouette doit avoir une tete")
	assert_lt(photo.head_radius() * 2.0, photo.size.x, "La tete doit tenir dans la photo")


func test_une_icone_inconnue_retombe_sur_la_silhouette() -> void:
	var photo: IdPhoto = autofree(IdPhoto.new())
	photo.icon_id = "mug"
	assert_eq(photo.icon_id, "mug")
	photo.icon_id = "dragon"
	assert_eq(photo.icon_id, "classic", "Une icone inconnue doit retomber sur la silhouette")


func test_chaque_icone_se_dessine() -> void:
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = Vector2i(200, 200)
	var photo := IdPhoto.new()
	photo.size = Vector2(120, 150)
	viewport.add_child(photo)
	for icon in EmployeeProfile.ICONS:
		photo.icon_id = icon["id"]
		await wait_frames(1)
		assert_eq(photo.icon_id, icon["id"], icon["id"] + " doit se dessiner")


func test_un_objet_du_mur_inconnu_retombe_sur_la_pointeuse() -> void:
	var button: WallDeviceButton = autofree(WallDeviceButton.new())
	button.device = "alarm"
	assert_eq(button.device, "alarm")
	button.device = "coffee_machine"
	assert_eq(button.device, "time_clock", "Un objet inconnu doit retomber sur la pointeuse")
	button.device = "keyboard"
	assert_eq(button.device, "keyboard", "Le clavier du mur est un objet connu")


func test_le_halo_brille_au_survol_et_pulse_au_repos() -> void:
	assert_eq(GlowButton.glow_alpha(0.0, true), 1.0, "Au survol le halo est plein")
	for i in 40:
		var alpha := GlowButton.glow_alpha(i * 0.1, false)
		assert_between(alpha, GlowButton.IDLE_MIN, GlowButton.IDLE_MAX, "Au repos le halo pulse doucement")
	assert_ne(GlowButton.glow_alpha(0.0, false), GlowButton.glow_alpha(0.7, false), "Le halo doit varier au repos")


func test_le_trait_pointille_se_dessine() -> void:
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = Vector2i(200, 40)
	var line := DashedLine.new()
	line.size = Vector2(180, 4)
	viewport.add_child(line)
	await wait_frames(1)
	assert_gt(line.dash, 0.0, "Le trait doit etre en pointilles")


func test_le_bureau_perso_se_dessine() -> void:
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = Vector2i(120, 120)
	var visual := HomeDeskVisual.new()
	visual.size = Vector2(80, 96)
	viewport.add_child(visual)
	await wait_frames(1)
	assert_eq(visual.size, Vector2(80, 96))


func test_le_post_it_du_niveau_est_dessine() -> void:
	var post_it: Node = autofree(load("res://level/post_it.tscn").instantiate())
	assert_true(post_it.get_node("Visuel") is PostItVisual, "Le post-it doit etre dessine")
	assert_eq(post_it.get_node("Visuel").rotation, 0.0, "Le post-it est penche dans son dessin, pas par le noeud")
