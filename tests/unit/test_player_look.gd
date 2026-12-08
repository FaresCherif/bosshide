extends GutTest

# Apparence du joueur : images generees par la Fabrique a collegues, une apparence par photo de badge


func test_chaque_photo_du_badge_a_ses_images() -> void:
	for icon in EmployeeProfile.ICONS:
		var paths: Dictionary = PlayerLook.frame_paths(icon["id"])
		for animation in [PlayerLook.IDLE, PlayerLook.WALK, PlayerLook.WORK, PlayerLook.SEARCH, PlayerLook.WALK_BACK, PlayerLook.WALK_FRONT]:
			for path in paths[animation]:
				assert_true(ResourceLoader.exists(path), "Image manquante : %s" % path)


func test_les_images_viennent_du_dossier_de_la_photo() -> void:
	var paths: Dictionary = PlayerLook.frame_paths("plant")
	assert_eq(paths[PlayerLook.IDLE], ["res://assets/characters/player/plant/idle.svg"], "La pose immobile doit venir du dossier de la photo")
	assert_eq(paths[PlayerLook.WORK].size(), PlayerLook.WORK_FRAMES, "Le travail doit avoir toutes ses images")
	assert_eq(paths[PlayerLook.WORK][0], "res://assets/characters/player/plant/work_0.svg", "Le travail doit venir du dossier de la photo")
	assert_eq(paths[PlayerLook.WALK].size(), PlayerLook.WALK_FRAMES, "La marche doit avoir toutes ses images")
	assert_eq(paths[PlayerLook.WALK][3], "res://assets/characters/player/plant/walk_3.svg", "Les images de marche doivent etre dans l'ordre")


func test_une_photo_inconnue_donne_l_apparence_par_defaut() -> void:
	assert_eq(PlayerLook.folder("licorne"), PlayerLook.folder(EmployeeProfile.DEFAULT_ICON), "Une photo inconnue doit donner l'apparence par defaut")


func test_animation_selon_l_etat() -> void:
	assert_eq(PlayerLook.animation(0.0, false), PlayerLook.IDLE, "Immobile, le joueur doit attendre")
	assert_eq(PlayerLook.animation(1.0, false), PlayerLook.WALK, "En mouvement, le joueur doit marcher")
	assert_eq(PlayerLook.animation(-1.0, false), PlayerLook.WALK, "Vers la gauche aussi, le joueur doit marcher")
	assert_eq(PlayerLook.animation(0.0, true), PlayerLook.WORK, "Au travail, le joueur doit etre de face")


func test_le_joueur_regarde_vers_ou_il_va() -> void:
	var look := PlayerLook.new()
	assert_false(look.facing_left(), "Au depart, le joueur doit regarder a droite")
	look.face(-1.0)
	assert_true(look.facing_left(), "Le joueur doit se tourner a gauche")
	look.face(0.0)
	assert_true(look.facing_left(), "A l'arret, le joueur doit garder son sens")
	look.face(1.0)
	assert_false(look.facing_left(), "Le joueur doit se tourner a droite")


func test_chaque_animation_a_sa_vitesse() -> void:
	for animation in [PlayerLook.IDLE, PlayerLook.WALK, PlayerLook.WORK, PlayerLook.SEARCH, PlayerLook.WALK_BACK, PlayerLook.WALK_FRONT]:
		assert_gt(PlayerLook.FPS[animation], 0.0, "Vitesse manquante : %s" % animation)


func test_les_images_sont_nettes_avec_le_zoom_de_la_camera() -> void:
	var on_screen := PlayerLook.WORLD_SCALE * LevelBounds.CAMERA_ZOOM
	assert_almost_eq(on_screen, PlayerLook.TEXTURE_SCALE, 0.001, "Un pixel d'image doit faire un pixel d'ecran")
	var texture: Texture2D = load(PlayerLook.frame_paths("classic")[PlayerLook.IDLE][0])
	assert_almost_eq(texture.get_size(), Vector2(180, 220) * PlayerLook.TEXTURE_SCALE, Vector2.ONE * 1.0, "Les images doivent etre exportees a la bonne echelle")


func test_a_une_armoire_le_joueur_fouille() -> void:
	assert_eq(PlayerLook.animation(0.0, true, true), PlayerLook.SEARCH, "A une armoire, le joueur doit fouiller")
	assert_eq(PlayerLook.animation(0.0, true, false), PlayerLook.WORK, "A son bureau, le joueur doit taper au clavier")
	assert_eq(PlayerLook.animation(1.0, false, true), PlayerLook.WALK, "Sans travailler, le joueur ne fouille pas")


func test_la_fouille_a_toutes_ses_images() -> void:
	var paths: Dictionary = PlayerLook.frame_paths("plant")
	assert_eq(paths[PlayerLook.SEARCH].size(), PlayerLook.SEARCH_FRAMES, "La fouille doit avoir toutes ses images")
	assert_eq(paths[PlayerLook.SEARCH][1], "res://assets/characters/player/plant/search_1.svg", "La fouille doit venir du dossier de la photo")


func _step_frames(animation: String, count: int) -> Array:
	return range(count).filter(func(frame: int) -> bool: return PlayerLook.is_step_frame(animation, frame))


func test_la_marche_fait_deux_pas_par_cycle() -> void:
	assert_eq(_step_frames(PlayerLook.WALK, PlayerLook.WALK_FRAMES).size(), 2, "Un pied puis l'autre touche la moquette")


func test_seule_la_marche_fait_des_pas() -> void:
	assert_eq(_step_frames(PlayerLook.IDLE, 1).size(), 0, "A l'arret, pas de bruit de pas")
	assert_eq(_step_frames(PlayerLook.WORK, PlayerLook.WORK_FRAMES).size(), 0, "Au clavier, pas de bruit de pas")
	assert_eq(_step_frames(PlayerLook.SEARCH, PlayerLook.SEARCH_FRAMES).size(), 0, "En fouillant, pas de bruit de pas")


# Passage d'un couloir a l'autre : il s'enfonce de dos dans l'ouverture et revient de face
func test_il_change_de_couloir_de_dos_ou_de_face() -> void:
	assert_eq(PlayerLook.switch_animation(true), PlayerLook.WALK_BACK, "Vers le couloir 2, de dos")
	assert_eq(PlayerLook.switch_animation(false), PlayerLook.WALK_FRONT, "Vers le couloir 1, de face")
	var paths: Dictionary = PlayerLook.frame_paths("plant")
	assert_eq(paths[PlayerLook.WALK_BACK].size(), PlayerLook.DEPTH_WALK_FRAMES)
	assert_eq(paths[PlayerLook.WALK_FRONT][2], "res://assets/characters/player/plant/walk_front_2.svg")


func test_la_marche_de_dos_ou_de_face_fait_deux_pas_par_cycle() -> void:
	for animation in [PlayerLook.WALK_BACK, PlayerLook.WALK_FRONT]:
		assert_eq(_step_frames(animation, PlayerLook.DEPTH_WALK_FRAMES).size(), 2, "Un pied puis l'autre : %s" % animation)


# Reactions du joueur dans la scene de fin : une image par reaction, dans le dossier de chaque photo
func test_chaque_photo_du_badge_a_ses_reactions() -> void:
	assert_eq(PlayerLook.REACTIONS, ["suspicious", "shocked", "embarrassed", "happy", "panicked", "camera"])
	for icon in EmployeeProfile.ICONS:
		var paths: Dictionary = PlayerLook.reaction_paths(icon["id"])
		assert_eq(paths.size(), PlayerLook.REACTIONS.size(), "Une image par reaction : %s" % icon["id"])
		for reaction: String in PlayerLook.REACTIONS:
			assert_eq(paths.get(reaction), [PlayerLook.folder(icon["id"]) + "react_%s.svg" % reaction])
			assert_true(ResourceLoader.exists(paths.get(reaction, [""])[0]), "Image manquante : %s/%s" % [icon["id"], reaction])
