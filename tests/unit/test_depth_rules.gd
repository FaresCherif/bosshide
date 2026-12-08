extends GutTest

# Profondeur du decor : parallaxe par plan, sols en perspective, cloison epaisse, premier plan, flou


func test_sous_le_joueur_rien_n_est_decale() -> void:
	for factor in [DepthRules.BACK_PARALLAX, DepthRules.LANE_2_PARALLAX, DepthRules.FOREGROUND_PARALLAX]:
		assert_almost_eq(DepthRules.offset(250.0, 250.0, factor), 0.0, 0.001, "Aligne la ou se tient le joueur")
		assert_almost_eq(DepthRules.project(250.0, 250.0, factor), 250.0, 0.001)


func test_le_couloir_1_n_est_jamais_decale() -> void:
	assert_almost_eq(DepthRules.offset(-400.0, 300.0, DepthRules.LANE_1_PARALLAX), 0.0, 0.001)


func test_les_plans_vont_du_plus_lent_au_plus_rapide() -> void:
	assert_lt(DepthRules.BACK_PARALLAX, DepthRules.LANE_2_PARALLAX, "Le mur du fond defile moins vite que le couloir 2")
	assert_lt(DepthRules.LANE_2_PARALLAX, DepthRules.LANE_1_PARALLAX, "Le couloir 2 moins vite que le couloir 1")
	assert_lt(DepthRules.LANE_1_PARALLAX, DepthRules.FLOOR_FRONT_PARALLAX)
	assert_lt(DepthRules.FLOOR_FRONT_PARALLAX, DepthRules.FOREGROUND_PARALLAX, "Le premier plan passe le plus vite")


func test_un_objet_du_fond_est_dessine_plus_pres_du_joueur() -> void:
	var ref := 0.0
	var far_right := DepthRules.project(400.0, ref, DepthRules.LANE_2_PARALLAX)
	assert_lt(far_right, 400.0, "Rapproche du joueur")
	assert_gt(far_right, ref, "Mais toujours du meme cote")
	var far_left := DepthRules.project(-400.0, ref, DepthRules.LANE_2_PARALLAX)
	assert_gt(far_left, -400.0)
	assert_lt(far_left, ref)


func test_le_premier_plan_est_dessine_plus_loin_du_joueur() -> void:
	assert_gt(DepthRules.project(200.0, 0.0, DepthRules.FOREGROUND_PARALLAX), 200.0)


func test_la_vitesse_du_sol_suit_la_profondeur() -> void:
	assert_almost_eq(DepthRules.parallax_at_y(DepthRules.BACK_Y), DepthRules.BACK_PARALLAX, 0.001)
	assert_almost_eq(DepthRules.parallax_at_y(DepthRules.LANE_2_FEET_Y), DepthRules.LANE_2_PARALLAX, 0.001)
	assert_almost_eq(DepthRules.parallax_at_y(DepthRules.LANE_1_FEET_Y), 1.0, 0.001)
	assert_almost_eq(DepthRules.parallax_at_y(DepthRules.FLOOR_FRONT_Y), DepthRules.FLOOR_FRONT_PARALLAX, 0.001)
	assert_almost_eq(DepthRules.parallax_at_y(-500.0), DepthRules.BACK_PARALLAX, 0.001, "Borne au fond")
	assert_almost_eq(DepthRules.parallax_at_y(500.0), DepthRules.FLOOR_FRONT_PARALLAX, 0.001, "Borne devant")
	var middle := DepthRules.parallax_at_y((DepthRules.LANE_2_FEET_Y + DepthRules.LANE_1_FEET_Y) / 2.0)
	assert_gt(middle, DepthRules.LANE_2_PARALLAX)
	assert_lt(middle, 1.0)


func test_les_les_de_moquette_fuient_vers_le_joueur() -> void:
	var ref := 100.0
	var right := DepthRules.seam(500.0, ref, DepthRules.BACK_Y, DepthRules.FLOOR_FRONT_Y)
	assert_lt(right[0].x, right[1].x, "A droite du joueur, la ligne penche vers lui en montant")
	var left := DepthRules.seam(-300.0, ref, DepthRules.BACK_Y, DepthRules.FLOOR_FRONT_Y)
	assert_gt(left[0].x, left[1].x, "A gauche, dans l'autre sens")
	var under := DepthRules.seam(ref, ref, DepthRules.BACK_Y, DepthRules.FLOOR_FRONT_Y)
	assert_almost_eq(under[0].x, under[1].x, 0.001, "Sous le joueur, la ligne est verticale")


func test_la_tranche_de_la_cloison_est_au_dessus_de_sa_face() -> void:
	var face := DepthRules.partition_top_face(200.0, 400.0, 0.0, -44.0)
	assert_eq(face.size(), 4)
	assert_almost_eq(face[2].y, -44.0 - DepthRules.PARTITION_TOP_THICKNESS, 0.001, "Le bord arriere est plus haut")
	assert_lt(face[3].x, 200.0 + 0.001, "Le bord arriere se rapproche du joueur")
	assert_lt(face[2].x, 400.0)


func test_le_chant_d_une_ouverture_se_voit_du_bon_cote() -> void:
	# Bord du morceau de gauche (face vers la droite) : visible quand le joueur est a droite du bord
	assert_eq(DepthRules.opening_reveal(100.0, true, 300.0, -44.0, 32.0).size(), 4)
	assert_eq(DepthRules.opening_reveal(100.0, true, -50.0, -44.0, 32.0).size(), 0, "Cache quand le joueur est a gauche")
	# Bord du morceau de droite (face vers la gauche) : l'inverse
	assert_eq(DepthRules.opening_reveal(100.0, false, -50.0, -44.0, 32.0).size(), 4)
	assert_eq(DepthRules.opening_reveal(100.0, false, 300.0, -44.0, 32.0).size(), 0)
	var reveal := DepthRules.opening_reveal(100.0, true, 300.0, -44.0, 32.0)
	assert_gt(reveal[1].x, 100.0, "Le chant s'enfonce dans l'ouverture")


func test_le_premier_plan_est_toujours_le_meme_pour_une_graine() -> void:
	var a := DepthRules.foreground_props(-1000.0, 1000.0, 7)
	var b := DepthRules.foreground_props(-1000.0, 1000.0, 7)
	assert_eq(a, b)
	assert_gt(a.size(), 2, "Plusieurs objets sur 2000 px")


func test_le_premier_plan_est_espace_entre_les_murs_et_bas() -> void:
	var props := DepthRules.foreground_props(-1000.0, 1000.0, 3)
	var previous := -INF
	for prop in props:
		assert_between(prop.x, -1000.0, 1000.0, "Entre les murs")
		assert_true(prop.kind in DepthRules.FOREGROUND_KINDS)
		assert_lte(prop.rise, DepthRules.FOREGROUND_MAX_RISE)
		if previous > -INF:
			assert_gte(prop.x - previous, DepthRules.FOREGROUND_MIN_GAP - 0.001, "Pas colles")
		previous = prop.x


func test_le_premier_plan_ne_monte_jamais_au_dessus_des_pieds() -> void:
	assert_gt(DepthRules.FLOOR_FRONT_Y - DepthRules.FOREGROUND_MAX_RISE, DepthRules.LANE_1_FEET_Y, "Le haut des objets reste sous les pieds du couloir 1")


func test_l_ombre_suit_l_echelle() -> void:
	var near := DepthRules.shadow_size(40.0, 1.0)
	var far := DepthRules.shadow_size(40.0, LaneRules.LANE_2_SCALE)
	assert_gt(near.x, near.y, "Ellipse aplatie")
	assert_almost_eq(far.x, near.x * LaneRules.LANE_2_SCALE, 0.001)


func test_le_couloir_1_est_flou_seulement_depuis_le_couloir_2() -> void:
	assert_eq(DepthRules.blur_radius(LaneRules.Lane.LANE_1), 0.0)
	assert_gt(DepthRules.blur_radius(LaneRules.Lane.LANE_2), 0.0)
	assert_gt(DepthRules.FOREGROUND_BLUR_RADIUS, 0.0, "Le premier plan est toujours flou")


func test_calques_de_rendu() -> void:
	assert_eq(DepthRules.layer(false), DepthRules.MAIN_LAYER)
	assert_eq(DepthRules.layer(true), DepthRules.BLUR_LAYER, "Flou seulement")
	assert_eq(DepthRules.layer(true, true), DepthRules.BLUR_LAYER | DepthRules.MAIN_LAYER, "Flou et net")
	assert_eq(DepthRules.layer(true, false, DepthRules.FOREGROUND_LAYER), DepthRules.FOREGROUND_LAYER, "Premier plan")
	assert_eq(DepthRules.main_cull_mask() & DepthRules.BLUR_LAYER, 0, "La vue principale ne dessine pas ce qui n'est que flou")
	assert_eq(DepthRules.main_cull_mask() & DepthRules.FOREGROUND_LAYER, 0, "Ni le premier plan")
	assert_ne(DepthRules.main_cull_mask() & DepthRules.MAIN_LAYER, 0)
