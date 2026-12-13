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


func test_la_face_d_un_mur_se_voit_du_cote_de_la_camera() -> void:
	# Mur a gauche de la camera : sa face qui regarde a droite se voit, l'autre non
	var face := DepthRules.side_face(-300.0, true, 0.0, -900.0)
	assert_gt(face.size(), 3)
	assert_eq(DepthRules.side_face(-300.0, false, 0.0, -900.0).size(), 0, "Face tournee de l'autre cote")
	assert_eq(DepthRules.side_face(300.0, true, 0.0, -900.0).size(), 0)
	assert_gt(DepthRules.side_face(300.0, false, 0.0, -900.0).size(), 3)
	assert_eq(DepthRules.side_face(0.0, true, 0.0, -900.0).size(), 0, "Face a la camera : on ne la voit pas")


func test_la_face_d_un_mur_va_du_fond_au_couloir_1() -> void:
	var face := DepthRules.side_face(-300.0, true, 0.0, -900.0)
	assert_eq(face[0], Vector2(-300.0, -900.0), "Haut du bord avant")
	assert_almost_eq(face[1].x, DepthRules.project(-300.0, 0.0, DepthRules.BACK_PARALLAX), 0.001, "Le bord arriere est au plan du fond")
	assert_eq(face[2].y, DepthRules.BACK_Y, "Le pied part du mur du fond")
	assert_eq(face[face.size() - 1], Vector2(-300.0, DepthRules.LANE_1_FEET_Y), "Et arrive au sol du couloir 1, au bord avant")
	for i in range(2, face.size() - 1):
		assert_lt(face[i].y, face[i + 1].y, "Le pied descend du fond vers l'ecran")


# La face se coupe au couloir 2 : la partie avant passe devant lui, la partie du fond derriere
func test_la_face_d_un_mur_se_coupe_au_couloir_2() -> void:
	var lane_2 := DepthRules.LANE_2_PARALLAX
	var front := DepthRules.side_face(-300.0, true, 0.0, -900.0, DepthRules.LANE_1_PARALLAX, lane_2)
	var back := DepthRules.side_face(-300.0, true, 0.0, -900.0, lane_2, DepthRules.BACK_PARALLAX)
	var cut_x := DepthRules.project(-300.0, 0.0, lane_2)
	assert_eq(front[0], Vector2(-300.0, -900.0), "La partie avant part du bord avant")
	assert_almost_eq(front[1].x, cut_x, 0.001, "Et s'arrete au plan du couloir 2")
	assert_almost_eq(front[2].y, DepthRules.LANE_2_FEET_Y, 0.001, "Son pied part du sol du couloir 2")
	assert_almost_eq(back[0].x, cut_x, 0.001, "La partie du fond reprend au couloir 2")
	assert_almost_eq(back[back.size() - 1].y, DepthRules.LANE_2_FEET_Y, 0.001)
	assert_eq(back[2].y, DepthRules.BACK_Y, "Jusqu'au mur du fond")
	assert_eq(DepthRules.side_face(300.0, true, 0.0, -900.0, lane_2, DepthRules.BACK_PARALLAX).size(), 0, "Tournee de l'autre cote")


func test_y_du_sol_a_une_vitesse_est_l_inverse_de_la_vitesse_au_y() -> void:
	for y in [-88.0, -80.0, -72.0, 0.0, 32.0, 50.0]:
		assert_almost_eq(DepthRules.y_at_parallax(DepthRules.parallax_at_y(y)), y, 0.001)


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


# Tranche d'un cone de vision (des yeux au sol du couloir 1) a la hauteur y : plus etroite et
# resserree vers les yeux quand on monte vers le fond
func test_la_tranche_du_cone_au_couloir_2_est_plus_etroite() -> void:
	var apex := Vector2(20.0, -150.0)
	var span := DepthRules.cone_span_at(apex, -300.0, -100.0, 32.0, 32.0)
	assert_eq(span, Vector2(-300.0, -100.0), "Au sol du couloir 1, tout le tiers regarde")
	span = DepthRules.cone_span_at(apex, -300.0, -100.0, 32.0, DepthRules.LANE_2_FEET_Y)
	var t := (DepthRules.LANE_2_FEET_Y - apex.y) / (32.0 - apex.y)
	assert_almost_eq(span.x, lerpf(20.0, -300.0, t), 0.001)
	assert_almost_eq(span.y, lerpf(20.0, -100.0, t), 0.001)
	assert_lt(span.y - span.x, 200.0, "Plus etroite au couloir 2")
	assert_gt(span.x, -300.0, "Resserree vers les yeux")


# Mobilier decoratif du fond des niveaux sans couloir 2
const BUILDING := Vector2(-1200, 1200)


func test_le_fond_a_une_armoire_sous_chaque_boss() -> void:
	var items := DepthRules.back_decor(BUILDING, [-350.0, 450.0], [], 5)
	for boss_x: float in [-350.0, 450.0]:
		var under := items.filter(func(item: Dictionary) -> bool: return item["x"] == boss_x)
		assert_eq(under.size(), 1, "Une armoire sous le Boss en %s" % boss_x)
		assert_eq(under[0]["kind"], DepthRules.BACK_CABINET)
		var near := items.filter(func(item: Dictionary) -> bool:
			return item["x"] != boss_x and absf(item["x"] - boss_x) < DepthRules.BACK_DECOR_BOSS_CLEAR)
		assert_eq(near, [], "Rien d'autre pres du Boss en %s" % boss_x)


func test_le_mobilier_du_fond_evite_les_murs() -> void:
	var walls: Array[Vector2] = [Vector2(674, 726), Vector2(1124, 1200)]
	for seed_value in 20:
		for item: Dictionary in DepthRules.back_decor(BUILDING, [0.0], walls, seed_value):
			var x: float = item["x"]
			assert_gte(x, BUILDING.x + DepthRules.BACK_DECOR_WALL_CLEAR, "Dans le batiment")
			assert_lte(x, BUILDING.y - DepthRules.BACK_DECOR_WALL_CLEAR, "Dans le batiment")
			for wall: Vector2 in walls:
				assert_false(x > wall.x - DepthRules.BACK_DECOR_WALL_CLEAR and x < wall.y + DepthRules.BACK_DECOR_WALL_CLEAR, "Pas dans le mur %s : %s" % [wall, x])


func test_le_mobilier_du_fond_est_regulier_et_fixe_par_la_graine() -> void:
	var a := DepthRules.back_decor(BUILDING, [], [], 9)
	assert_eq(a, DepthRules.back_decor(BUILDING, [], [], 9), "Toujours le meme pour une graine")
	assert_gt(a.size(), 4, "Le fond est meuble")
	var kinds := {}
	for i in a.size():
		kinds[a[i]["kind"]] = true
		if i > 0:
			var gap: float = a[i]["x"] - a[i - 1]["x"]
			assert_true(gap >= DepthRules.BACK_DECOR_MIN_GAP - 0.01 and gap <= DepthRules.BACK_DECOR_MAX_GAP + 0.01, "Ecart regulier : %s" % gap)
	assert_eq(kinds.size(), 2, "Des armoires et des bureaux")
