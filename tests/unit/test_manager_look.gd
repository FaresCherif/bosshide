extends GutTest

# Apparence des managers et du collegue : images generees par la Fabrique a collegues


func test_de_dos_le_boss_montre_son_dos() -> void:
	for sector in [-1, 0, 1]:
		assert_eq(ManagerLook.watch_frame(false, sector), ManagerLook.BACK, "De dos, le boss doit etre de dos")


func test_de_face_les_yeux_suivent_le_tiers_surveille() -> void:
	assert_eq(ManagerLook.watch_frame(true, -1), "front_left", "Le boss doit regarder a gauche")
	assert_eq(ManagerLook.watch_frame(true, 0), "front_center", "Le boss doit regarder au centre")
	assert_eq(ManagerLook.watch_frame(true, 1), "front_right", "Le boss doit regarder a droite")


func test_les_images_du_boss_existent() -> void:
	for frame in ManagerLook.FRONT_FRAMES + [ManagerLook.SMILE, ManagerLook.BACK]:
		assert_true(ResourceLoader.exists(ManagerLook.watch_path(frame)), "Image manquante : %s" % frame)


func test_les_images_du_manager_qui_patrouille_existent() -> void:
	var paths := ManagerLook.patrol_paths()
	assert_eq(paths[ManagerLook.WALK].size(), ManagerLook.WALK_FRAMES, "La marche doit avoir toutes ses images")
	for animation in paths:
		for path in paths[animation]:
			assert_true(ResourceLoader.exists(path), "Image manquante : %s" % path)


func test_le_manager_qui_patrouille_marche_ou_attend() -> void:
	assert_eq(ManagerLook.patrol_animation(ManagerPatrol.SPEED), ManagerLook.WALK, "En mouvement, il marche")
	assert_eq(ManagerLook.patrol_animation(0.0), ManagerLook.IDLE, "En attente, il est immobile")


func test_la_marche_accelere_avec_la_vitesse() -> void:
	assert_eq(ManagerLook.walk_speed_scale(ManagerPatrol.SPEED), 1.0, "A la vitesse normale, la marche a sa cadence")
	assert_eq(ManagerLook.walk_speed_scale(ManagerPatrol.SPEED * 2.0), 2.0, "Quand il fonce, ses pas vont deux fois plus vite")
	assert_eq(ManagerLook.walk_speed_scale(0.0), 1.0, "A l'arret, la cadence ne tombe pas a zero")


func test_les_images_de_la_collegue_existent() -> void:
	for path in [ManagerLook.COLLEAGUE_IDLE, ManagerLook.COLLEAGUE_ASK]:
		assert_true(ResourceLoader.exists(path), "Image manquante : %s" % path)


func test_les_personnages_ont_l_echelle_du_joueur() -> void:
	var texture: Texture2D = load(ManagerLook.watch_path(ManagerLook.BACK))
	assert_almost_eq(texture.get_size(), Vector2(180, 220) * PlayerLook.TEXTURE_SCALE, Vector2.ONE * 1.0, "Les images doivent etre a l'echelle du joueur")


func test_seul_le_manager_attire_fait_des_pas_presses() -> void:
	assert_true(ManagerLook.is_rush_step(true, ManagerLook.WALK, PlayerLook.STEP_FRAMES[0]), "Attire et en marche : pas presses")
	assert_false(ManagerLook.is_rush_step(false, ManagerLook.WALK, PlayerLook.STEP_FRAMES[0]), "En patrouille : silence")
	assert_false(ManagerLook.is_rush_step(true, ManagerLook.IDLE, 0), "Arrete au digicode : silence")


# Poses de la collegue : celles des niveaux, plus ses expressions et gestes de la scene de fin
func test_les_poses_de_la_collegue_existent() -> void:
	assert_eq(ManagerLook.COLLEAGUE_POSES.get("idle"), ManagerLook.COLLEAGUE_IDLE, "La pose des niveaux reste la meme")
	assert_eq(ManagerLook.COLLEAGUE_POSES.get("ask"), ManagerLook.COLLEAGUE_ASK, "La question des niveaux reste la meme")
	for pose: String in ["happy", "dreamy", "sneaky", "embarrassed", "proud", "point"]:
		assert_true(ManagerLook.COLLEAGUE_POSES.has(pose), "La collegue doit avoir la pose %s" % pose)
	for path: String in ManagerLook.COLLEAGUE_POSES.values():
		assert_true(ResourceLoader.exists(path), "Image manquante : %s" % path)


func test_les_images_de_la_rh_existent() -> void:
	var paths := ManagerLook.hr_paths()
	assert_eq(paths.keys(), [ManagerLook.IDLE, ManagerLook.WALK, ManagerLook.FRONT], "La RH a une pose de face, immobile et la marche")
	assert_eq(paths[ManagerLook.WALK].size(), ManagerLook.WALK_FRAMES)
	for animation in paths:
		for path in paths[animation]:
			assert_string_starts_with(path, ManagerLook.HR_ROOT, "Ses images sont dans son dossier")
			assert_true(ResourceLoader.exists(path), "Image manquante : %s" % path)


func test_la_rh_est_de_face_a_son_poste_et_de_profil_ailleurs() -> void:
	assert_eq(ManagerLook.hr_animation(true, 0.0), ManagerLook.FRONT, "A son poste, elle est de face")
	assert_eq(ManagerLook.hr_animation(false, 0.0), ManagerLook.IDLE, "Quand elle cherche, elle est de profil, immobile")
	assert_eq(ManagerLook.hr_animation(false, HrDuty.SPEED), ManagerLook.WALK, "Quand elle va voir, elle marche")
