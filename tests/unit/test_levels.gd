extends GutTest

const LEVEL_SCRIPT_PATH := "res://level/level.gd"


func _instantiate(path: String) -> Node:
	var scene: PackedScene = load(path)
	return autofree(scene.instantiate())


func test_il_y_a_au_moins_deux_niveaux() -> void:
	assert_gte(Game.LEVELS.size(), 2, "Le jeu doit enchainer plusieurs niveaux")


func test_chaque_niveau_s_instancie_avec_le_script_de_niveau() -> void:
	for path: String in Game.LEVELS:
		assert_true(ResourceLoader.exists(path), "Le niveau doit exister : %s" % path)
		var level := _instantiate(path)
		assert_eq(level.get_script().resource_path, LEVEL_SCRIPT_PATH, "Le niveau doit utiliser level.gd : %s" % path)


func test_chaque_niveau_contient_l_essentiel() -> void:
	for path: String in Game.LEVELS:
		var level := _instantiate(path)
		assert_true(level.get_node_or_null("Player") is CharacterBody2D, "Il faut un joueur : %s" % path)
		assert_true(level.get_node_or_null("Arrivee") is Area2D, "Il faut une arrivee : %s" % path)
		assert_true(level.get_node_or_null("Interface") is CanvasLayer, "Il faut l'interface : %s" % path)
		var managers := level.find_children("*", "", true, false).filter(
			func(node: Node) -> bool: return node.is_in_group("managers"))
		assert_gt(managers.size(), 0, "Il faut au moins un manager : %s" % path)


func test_dans_chaque_niveau_le_joueur_demarre_avant_l_arrivee() -> void:
	for path: String in Game.LEVELS:
		var level := _instantiate(path)
		assert_lt(level.get_node("Player").position.x, level.get_node("Arrivee").position.x, "Le joueur doit demarrer avant l'arrivee : %s" % path)


func test_chaque_niveau_a_un_decor_d_open_space_en_parallaxe() -> void:
	var paths: Array = Game.LEVELS.duplicate()
	paths.append("res://levels/test_collegue.tscn")
	for path: String in paths:
		var scene: PackedScene = load(path)
		var level: Node = add_child_autofree(scene.instantiate())
		var decor := level.get_node_or_null("Decor")
		assert_true(decor is ParallaxBackground, "Le niveau doit avoir un decor : %s" % path)
		if decor == null:
			continue
		assert_lt(decor.layer, 0, "Le decor doit etre derriere le jeu : %s" % path)
		var layer: ParallaxLayer = decor.get_child(0)
		assert_eq(layer.motion_mirroring.x, OfficeBackdrop.TILE_WIDTH, "Le decor doit se repeter : %s" % path)
		assert_lt(layer.motion_scale.x, 1.0, "Le decor doit defiler plus lentement : %s" % path)


# Profondeur : sol en perspective sur le Sol, premier plan flou, vues floues, ombres
func test_chaque_niveau_a_de_la_profondeur() -> void:
	for path: String in Game.LEVELS:
		var level: Node = add_child_autofree(load(path).instantiate())
		var floor_view: FloorPerspective = level.get_node_or_null("SolPerspective")
		assert_not_null(floor_view, "Sol en perspective : %s" % path)
		if floor_view != null:
			assert_eq(floor_view.get_index(), level.get_node("Sol").get_index() + 1, "Dessine juste sur le sol : %s" % path)
			assert_eq(floor_view.floor_rect, (level.get_node("Sol") as Control).get_rect())
		var foreground: ForegroundProps = level.get_node_or_null("PremierPlan")
		assert_not_null(foreground, "Premier plan : %s" % path)
		if foreground != null:
			assert_gt(foreground.props.size(), 0, "Des objets au premier plan : %s" % path)
			assert_eq(foreground.visibility_layer, DepthRules.FOREGROUND_LAYER, "Le premier plan est toujours flou : %s" % path)
		assert_true(level.get_node_or_null("Profondeur") is DepthOfField, "Vue floue du couloir 1 : %s" % path)
		assert_true(level.get_node_or_null("ProfondeurPremierPlan") is DepthOfField, "Vue floue du premier plan : %s" % path)
		assert_true(level.get_node_or_null("MursProfondeur") is DepthWalls, "Murs en profondeur : %s" % path)
		assert_true(level.get_node_or_null("MursProfondeurFond") is DepthWalls, "Murs en profondeur, partie du fond : %s" % path)
		assert_not_null(level.get_node_or_null("Player/Ombre"), "Ombre du joueur : %s" % path)
		for desk in _in_group(level, "desks"):
			assert_not_null(desk.get_node_or_null("Visuel/Ombre"), "Ombre de l'armoire %s : %s" % [desk.name, path])
		for manager in _in_group(level, "managers"):
			assert_not_null(manager.get_node_or_null("Visuel/Ombre"), "Ombre de %s : %s" % [manager.name, path])


func _level_paths() -> Array:
	var paths: Array = Game.LEVELS.duplicate()
	paths.append("res://levels/test_collegue.tscn")
	return paths


func _wall_rect(wall: Node2D) -> Rect2:
	var shape: RectangleShape2D = wall.get_node("CollisionShape2D").shape
	return LevelBounds.wall_rect(wall.position, shape.size)


func test_la_camera_s_arrete_aux_murs_du_batiment() -> void:
	for path: String in _level_paths():
		var scene: PackedScene = load(path)
		var level: Node = add_child_autofree(scene.instantiate())
		var camera: Camera2D = level.get_node("Player/Camera2D")
		assert_eq(camera.limit_left, int(_wall_rect(level.get_node("MurGauche")).position.x), "La camera s'arrete au mur de gauche : %s" % path)
		assert_eq(camera.limit_right, int(_wall_rect(level.get_node("MurDroit")).end.x), "La camera s'arrete au mur de droite : %s" % path)
		assert_eq(camera.limit_bottom, LevelBounds.camera_bottom(level.get_node("Sol").get_rect()), "La camera s'arrete sous le sol : %s" % path)


func test_les_murs_sont_en_beton() -> void:
	for path: String in _level_paths():
		var level := _instantiate(path)
		for wall in ["MurGauche", "MurDroit"]:
			var color: Color = level.get_node(wall + "/Visuel").color
			assert_lt(color.s, 0.15, "Le mur doit etre gris beton, pas rouge : %s %s" % [path, wall])


func test_les_niveaux_n_ont_plus_de_reperes_au_sol() -> void:
	for path: String in _level_paths():
		assert_null(_instantiate(path).get_node_or_null("Reperes"), "Le decor remplace les reperes au sol : %s" % path)


func test_les_murs_montent_jusqu_en_haut_de_l_ecran() -> void:
	var screen_height: float = ProjectSettings.get_setting("display/window/size/viewport_height")
	for path: String in _level_paths():
		var level := _instantiate(path)
		var camera_top := LevelBounds.camera_bottom(level.get_node("Sol").get_rect()) - screen_height
		for wall in ["MurGauche", "MurDroit"]:
			var visual: Control = level.get_node(wall + "/Visuel")
			assert_lte(level.get_node(wall).position.y + visual.offset_top, camera_top, "Le mur doit couvrir tout l'ecran : %s %s" % [path, wall])


func test_le_joueur_demarre_a_son_bureau() -> void:
	for path: String in _level_paths():
		var scene: PackedScene = load(path)
		var level: Node = add_child_autofree(scene.instantiate())
		var desk: Node2D = level.get_node_or_null("BureauPerso")
		assert_not_null(desk, "Le joueur doit avoir son bureau : %s" % path)
		if desk == null:
			continue
		var player: Node2D = level.get_node("Player")
		assert_true(desk.is_in_group("desks"), "C'est un vrai bureau de travail : %s" % path)
		assert_eq(desk.position.x, player.position.x, "Le bureau est au point de depart : %s" % path)
		assert_lt(desk.get_index(), player.get_index(), "Le joueur est dessine devant son bureau : %s" % path)
		assert_gt(desk.position.x - 40.0, _wall_rect(level.get_node("MurGauche")).end.x - 0.1, "Le bureau est dans le batiment : %s" % path)


# Contenu attendu de chaque niveau : managers fixes, patrouilleurs, obstacles optionnels, affiche,
# couloir du fond avec trousseau et placard de menage, limite de temps et sa marge sur le temps expert
const EXPECTED := [
	{"watching": 1, "patrolling": 0, "nodes": [], "sign": true, "closet": false, "patrolling_lane_2": 0, "timed": false, "time_factor": 0.0, "hr": 0},
	{"watching": 2, "patrolling": 0, "nodes": [], "sign": false, "closet": false, "patrolling_lane_2": 0, "timed": false, "time_factor": 0.0, "hr": 0},
	{"watching": 1, "patrolling": 0, "nodes": ["Cle", "Porte"], "sign": true, "closet": false, "patrolling_lane_2": 0, "timed": false, "time_factor": 0.0, "hr": 0},
	{"watching": 0, "patrolling": 2, "nodes": [], "sign": true, "closet": true, "patrolling_lane_2": 0, "timed": false, "time_factor": 0.0, "hr": 0},
	{"watching": 1, "patrolling": 1, "nodes": ["PostIt", "PorteDigicode"], "sign": true, "closet": true, "patrolling_lane_2": 0, "timed": false, "time_factor": 0.0, "hr": 0},
	{"watching": 1, "patrolling": 1, "nodes": ["Collegue"], "sign": true, "closet": true, "patrolling_lane_2": 0, "timed": false, "time_factor": 0.0, "hr": 0},
	{"watching": 1, "patrolling": 1, "nodes": ["Cle", "Porte"], "sign": false, "closet": true, "patrolling_lane_2": 1, "timed": false, "time_factor": 0.0, "hr": 0},
	{"watching": 2, "patrolling": 1, "nodes": ["PostIt", "PorteDigicode", "Collegue"], "sign": false, "closet": true, "patrolling_lane_2": 1, "timed": false, "time_factor": 0.0, "hr": 0},
	{"watching": 2, "patrolling": 1, "nodes": ["Cle", "Porte", "PostIt", "PorteDigicode", "Collegue"], "sign": true, "closet": true, "patrolling_lane_2": 1, "timed": true, "time_factor": 2.0, "hr": 0},
	{"watching": 2, "patrolling": 2, "nodes": ["Cle", "Porte", "PostIt", "PorteDigicode", "Collegue"], "sign": false, "closet": true, "patrolling_lane_2": 1, "timed": true, "time_factor": 1.75, "hr": 0},
	{"watching": 2, "patrolling": 2, "nodes": ["Cle", "Porte", "PostIt", "PorteDigicode", "Collegue"], "sign": true, "closet": true, "patrolling_lane_2": 1, "timed": true, "time_factor": 1.5, "hr": 2},
]
const OPTIONAL_NODES := ["Cle", "Porte", "PostIt", "PorteDigicode", "Collegue"]
const DESK_HALF_WIDTH := 40.0
const PATROL_SCRIPT := preload("res://manager/patrolling_manager.gd")
const HR_SCRIPT := preload("res://manager/hr_manager.gd")
const HR_GROUP := "hr_managers"


func _in_group(level: Node, group: String) -> Array:
	return level.find_children("*", "", true, false).filter(
		func(node: Node) -> bool: return node.is_in_group(group))


# Armoires d'un couloir (le bureau du joueur est dans le couloir 1)
func _desks_x(level: Node, lane := LaneRules.Lane.LANE_1) -> Array:
	return _in_group(level, "desks").filter(func(desk: Node) -> bool: return desk.lane == lane).map(
		func(desk: Node2D) -> float: return desk.global_position.x)


func _patrols(level: Node, lane: LaneRules.Lane) -> Array:
	return _in_group(level, "patrolling_managers").filter(func(patrol: Node) -> bool: return patrol.lane == lane)


# Couloirs que voit un manager : le Boss voit les deux, une patrouille seulement le sien
func _watched_lanes(manager: Node) -> Array:
	if manager.is_in_group("patrolling_managers") or manager.is_in_group(HR_GROUP):
		return [manager.lane]
	return [LaneRules.Lane.LANE_1, LaneRules.Lane.LANE_2]


func test_le_jeu_compte_onze_niveaux() -> void:
	assert_eq(Game.LEVELS.size(), 11, "Le jeu doit avoir 11 niveaux")
	assert_eq(EXPECTED.size(), Game.LEVELS.size(), "Chaque niveau a son contenu attendu")


func test_chaque_niveau_introduit_ses_mecaniques() -> void:
	for i in Game.LEVELS.size():
		var path: String = Game.LEVELS[i]
		var level := _instantiate(path)
		var expected: Dictionary = EXPECTED[i]
		var patrols := _in_group(level, "patrolling_managers").size()
		var hr := _in_group(level, HR_GROUP).size()
		assert_eq(_patrols(level, LaneRules.Lane.LANE_1).size(), expected["patrolling"], "Nombre de patrouilleurs du couloir 1 : %s" % path)
		assert_eq(_patrols(level, LaneRules.Lane.LANE_2).size(), expected["patrolling_lane_2"], "Nombre de patrouilleurs du couloir 2 : %s" % path)
		assert_eq(hr, expected["hr"], "Nombre de RH : %s" % path)
		assert_eq(_in_group(level, "managers").size() - patrols - hr, expected["watching"], "Nombre de managers fixes : %s" % path)
		for name: String in OPTIONAL_NODES:
			assert_eq(level.has_node(name), name in expected["nodes"], "%s present ou absent comme prevu : %s" % [name, path])


func test_les_affiches_de_tutoriel_annoncent_les_nouveautes() -> void:
	for i in Game.LEVELS.size():
		var path: String = Game.LEVELS[i]
		var signs := _instantiate(path).find_children("*", "Node2D", true, false).filter(
			func(node: Node) -> bool: return node is TutorialSign)
		assert_eq(signs.size() > 0, EXPECTED[i]["sign"], "Affiche de tutoriel comme prevu : %s" % path)
		for sign: TutorialSign in signs:
			assert_ne(sign.text, "", "L'affiche doit avoir un texte : %s" % path)


func test_la_camera_zoome_et_les_affiches_restent_a_l_ecran() -> void:
	var screen_height: float = ProjectSettings.get_setting("display/window/size/viewport_height")
	for path: String in _level_paths():
		var level: Node = add_child_autofree(load(path).instantiate())
		var camera: Camera2D = level.get_node("Player/Camera2D")
		assert_eq(camera.zoom, Vector2.ONE * LevelBounds.CAMERA_ZOOM, "La camera doit zoomer : %s" % path)
		var camera_top := LevelBounds.camera_bottom(level.get_node("Sol").get_rect()) - screen_height / camera.zoom.y
		for sign in level.find_children("*", "Node2D", true, false).filter(func(node: Node) -> bool: return node is TutorialSign):
			var top: float = sign.position.y + sign.get_node("Feuille").offset_top
			assert_gte(top, camera_top, "L'affiche doit rester a l'ecran malgre le zoom : %s" % path)


func test_seuls_les_derniers_niveaux_ont_une_limite_de_temps() -> void:
	for i in Game.LEVELS.size():
		var path: String = Game.LEVELS[i]
		var limit: float = _instantiate(path).time_limit
		assert_eq(limit > 0.0, EXPECTED[i]["timed"], "Limite de temps comme prevu : %s" % path)


# Niveaux qui introduisent une mecanique : ils peuvent etre plus faciles que le precedent
const INTRO_LEVELS := [3, 4, 5, 6, 11]


func test_chaque_niveau_a_son_temps_de_reference() -> void:
	for path: String in Game.LEVELS:
		var level := _instantiate(path)
		var par: float = DifficultyEstimate.par_time(LevelLayout.read(level))
		assert_eq(level.par_time, par, "Temps de reference = temps expert arrondi : %s" % path)


func test_la_marge_des_niveaux_minutes_se_resserre() -> void:
	var previous_factor := INF
	for i in Game.LEVELS.size():
		if not EXPECTED[i]["timed"]:
			continue
		var path: String = Game.LEVELS[i]
		var level := _instantiate(path)
		var factor: float = EXPECTED[i]["time_factor"]
		assert_lt(factor, previous_factor, "La marge doit se resserrer : %s" % path)
		assert_gt(factor, 1.0, "Le niveau doit rester faisable : %s" % path)
		assert_eq(level.time_limit, DifficultyEstimate.time_limit_for(LevelLayout.read(level), factor), "Limite = temps expert x marge : %s" % path)
		previous_factor = factor


func test_la_difficulte_monte_en_dents_de_scie() -> void:
	var indices := []
	gut.p("niveau | temps expert | par | limite | indice")
	for i in Game.LEVELS.size():
		var level := _instantiate(Game.LEVELS[i])
		var layout := LevelLayout.read(level)
		indices.append(DifficultyEstimate.index(layout))
		gut.p("%2d | %5.1f s | %3d s | %3d s | %5.2f" % [i + 1, DifficultyEstimate.expert_time(layout), level.par_time, level.time_limit, indices[-1]])
	assert_eq(DifficultyEstimate.saw_tooth_faults(indices, INTRO_LEVELS), [], "Niveaux hors de la courbe")


func test_chaque_manager_fixe_a_un_bureau_dans_sa_zone() -> void:
	for path: String in Game.LEVELS:
		var level := _instantiate(path)
		for manager: Node2D in _watching_managers(level):
			var half_zone: float = manager.get_node("Zone/CollisionShape2D").shape.size.x / 2.0
			var covered := _desks_x(level).filter(
				func(x: float) -> bool: return absf(x - manager.position.x) <= half_zone - DESK_HALF_WIDTH)
			assert_gt(covered.size(), 0, "Un bureau doit abriter le joueur dans la zone de %s : %s" % [manager.name, path])


func test_chaque_patrouilleur_a_un_bureau_sur_sa_ronde() -> void:
	for path: String in Game.LEVELS:
		var level := _instantiate(path)
		for manager: Node2D in _in_group(level, "patrolling_managers"):
			assert_lt(manager.left_limit, manager.right_limit, "Limites dans l'ordre : %s" % path)
			var covered := _desks_x(level, manager.lane).filter(
				func(x: float) -> bool: return x >= manager.left_limit and x <= manager.right_limit)
			assert_gt(covered.size(), 0, "Une armoire de son couloir doit etre sur la ronde de %s : %s" % [manager.name, path])


func test_les_managers_fixes_d_un_niveau_ne_sont_pas_synchrones() -> void:
	for path: String in Game.LEVELS:
		var level := _instantiate(path)
		var offsets := {}
		var watching := _watching_managers(level)
		for manager: Node2D in watching:
			offsets[manager.start_offset] = true
		assert_eq(offsets.size(), watching.size(), "Chaque manager fixe a son propre decalage : %s" % path)


func test_les_obstacles_sont_dans_l_ordre_sur_le_chemin() -> void:
	for path: String in Game.LEVELS:
		var level := _instantiate(path)
		var start: float = level.get_node("Player").position.x
		var goal: float = level.get_node("Arrivee").position.x
		for door in ["Porte", "PorteDigicode"]:
			if level.has_node(door):
				var x: float = level.get_node(door).position.x
				assert_true(x > start and x < goal, "%s entre le depart et l'arrivee : %s" % [door, path])
		if level.has_node("Cle"):
			var key_x: float = level.get_node("Cle").position.x
			assert_lt(key_x, level.get_node("Porte").position.x, "La cle avant sa porte : %s" % path)
			assert_true(key_x in _desks_x(level), "La cle est posee sur un bureau : %s" % path)
		if level.has_node("PostIt"):
			var post_it_x: float = level.get_node("PostIt").position.x
			assert_true(post_it_x > start and post_it_x < level.get_node("PorteDigicode").position.x, "Le post-it avant le digicode : %s" % path)
		if level.has_node("Collegue"):
			var colleague_x: float = level.get_node("Collegue").position.x
			assert_true(colleague_x > start and colleague_x < goal, "Le collegue sur le chemin : %s" % path)


func test_les_niveaux_s_allongent() -> void:
	var previous := 0.0
	for path: String in Game.LEVELS:
		var level := _instantiate(path)
		var width: float = level.get_node("MurDroit").position.x - level.get_node("MurGauche").position.x
		assert_gte(width, previous, "Un niveau n'est pas plus court que le precedent : %s" % path)
		previous = width


# Les Boss : ni patrouilleurs, ni RH
func _watching_managers(level: Node) -> Array:
	return _in_group(level, "managers").filter(
		func(manager: Node) -> bool: return not manager.is_in_group("patrolling_managers") and not manager.is_in_group(HR_GROUP))


# Etendue surveillee : la zone d'un manager fixe, la ronde d'un patrouilleur plus sa vision, ou la
# bande d'une RH a son poste
func _watched_span(manager: Node2D) -> Vector2:
	if manager.is_in_group("patrolling_managers"):
		return Vector2(manager.left_limit - PATROL_SCRIPT.VISION_LENGTH, manager.right_limit + PATROL_SCRIPT.VISION_LENGTH)
	if manager.is_in_group(HR_GROUP):
		return Vector2(manager.position.x - HR_SCRIPT.ZONE_WIDTH / 2.0, manager.position.x + HR_SCRIPT.ZONE_WIDTH / 2.0)
	var half_zone: float = manager.get_node("Zone/CollisionShape2D").shape.size.x / 2.0
	return Vector2(manager.position.x - half_zone, manager.position.x + half_zone)


func test_les_zones_des_managers_ne_se_chevauchent_pas() -> void:
	for path: String in Game.LEVELS:
		var managers := _in_group(_instantiate(path), "managers")
		for a in managers.size():
			for b in range(a + 1, managers.size()):
				if not LaneRules.watched_lanes_overlap(_watched_lanes(managers[a]), _watched_lanes(managers[b])):
					continue
				var span_a := _watched_span(managers[a])
				var span_b := _watched_span(managers[b])
				assert_true(span_a.y <= span_b.x or span_b.y <= span_a.x, "%s et %s se chevauchent : %s" % [managers[a].name, managers[b].name, path])


func test_les_managers_fixes_balaient_sans_pause_au_dessus_d_un_bureau_central() -> void:
	for path: String in Game.LEVELS:
		var level := _instantiate(path)
		for manager: Node2D in _watching_managers(level):
			assert_eq(manager.back_duration, 0.0, "%s ne se retourne jamais : %s" % [manager.name, path])
			var span := _watched_span(manager)
			var desks := _desks_x(level).filter(func(x: float) -> bool: return x > span.x and x < span.y)
			assert_eq(desks, [manager.position.x], "Un seul bureau, au milieu de la zone de %s : %s" % [manager.name, path])
			# Si un couloir 2 traverse sa zone, une armoire du couloir 2 y abrite aussi le joueur
			var crossed := _corridors(level).any(func(corridor: Corridor2) -> bool:
				var corridor_span := _corridor_span(corridor)
				return corridor_span.x < span.y and corridor_span.y > span.x)
			var back_desks := _desks_x(level, LaneRules.Lane.LANE_2).filter(func(x: float) -> bool: return x > span.x and x < span.y)
			assert_eq(back_desks.size(), 1 if crossed else 0, "Une armoire du couloir 2 sous %s si un couloir 2 traverse sa zone : %s" % [manager.name, path])


func _all_level_paths() -> Array:
	var paths: Array = Game.LEVELS.duplicate()
	paths.append_array(["res://levels/test_mecaniques.tscn", "res://levels/test_collegue.tscn", "res://levels/test_reussite.tscn"])
	return paths


func test_chaque_porte_a_son_style() -> void:
	for path: String in _all_level_paths():
		var level := _instantiate(path)
		var door := level.get_node_or_null("Porte")
		if door:
			assert_eq(door.get_node("Visuel").style, DoorVisual.Style.KEY, "La porte a cle a une serrure : %s" % path)
		var code_door := level.get_node_or_null("PorteDigicode")
		if code_door:
			assert_eq(code_door.get_node("Visuel").style, DoorVisual.Style.KEYPAD, "La porte a digicode a son clavier : %s" % path)


func test_l_arrivee_est_la_porte_des_toilettes() -> void:
	for path: String in _all_level_paths():
		var level := _instantiate(path)
		var visual := level.get_node_or_null("Arrivee/Visuel")
		assert_true(visual is ToiletDoorVisual, "L'arrivee doit etre la porte des toilettes : %s" % path)
		if visual is ToiletDoorVisual:
			assert_false(visual.occupied, "Les toilettes sont libres au depart : %s" % path)


const DOOR_NAMES := ["Porte", "PorteDigicode"]


func test_les_pieces_cachees_s_arretent_au_mur_droit() -> void:
	for path: String in _all_level_paths():
		var level: Node = add_child_autofree(load(path).instantiate())
		var wall_left := _wall_rect(level.get_node("MurDroit")).position.x
		for door_name: String in DOOR_NAMES:
			var door: Node2D = level.get_node_or_null(door_name)
			if door == null:
				continue
			var cover: ColorRect = door.get_node("Cache")
			assert_eq(door.position.x + cover.get_rect().end.x, wall_left, "%s : le cache de %s va jusqu'au mur droit" % [path, door_name])


func test_les_managers_connaissent_les_portes_du_niveau() -> void:
	for path: String in _all_level_paths():
		var level: Node = add_child_autofree(load(path).instantiate())
		var doors := DOOR_NAMES.map(func(door_name: String) -> Node: return level.get_node_or_null(door_name)).filter(
			func(door: Node) -> bool: return door != null)
		for manager: Node in _in_group(level, "managers"):
			assert_eq(manager.doors, doors, "%s : %s ne voit pas a travers les portes fermees" % [path, manager.name])


func test_l_affiche_du_niveau_3_indique_la_touche_de_la_cle() -> void:
	var level := _instantiate("res://levels/level_03.tscn")
	var sign: TutorialSign = level.find_children("*", "Node2D", true, false).filter(
		func(node: Node) -> bool: return node is TutorialSign)[0]
	assert_string_contains(sign.displayed_text(), "Press F", "L'affiche doit dire comment prendre la cle")


func _corridors(level: Node) -> Array:
	return level.find_children("*", "", true, false).filter(func(node: Node) -> bool: return node is Corridor2)


func _corridor_span(corridor: Corridor2) -> Vector2:
	return Vector2(corridor.position.x, corridor.position.x + corridor.length)


func _in_a_corridor(level: Node, x: float, margin_left: float, margin_right: float) -> bool:
	for corridor: Corridor2 in _corridors(level):
		var span := _corridor_span(corridor)
		if x >= span.x + margin_left and x <= span.y - margin_right:
			return true
	return false


func test_les_niveaux_prevus_ont_un_couloir_du_fond_et_un_placard() -> void:
	for i in Game.LEVELS.size():
		var path: String = Game.LEVELS[i]
		var level := _instantiate(path)
		var expected: bool = EXPECTED[i]["closet"]
		assert_eq(level.has_node("Placard"), expected, "Placard de menage comme prevu : %s" % path)
		assert_eq(level.has_node("CleConcierge"), expected, "Trousseau du concierge comme prevu : %s" % path)
		assert_eq(_corridors(level).size() > 0, expected, "Couloir du fond comme prevu : %s" % path)


func _doors_x(level: Node) -> Array:
	var result := []
	for door in ["Porte", "PorteDigicode"]:
		if level.has_node(door):
			result.append(level.get_node(door).position.x)
	return result


# Les couloirs du fond se poursuivent sur tout l'etage, comme le couloir 1 : d'un mur a l'autre
func test_les_couloirs_du_fond_vont_d_un_mur_a_l_autre() -> void:
	for path: String in Game.LEVELS:
		var level := _instantiate(path)
		var left_wall := _wall_rect(level.get_node("MurGauche")).end.x
		var right_wall := _wall_rect(level.get_node("MurDroit")).position.x
		for corridor: Corridor2 in _corridors(level):
			var span := _corridor_span(corridor)
			assert_almost_eq(span.x, left_wall, 0.5, "%s part du mur gauche : %s" % [corridor.name, path])
			assert_almost_eq(span.y, right_wall, 0.5, "%s va jusqu'au mur droit : %s" % [corridor.name, path])
			for wall: float in corridor.walls:
				assert_between(span.x + wall, span.x + 100.0, span.y - 100.0, "Mur du couloir 2 dans le couloir : %s" % path)


# Une portion du couloir 2 sans ouverture est un mur plein : plus de cloison basse, rien du fond dedans
func test_les_portions_sans_ouverture_sont_un_mur_plein() -> void:
	var closed_levels := []
	for path: String in Game.LEVELS:
		var level: Node = add_child_autofree(load(path).instantiate())
		var walls: DepthWalls = level.get_node("MursProfondeur")
		for corridor: Corridor2 in _corridors(level):
			var cuts := _lane_2_cuts(level, corridor)
			var bounds: Array = [corridor.span().x] + cuts + [corridor.span().y]
			for i in bounds.size() - 1:
				var a: float = bounds[i]
				var b: float = bounds[i + 1]
				var open: bool = corridor.passages_x().any(func(x: float) -> bool: return x > a and x < b)
				var covered := walls.solid_spans.any(func(span: Vector2) -> bool: return span.x <= a + 30.0 and span.y >= b - 30.0)
				assert_eq(covered, not open, "Portion %d..%d du couloir 2 en mur plein seulement sans ouverture : %s" % [a, b, path])
		for span: Vector2 in walls.solid_spans:
			closed_levels.append(path)
			var partition: Corridor2Visual = level.get_node("Couloir2/Cloison")
			var local: Vector2 = span - Vector2.ONE * (level.get_node("Couloir2") as Node2D).global_position.x
			assert_true(partition.cuts.has(local), "Plus de cloison basse devant le mur plein : %s" % path)
			for node: Node2D in _lane_2_things(level):
				assert_false(node.global_position.x > span.x and node.global_position.x < span.y, "%s n'est pas dans le mur plein : %s" % [node.name, path])
	assert_true(closed_levels.has("res://levels/level_05.tscn"), "Au niveau 5, la salle avant le digicode n'a pas de couloir 2")
	assert_false(closed_levels.has("res://levels/level_04.tscn"), "Au niveau 4, le couloir 2 est ouvert partout")


func _lane_2_things(level: Node) -> Array:
	var things := []
	for node: Node in _in_group(level, "desks") + _in_group(level, "managers"):
		if node is Node2D and node.position.y < -50.0:
			things.append(node)
	for name: String in ["CleConcierge", "Placard"]:
		if level.get_node_or_null(name) != null:
			things.append(level.get_node(name))
	return things


# Portions du couloir 2 ou l'on peut marcher : coupees par les portes et les murs du couloir 2
func _lane_2_cuts(level: Node, corridor: Corridor2) -> Array:
	var cuts: Array = _doors_x(level) + corridor.walls_x()
	cuts.sort()
	return cuts


func _same_portion(cuts: Array, a: float, b: float) -> bool:
	return not cuts.any(func(cut: float) -> bool: return cut > minf(a, b) and cut < maxf(a, b))


func test_on_ne_depasse_jamais_la_collegue_par_le_fond() -> void:
	for path: String in Game.LEVELS:
		var level: Node = add_child_autofree(load(path).instantiate())
		if not level.has_node("Collegue"):
			continue
		var colleague_x: float = level.get_node("Collegue").position.x
		for corridor: Corridor2 in _corridors(level):
			var cuts := _lane_2_cuts(level, corridor)
			for before: float in corridor.passages_x():
				for after: float in corridor.passages_x():
					if before < colleague_x and after > colleague_x:
						assert_false(_same_portion(cuts, before, after),
							"Ouvertures %d et %d de part et d'autre de la collegue sans mur ni porte entre elles : on eviterait sa question (%s)" % [before, after, path])


func test_les_passages_sont_dans_leur_couloir_et_bien_visibles() -> void:
	for path: String in Game.LEVELS:
		var level: Node = add_child_autofree(load(path).instantiate())
		var desks: Array = _desks_x(level) + _desks_x(level, LaneRules.Lane.LANE_2)
		desks.append(level.get_node("Player").position.x)
		for corridor: Corridor2 in _corridors(level):
			var span := _corridor_span(corridor)
			assert_gt(corridor.passages.size(), 0, "%s a au moins une ouverture : %s" % [corridor.name, path])
			var half := LaneRules.PASSAGE_WIDTH / 2.0
			for x: float in corridor.passages_x():
				assert_true(x - half >= span.x + Corridor2.END_MARGIN and x + half <= span.y - Corridor2.END_MARGIN, "Ouverture %d loin des murs du batiment : %s" % [x, path])
				for cut: float in _lane_2_cuts(level, corridor):
					assert_gt(absf(x - cut), DepthWalls.DOOR_HALF_WIDTH + half + 20.0, "Ouverture %d loin d'une porte ou d'un mur du couloir 2 : %s" % [x, path])
				for desk_x: float in desks:
					assert_gt(absf(x - desk_x), DESK_HALF_WIDTH + half, "Une armoire ou le bureau du joueur ne cache pas l'ouverture %d : %s" % [x, path])


func test_le_trousseau_puis_le_placard_sont_au_fond_apres_les_portes() -> void:
	for path: String in Game.LEVELS:
		var level := _instantiate(path)
		if not level.has_node("Placard"):
			continue
		var keys_x: float = level.get_node("CleConcierge").position.x
		var closet_x: float = level.get_node("Placard").position.x
		assert_true(_in_a_corridor(level, keys_x, 30.0, 30.0), "Le trousseau est dans un couloir du fond : %s" % path)
		# La porte, puis le seau a sa droite, restent loin des murs du batiment
		assert_true(_in_a_corridor(level, closet_x, 60.0, 90.0), "Le placard est dans un couloir du fond, loin des murs : %s" % path)
		for cut: float in _doors_x(level):
			assert_gt(absf(closet_x - cut), 60.0, "Le placard n'est pas colle au mur d'une porte : %s" % path)
		assert_lt(keys_x, closet_x, "Le trousseau avant le placard : %s" % path)
		for door in ["Porte", "PorteDigicode"]:
			if level.has_node(door):
				assert_gt(closet_x, level.get_node(door).position.x, "Le placard est derriere %s : ouvrir les portes reste obligatoire (%s)" % [door, path])


func test_l_affiche_du_niveau_4_presente_le_couloir_du_fond() -> void:
	var level := _instantiate("res://levels/level_04.tscn")
	var texts := level.find_children("*", "Node2D", true, false).filter(
		func(node: Node) -> bool: return node is TutorialSign).map(func(sign: TutorialSign) -> String: return sign.displayed_text())
	assert_true(texts.any(func(text: String) -> bool: return text.contains(KeyBindings.label("move_up")) and text.contains("partition")),
		"Une affiche du niveau 4 dit comment passer derriere la cloison")


func test_ce_qui_est_dans_le_couloir_2_est_a_sa_hauteur_et_dans_un_couloir() -> void:
	var margin := Corridor2.END_MARGIN
	for path: String in Game.LEVELS:
		var level := _instantiate(path)
		for name in ["Placard", "CleConcierge"]:
			if level.has_node(name):
				assert_eq(level.get_node(name).position.y, LaneRules.LANE_2_Y, "%s a la hauteur du couloir 2 : %s" % [name, path])
		for desk: Node2D in _in_group(level, "desks"):
			assert_eq(desk.position.y, LaneRules.lane_y(desk.lane), "%s a la hauteur de son couloir : %s" % [desk.name, path])
			if desk.lane == LaneRules.Lane.LANE_2:
				assert_true(_in_a_corridor(level, desk.global_position.x, margin, margin), "%s dans un couloir 2, loin des murs : %s" % [desk.name, path])
		for hr: Node2D in _in_group(level, HR_GROUP):
			assert_eq(hr.position.y, LaneRules.lane_y(hr.lane), "%s a la hauteur de son couloir : %s" % [hr.name, path])
			if hr.lane == LaneRules.Lane.LANE_2:
				assert_true(_in_a_corridor(level, hr.position.x, margin, margin), "%s dans un couloir 2, loin des murs : %s" % [hr.name, path])
		for patrol: Node2D in _in_group(level, "patrolling_managers"):
			assert_eq(patrol.position.y, LaneRules.lane_y(patrol.lane), "%s a la hauteur de son couloir : %s" % [patrol.name, path])
			if patrol.lane == LaneRules.Lane.LANE_2:
				var same_corridor := _corridors(level).any(func(corridor: Corridor2) -> bool:
					var span := _corridor_span(corridor)
					return patrol.left_limit >= span.x + margin and patrol.right_limit <= span.y - margin 						and _same_portion(_lane_2_cuts(level, corridor), patrol.left_limit, patrol.right_limit))
				assert_true(same_corridor, "La ronde de %s reste dans une portion du couloir 2, sans traverser de porte ni de mur : %s" % [patrol.name, path])


# Le lisere rouge du regard du Boss marque le sol de chaque couloir du niveau
func test_le_regard_du_boss_marque_chaque_couloir() -> void:
	for path: String in Game.LEVELS:
		var level: Node = add_child_autofree(load(path).instantiate())
		var has_lane_2 := not _corridors(level).is_empty()
		for manager in _in_group(level, "managers"):
			var back: VisionCone = manager.get_node_or_null("SecteurVisuelSol")
			if back != null:
				assert_eq(not is_nan(back.lane_line_y), has_lane_2, "Lisere au couloir 2 de %s seulement s'il existe : %s" % [manager.name, path])


# Chaque RH peut etre contournee : une ouverture du couloir 2 a portee de sifflet, hors de sa bande, dans
# la meme portion qu'elle, d'ou siffler puis changer de couloir sans etre vu
func test_chaque_rh_a_une_ouverture_a_portee_de_sifflet_hors_de_sa_bande() -> void:
	for path: String in Game.LEVELS:
		var level: Node = add_child_autofree(load(path).instantiate())
		for hr: Node2D in _in_group(level, HR_GROUP):
			var span := _watched_span(hr)
			var found := false
			for corridor: Corridor2 in _corridors(level):
				var cuts := _lane_2_cuts(level, corridor)
				for x: float in corridor.passages_x():
					var outside := x + LaneRules.PASSAGE_WIDTH / 2.0 < span.x or x - LaneRules.PASSAGE_WIDTH / 2.0 > span.y
					if outside and absf(x - hr.position.x) <= Whistle.RADIUS and _same_portion(cuts, x, hr.position.x):
						found = true
			assert_true(found, "%s a une ouverture d'ou l'attirer : %s" % [hr.name, path])


func test_la_rh_apparait_au_niveau_11() -> void:
	for i in Game.LEVELS.size():
		var hr := _in_group(_instantiate(Game.LEVELS[i]), HR_GROUP)
		assert_eq(hr.size() > 0, i == 10, "Seul le niveau 11 a des RH : %s" % Game.LEVELS[i])
	var level := _instantiate("res://levels/level_11.tscn")
	var lanes := _in_group(level, HR_GROUP).map(func(hr: Node) -> int: return hr.lane)
	assert_true(LaneRules.Lane.LANE_1 in lanes and LaneRules.Lane.LANE_2 in lanes, "Une RH dans chaque couloir")
	var signs := level.find_children("*", "Node2D", true, false).filter(func(node: Node) -> bool: return node is TutorialSign)
	assert_true(signs.any(func(sign: TutorialSign) -> bool: return sign.displayed_text().contains(KeyBindings.label("whistle"))),
		"L'affiche du niveau 11 nomme la touche du sifflet")


func _building(level: Node) -> Vector2:
	return Vector2(_wall_rect(level.get_node("MurGauche")).end.x, _wall_rect(level.get_node("MurDroit")).position.x)


# Sans couloir 2, le Boss du fond et les murs de fin reposent quand meme sur un sol, d'un mur a l'autre
func test_le_sol_du_fond_va_d_un_mur_a_l_autre() -> void:
	for path: String in Game.LEVELS:
		var level: Node = add_child_autofree(load(path).instantiate())
		var back_floor: Corridor2Visual = level.get_node_or_null("SolDuFond")
		if not _in_group(level, Corridor2.GROUP).is_empty():
			assert_null(back_floor, "Le couloir 2 a deja sa moquette : %s" % path)
			continue
		assert_not_null(back_floor, "Un sol au fond : %s" % path)
		if back_floor == null:
			continue
		var building := _building(level)
		assert_eq(back_floor.part, Corridor2Visual.Part.FLOOR, "Seulement la moquette, sans cloison : %s" % path)
		assert_eq(back_floor.position.x, building.x, "Depuis le mur de gauche : %s" % path)
		assert_eq(back_floor.position.x + back_floor.length, building.y, "Jusqu'au mur de droite : %s" % path)
		assert_true(back_floor.passages.is_empty(), "Pas d'ouverture peinte : %s" % path)
		assert_lt(back_floor.get_index(), level.get_node("MursProfondeurFond").get_index(), "Les murs de fin reposent dessus : %s" % path)


# La porte des toilettes est prise dans un mur qui traverse toute la profondeur, comme les autres portes
func test_la_porte_des_toilettes_est_prise_dans_un_mur() -> void:
	for path: String in Game.LEVELS:
		var level: Node = add_child_autofree(load(path).instantiate())
		var goal: Node2D = level.get_node("Arrivee")
		var door_left: float = goal.position.x + (goal.get_node("Visuel") as Control).offset_left
		var wall := Vector2(door_left, _building(level).y)
		for name: String in ["MursProfondeur", "MursProfondeurFond"]:
			assert_eq(level.get_node(name).toilet_wall, wall, "Mur des toilettes dessine : %s %s" % [name, path])
		for corridor: Corridor2 in _in_group(level, Corridor2.GROUP):
			assert_lte(corridor.segment_span(door_left - 10.0).y, door_left, "Le couloir 2 s'arrete au mur des toilettes : %s" % path)


# Le mur plein d'une salle sans ouverture et le mur de la porte qui la ferme ne font qu'un
func test_le_mur_plein_rejoint_le_mur_de_la_porte() -> void:
	assert_eq(DepthWalls.SOLID, DepthWalls.DOORWAY_WALL, "Meme beton")
	for path: String in Game.LEVELS:
		var level: Node = add_child_autofree(load(path).instantiate())
		var walls: DepthWalls = level.get_node("MursProfondeur")
		for door: Node2D in walls.doors:
			var edges: Array = walls.drawn_door_edges(door)
			for span: Vector2 in walls.solid_spans:
				for edge: float in [door.position.x - DepthWalls.DOOR_HALF_WIDTH, door.position.x + DepthWalls.DOOR_HALF_WIDTH]:
					if is_equal_approx(edge, span.x) or is_equal_approx(edge, span.y):
						assert_false(edge in edges, "Pas d'arete entre le mur plein et la porte %s : %s" % [door.name, path])
						var rect: Rect2 = walls.solid_rect(span)
						assert_true(rect.position.x <= edge + 0.5 and rect.end.x >= edge - 0.5, "Le mur plein touche la porte %s : %s" % [door.name, path])


# Le post-it est colle sur un mur : le mur plein de sa salle, ou la cloison basse devant le couloir 2
func test_le_post_it_est_colle_sur_un_mur() -> void:
	for path: String in Game.LEVELS:
		var level: Node = add_child_autofree(load(path).instantiate())
		var post_it: Node2D = level.get_node_or_null("PostIt")
		var corridors := _in_group(level, Corridor2.GROUP)
		if post_it == null or corridors.is_empty():
			continue
		var x := post_it.position.x
		var on_solid: bool = level.get_node("MursProfondeur").solid_spans.any(
			func(span: Vector2) -> bool: return x > span.x and x < span.y)
		if on_solid:
			continue
		var visual: Control = post_it.get_node("Visuel")
		assert_gte(post_it.position.y + visual.offset_top, Corridor2Visual.PARTITION_TOP, "Sur la cloison, pas au-dessus : %s" % path)
		assert_lte(post_it.position.y + visual.offset_bottom, Corridor2Visual.FLOOR_Y, "Sur la cloison, pas sous le sol : %s" % path)
		for corridor: Corridor2 in corridors:
			for passage: float in corridor.passages_x():
				assert_gt(absf(x - passage), LaneRules.PASSAGE_WIDTH / 2.0 + visual.size.x / 2.0, "Pas dans une ouverture : %s" % path)


# Les managers du couloir 2 ne voient pas au-dela des murs de leur portion, meme attires
func test_les_managers_du_couloir_2_connaissent_les_murs_de_leur_couloir() -> void:
	for path: String in Game.LEVELS:
		var level: Node = add_child_autofree(load(path).instantiate())
		for manager: Node in _in_group(level, "patrolling_managers") + _in_group(level, HR_GROUP):
			if manager.lane != LaneRules.Lane.LANE_2:
				assert_eq(manager.walls, [], "Le couloir 1 n'a pas de murs a part les portes : %s %s" % [manager.name, path])
				continue
			var corridor: Corridor2 = level._corridor_at(manager.global_position.x)
			assert_eq(manager.walls, corridor.blocks(), "Murs du couloir 2 : %s %s" % [manager.name, path])


func test_une_patrouille_du_couloir_2_attiree_ne_voit_pas_derriere_le_mur() -> void:
	var level: Node = add_child_autofree(load(Game.LEVELS[9]).instantiate())
	var patrol: Node2D = level.get_node("ManagerPatrouilleFond")
	level._attract_patrols(level.get_node("Collegue").position.x, ManagerPatrol.RUSH_FACTOR)
	# 4 s : arrivee au pas de course, et encore en attente (ManagerPatrol.ATTRACT_WAIT)
	for i in 240:
		patrol._physics_process(1.0 / 60.0)
	assert_true(patrol.is_attracted(), "Encore attiree")
	var cone: VisionCone = patrol.get_node("ZoneVisuelle")
	var seen := Vector2(patrol.position.x + cone.left_x, patrol.position.x + cone.right_x)
	for wall: Vector2 in patrol.walls:
		assert_false(seen.x < wall.x and seen.y > wall.y, "La vue traverse le mur %s : %s" % [wall, seen])
		assert_false(seen.x < wall.y - 0.5 and seen.y > wall.x + 0.5, "La vue entre dans le mur %s : %s" % [wall, seen])


# Sans couloir 2, le fond n'est pas vide : la cloison basse d'un mur a l'autre, et du mobilier derriere
func test_le_fond_des_niveaux_sans_couloir_2_est_meuble() -> void:
	for path: String in Game.LEVELS:
		var level: Node = add_child_autofree(load(path).instantiate())
		var partition: Corridor2Visual = level.get_node_or_null("CloisonDuFond")
		var decor: BackOfficeDecor = level.get_node_or_null("DecorDuFond")
		if not _in_group(level, Corridor2.GROUP).is_empty():
			assert_null(partition, "Le couloir 2 a sa cloison : %s" % path)
			assert_null(decor, "Le couloir 2 a ses armoires : %s" % path)
			continue
		assert_not_null(partition, "Une cloison basse : %s" % path)
		assert_not_null(decor, "Du mobilier au fond : %s" % path)
		if partition == null or decor == null:
			continue
		var building := _building(level)
		assert_eq(partition.part, Corridor2Visual.Part.PARTITION)
		assert_eq(partition.position.x, building.x, "Depuis le mur de gauche : %s" % path)
		assert_eq(partition.position.x + partition.length, building.y, "Jusqu'au mur de droite : %s" % path)
		assert_true(partition.passages.is_empty(), "Sans ouverture : %s" % path)
		assert_gt(decor.items.size(), 3, "Le fond est meuble : %s" % path)
		for boss: Node2D in _watching_managers(level):
			var under := decor.items.filter(func(item: Dictionary) -> bool:
				return item["kind"] == DepthRules.BACK_CABINET and is_equal_approx(item["x"], boss.global_position.x))
			assert_eq(under.size(), 1, "Le Boss %s depasse d'une armoire : %s" % [boss.name, path])
		assert_true(decor in level._depth_nodes, "Le mobilier suit la parallaxe : %s" % path)


# La zone du Boss (cone jusqu'au sol du couloir 1, z -1) passe devant la cloison basse (z -1) :
# chaque cloison est dessinee avant les Boss
func test_la_zone_du_boss_passe_devant_la_cloison() -> void:
	for path: String in Game.LEVELS:
		var level: Node = add_child_autofree(load(path).instantiate())
		var partitions: Array = _in_group(level, Corridor2.GROUP)
		if level.has_node("CloisonDuFond"):
			partitions.append(level.get_node("CloisonDuFond"))
		for boss: Node2D in _watching_managers(level):
			for partition: Node in partitions:
				assert_lt(partition.get_index(), boss.get_index(), "%s dessinee avant le cone de %s : %s" % [partition.name, boss.name, path])
