extends GutTest

# Portrait en couleur d'une tenue (roue des recompenses)


func test_le_portrait_vient_de_l_image_de_face_de_la_tenue() -> void:
	assert_eq(OutfitPortrait.portrait_path("chef"), "res://assets/characters/player/chef/walk_front_0.svg")
	assert_eq(OutfitPortrait.portrait_path("inconnu"), OutfitPortrait.portrait_path(EmployeeProfile.DEFAULT_ICON), "Inconnue : l'apparence par defaut")
	for icon: Dictionary in EmployeeProfile.ICONS:
		assert_true(ResourceLoader.exists(OutfitPortrait.portrait_path(icon["id"])), "Image de face de " + icon["id"])


func test_le_rond_decoupe_la_tete_et_les_epaules() -> void:
	var texture_size := Vector2(151, 185)
	var crop := OutfitPortrait.HEAD_CROP
	assert_true(Rect2(Vector2.ZERO, texture_size).encloses(crop), "La decoupe reste dans l'image")
	var shape := OutfitPortrait.disc(Vector2(30, 30), 27.0, crop, texture_size, 8)
	var points: PackedVector2Array = shape[0]
	var uvs: PackedVector2Array = shape[1]
	assert_eq(points.size(), 8)
	for i in points.size():
		assert_almost_eq(points[i].distance_to(Vector2(30, 30)), 27.0, 0.001, "Sur le cercle")
		var texel := uvs[i] * texture_size
		assert_almost_eq(texel.distance_to(crop.get_center()), crop.size.x / 2.0, 0.01, "Sur le bord de la decoupe")


func test_le_personnage_entier_tient_sans_se_deformer() -> void:
	var rect := OutfitPortrait.fit(Vector2(96, 140), Vector2(151, 185))
	assert_almost_eq(rect.size.x / rect.size.y, 151.0 / 185.0, 0.001, "Proportions gardees")
	assert_true(Rect2(0, 0, 96, 140).grow(0.01).encloses(rect), "Il tient dans le noeud")
	assert_almost_eq(rect.get_center(), Vector2(48, 70), Vector2(0.01, 0.01), "Centre")


func test_le_portrait_s_instancie_et_se_dessine() -> void:
	var portrait: OutfitPortrait = add_child_autofree(OutfitPortrait.new())
	portrait.size = Vector2(54, 54)
	portrait.icon_id = "alien"
	portrait.round = false
	portrait.backdrop = Color.GOLD
	await wait_frames(2)
	assert_eq(portrait.icon_id, "alien")
