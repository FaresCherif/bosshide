extends GutTest

# Scenes animees (intro et fin) : elles s'instancient avec leurs acteurs, se jouent etape par etape,
# se passent avec Echap et habillent le joueur avec la photo du badge

const SCENES := {"res://story/intro.tscn": CutsceneBeats.INTRO, "res://story/ending.tscn": CutsceneBeats.ENDING}


func _add(path: String) -> Cutscene:
	var scene: PackedScene = load(path)
	return add_child_autofree(scene.instantiate())


func _pressed(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func test_les_scenes_jouent_leurs_etapes() -> void:
	for path: String in SCENES:
		var cutscene := _add(path)
		assert_eq(cutscene.beats_name, SCENES[path], "La scene %s joue ses propres etapes" % path)
		assert_eq(cutscene.current_index(), 0, "La scene commence a la premiere etape : %s" % path)


func test_chaque_acteur_des_etapes_est_dans_la_scene() -> void:
	for path: String in SCENES:
		var cutscene := _add(path)
		for beat: Dictionary in CutsceneBeats.beats(SCENES[path]):
			if beat.has("actor"):
				var node := cutscene.get_node_or_null("Acteurs/" + CutsceneBeats.ACTOR_NODES[beat["actor"]])
				assert_not_null(node, "%s doit contenir l'acteur %s" % [path, beat["actor"]])
				assert_not_null(node.get_node_or_null("Tete") if node else null, "L'acteur %s a une Tete pour les bulles" % beat["actor"])


func test_passer_toutes_les_etapes_finit_la_scene_une_fois() -> void:
	for path: String in SCENES:
		var cutscene := _add(path)
		watch_signals(cutscene)
		for i in CutsceneBeats.beats(SCENES[path]).size():
			cutscene.next_beat()
		assert_signal_emit_count(cutscene, "finished", 1, "La scene %s doit finir apres sa derniere etape" % path)
		cutscene.next_beat()
		cutscene.skip()
		assert_signal_emit_count(cutscene, "finished", 1, "La scene ne finit qu'une fois")


func test_echap_passe_toute_la_scene() -> void:
	var cutscene := _add("res://story/intro.tscn")
	watch_signals(cutscene)
	cutscene._unhandled_input(_pressed("ui_cancel"))
	assert_signal_emit_count(cutscene, "finished", 1, "Echap doit finir la scene tout de suite")
	assert_true(cutscene.is_done())


func test_entree_passe_a_l_etape_suivante() -> void:
	var cutscene := _add("res://story/intro.tscn")
	cutscene._unhandled_input(_pressed("ui_accept"))
	assert_eq(cutscene.current_index(), 1, "Entree doit passer a l'etape suivante")


func test_une_replique_s_affiche_dans_la_bulle() -> void:
	var cutscene := _add("res://story/intro.tscn")
	cutscene.next_beat()
	var beat: Dictionary = CutsceneBeats.beats(CutsceneBeats.INTRO)[1]
	assert_eq(beat["action"], "say")
	var bubble: SpeechBubble = cutscene.get_node("Interface/Bulle")
	assert_true(bubble.visible, "La bulle doit s'afficher")
	assert_eq(bubble.get_node("Texte").text, beat["text"])
	assert_false(bubble.thought, "Une replique est une bulle de dialogue")
	# Une replique suivie d'une etape sans bulle (le Boss se retourne) : la bulle se ferme
	var beats := CutsceneBeats.beats(CutsceneBeats.INTRO)
	var last_say := -1
	for i in beats.size() - 1:
		if beats[i]["action"] == "say" and not beats[i + 1]["action"] in ["say", "think"]:
			last_say = i
	assert_gt(last_say, -1, "L'intro doit avoir une replique suivie d'une etape sans bulle")
	while cutscene.current_index() < last_say:
		cutscene.next_beat()
	assert_true(bubble.visible, "La replique s'affiche")
	cutscene.next_beat()
	assert_false(bubble.visible, "La bulle se ferme a l'etape suivante")


func test_une_marche_passee_pose_l_acteur_a_l_arrivee() -> void:
	var cutscene := _add("res://story/intro.tscn")
	var beats := CutsceneBeats.beats(CutsceneBeats.INTRO)
	var walk := -1
	for i in beats.size():
		if beats[i]["action"] == "walk":
			walk = i
	while cutscene.current_index() < walk:
		cutscene.next_beat()
	var player: CutsceneActor = cutscene.actor_node("player")
	assert_eq(player.pose(), CutsceneActor.WALK, "Le joueur marche")
	cutscene.next_beat()
	assert_almost_eq(player.position.x, float(beats[walk]["to_x"]), 0.01, "Le joueur doit etre a l'arrivee")
	assert_eq(player.pose(), CutsceneActor.IDLE, "Le joueur s'arrete")
	assert_almost_eq(cutscene.get_node("Camera2D").position.x, float(beats[walk]["camera_x"]), 0.01, "La camera a suivi")


func test_la_photo_du_badge_habille_le_joueur_et_son_bureau() -> void:
	var cutscene := _add("res://story/intro.tscn")
	cutscene.set_employee_icon("mug")
	var player: CutsceneActor = cutscene.actor_node("player")
	assert_string_contains(player.texture_path(), "/player/mug/", "Le joueur prend l'apparence de la photo")
	assert_eq(cutscene.get_node("Bureau/Photo").icon_id, "mug", "La photo du bureau suit le badge")


func test_la_porte_de_la_fin_se_libere() -> void:
	var cutscene := _add("res://story/ending.tscn")
	var door: ToiletDoorVisual = cutscene.get_node("Acteurs/Porte/Visuel")
	assert_true(door.occupied, "Au debut de la fin, le joueur est aux toilettes")
	assert_false(cutscene.actor_node("player").visible, "Le joueur est cache dans les toilettes")
	while not cutscene.is_done():
		cutscene.next_beat()
	assert_false(door.occupied, "La porte doit se liberer")
	assert_true(cutscene.actor_node("player").visible, "Le joueur sort des toilettes")


func test_le_titre_de_l_intro_reste_affiche() -> void:
	var cutscene := _add("res://story/intro.tscn")
	while cutscene.current_index() < CutsceneBeats.beats(CutsceneBeats.INTRO).size() - 1:
		cutscene.next_beat()
	assert_true(cutscene.get_node("Interface/Titre").visible, "Le titre doit s'afficher")
	assert_eq(cutscene.get_node("Interface/Titre").text, "BossHide")
	assert_eq(cutscene.get_node("Interface/SousTitre").text, "Do nothing. Don't get caught.")


# La bulle prend la hauteur de ses lignes, sans ligne vide en dessous
func test_la_bulle_a_la_hauteur_de_son_texte() -> void:
	var cutscene := _add("res://story/intro.tscn")
	# Etape 3 : la plus longue replique du Boss (productivite exceptionnelle)
	while cutscene.current_index() < 3:
		cutscene.next_beat()
	var bubble: SpeechBubble = cutscene.get_node("Interface/Bulle")
	var text: Label = bubble.get_node("Texte")
	var lines := text.get_line_count()
	var expected := lines * text.get_line_height() + (lines - 1) * text.get_theme_constant("line_spacing")
	assert_gt(lines, 1, "Cette replique du Boss tient sur plusieurs lignes")
	assert_almost_eq(bubble.size.y, expected + Cutscene.SPEECH_PADDING.y * 2.0, 2.0, "La bulle ne doit pas avoir de ligne vide")


# La porte des toilettes est au bout de l'open space, contre le mur de beton
func test_la_porte_des_toilettes_est_contre_le_mur() -> void:
	for path: String in SCENES:
		var cutscene := _add(path)
		var door: Control = cutscene.get_node("Acteurs/Porte/Visuel")
		var wall: ColorRect = cutscene.get_node_or_null("Mur")
		assert_not_null(wall, "La scene %s doit avoir un mur" % path)
		if wall:
			var gap := wall.get_global_rect().position.x - door.get_global_rect().end.x
			assert_between(gap, 0.0, 16.0, "La porte doit toucher le mur : %s" % path)


# Des collegues tapent a leur bureau autour du joueur
func test_l_intro_a_des_collegues_au_travail() -> void:
	var cutscene := _add("res://story/intro.tscn")
	var coworkers := cutscene.get_node("Acteurs").get_children().filter(func(node: Node) -> bool: return node.name.begins_with("Employe"))
	assert_gte(coworkers.size(), 3, "L'open space doit avoir au moins 3 collegues")
	var desks := cutscene.get_node("Bureaux").get_children()
	for coworker: CutsceneActor in coworkers:
		assert_eq(coworker.pose(), PlayerLook.WORK, "%s doit taper au clavier" % coworker.name)
		assert_false(coworker.texture_path().contains("/player/classic/"), "%s ne ressemble pas au joueur par defaut" % coworker.name)
		var has_desk := desks.any(func(desk: Control) -> bool: return absf(desk.position.x + desk.size.x / 2.0 - coworker.position.x) < 1.0)
		assert_true(has_desk, "%s doit etre a son bureau" % coworker.name)
	assert_eq(cutscene.get_node("Acteurs/Collegue").kind, CutsceneActor.Kind.COLLEAGUE, "La collegue au mug est la")


# Seul le bureau du joueur porte la plaque YOU
func test_seul_le_bureau_du_joueur_porte_la_plaque_you() -> void:
	var cutscene := _add("res://story/intro.tscn")
	assert_eq(cutscene.get_node("Bureau").plate_text, "YOU")
	for desk: HomeDeskVisual in cutscene.get_node("Bureaux").get_children():
		assert_eq(desk.plate_text, "", "Le bureau d'un collegue n'a pas de plaque YOU")


# Dans la fin, le joueur ne traverse pas le mur : il repart vers la gauche
func test_dans_la_fin_le_joueur_repart_vers_la_gauche() -> void:
	var beats := CutsceneBeats.beats(CutsceneBeats.ENDING)
	var walks := beats.filter(func(beat: Dictionary) -> bool: return beat["action"] == "walk" and beat["actor"] == "player")
	assert_eq(walks.size(), 1)
	assert_lt(float(walks[0]["to_x"]), float(walks[0]["from_x"]), "Le joueur sort des toilettes vers la gauche")


# A la fin de l'intro, le joueur est entre dans les toilettes : cache, porte OCCUPIED
func test_a_la_fin_de_l_intro_le_joueur_est_aux_toilettes() -> void:
	var cutscene := _add("res://story/intro.tscn")
	var door: ToiletDoorVisual = cutscene.get_node("Acteurs/Porte/Visuel")
	assert_false(door.occupied, "Au debut, les toilettes sont libres")
	while cutscene.current_index() < CutsceneBeats.beats(CutsceneBeats.INTRO).size() - 1:
		cutscene.next_beat()
	assert_false(cutscene.actor_node("player").visible, "Le joueur est entre dans les toilettes")
	assert_true(door.occupied, "Le voyant passe a OCCUPIED")
	assert_true(Sfx.played.has(SoundBank.DOOR_UNLOCK), "Le verrou claque quand il s'enferme")
	assert_almost_eq(cutscene.actor_node("player").position.x, door.get_parent().position.x, 16.0, "Il est entre par la porte")


func _intro_index(text: String) -> int:
	var beats := CutsceneBeats.beats(CutsceneBeats.INTRO)
	for i in beats.size():
		if beats[i].get("text", "") == text:
			return i
	return -1


# Le Boss sourit quand il cite le joueur en exemple
func test_le_boss_sourit_quand_il_cite_le_joueur_en_exemple() -> void:
	var cutscene := _add("res://story/intro.tscn")
	var index := _intro_index("This one gets it. Be more like this one!")
	assert_gt(index, -1)
	while cutscene.current_index() < index:
		cutscene.next_beat()
	var boss: CutsceneActor = cutscene.actor_node("boss")
	assert_eq(boss.pose(), ManagerLook.SMILE, "Le Boss sourit")
	assert_string_ends_with(boss.texture_path(), "boss/front_smile.svg")


# Le joueur reflechit ("...") avant de lancer un "synergy" hesitant
func test_le_joueur_reflechit_avant_de_dire_synergy() -> void:
	var beats := CutsceneBeats.beats(CutsceneBeats.INTRO)
	var synergy := _intro_index("Uh... synergy?")
	assert_gt(synergy, 0)
	assert_eq(beats[synergy]["action"], "say", "Il le dit a voix haute")
	assert_eq(beats[synergy - 1]["action"], "think", "Le joueur pense juste avant de repondre")
	assert_eq(beats[synergy - 1]["actor"], "player")
	assert_eq(beats[synergy - 1]["text"], "...", "Il cherche quoi dire")
