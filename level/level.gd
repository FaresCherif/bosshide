extends Node2D

# Script commun a tous les niveaux. Bureaux, managers et couloirs 2 sont trouves par groupe ;
# cle/porte, post-it/digicode, collegue et trousseau/placard de menage sont optionnels (0 ou 1 par niveau).

# Reussite par le placard de menage (sortie secrete) : emis juste avant succeeded
signal closet_found
signal succeeded(score: int)
signal restart_requested
signal next_requested
signal menu_requested
signal pause_requested
# La roue des recompenses de l'ecran de reussite : le jeu ouvre la roue du menu
signal wheel_requested

const STAMP_ANGLE := -0.14
const SURVEILLANCE_CROP := Vector2i(480, 300)
const BACKDROP_SCENE := preload("res://level/office_backdrop.tscn")
const HOME_DESK_SCENE := preload("res://level/home_desk.tscn")
const QUIZ_CHOICES := 3
# Marge autour d'une reponse dans son nuage
const THOUGHT_PADDING := Vector2(72, 52)
# Lignes du nuage : touche de clavier, espace avant la reponse, espace entre deux lignes
const KEY_WIDTH := 28.0
const KEY_GAP := 10.0
const ROW_GAP := 14.0
# Hauteur du nuage au-dessus de la tete, et point d'arrivee de la trainee sous le nuage (part de sa largeur)
const CLOUD_LIFT := 60.0
const TRAIL_ARRIVAL := 0.7
const CHRONO_ALERT_COLOR := Color(1, 0.25, 0.2, 1)
# Prise de la cle : vol jusqu'a l'indicateur, texte qui monte au-dessus du joueur
const KEY_FLIGHT_DURATION := 0.5
const KEY_TEXT_DURATION := 1.2
const KEY_TEXT_RISE := 30.0
const KEY_TEXT_SIZE := 16
const HR_GROUP := "hr_managers"
# Titre de la roue des recompenses de l'ecran de reussite, comme celle du mur du menu
const WHEEL_OFFER_TITLE := "Rewards"
# Sol du fond des niveaux sans couloir 2 : au z de la moquette du couloir 2
const BACK_FLOOR_Z := -3
# Sa cloison basse : au z de celle des couloirs 2, devant le mobilier du fond
const BACK_PARTITION_Z := -1
# Haut du post-it colle sur la cloison basse (sous son liseré)
const POST_IT_ON_PARTITION_TOP := Corridor2Visual.PARTITION_TOP + 10.0
# Notes du sifflement, au-dessus de la tete du joueur
const WHISTLE_NOTES_LIFT := 14.0

# Limite de temps en secondes (0 = aucune) : le chrono compte a rebours et le depassement est un game over
@export var time_limit := 0.0
# Temps de reference du score en secondes (DifficultyEstimate.par_time) : le score ne baisse qu'au-dela
@export var par_time := 0.0

var _progress := LevelProgress.new()
var _door_key := DoorKey.new()
# Trousseau du concierge (la "cle") et placard de menage (la "porte") : entrer finit le niveau
var _closet_key := DoorKey.new()
var _score := LevelScore.new()
var _door_code := DoorCode.new(DoorCode.random_code(RandomNumberGenerator.new()))
var _reaction := QuizReaction.new()
var _quiz := ColleagueQuiz.new(ColleagueQuiz.pick_question(QuizQuestions.QUESTIONS, RandomNumberGenerator.new()))
var _managers: Array[Node] = []
var _doors: Array = []
var _patrolling_managers: Array[Node] = []
# RH postees : le sifflement du joueur (Whistle) les attire
var _hr_managers: Array[Node] = []
var _whistle := Whistle.new()
var _whistle_notes: WhistleNotes
var _whistle_wave: WhistleWave
var _desks: Array[Node] = []
var _corridors: Array[Node] = []
var _back_floor: Corridor2Visual
var _back_partition: Corridor2Visual
# Profondeur : vue floue (couloir 1 vu du fond, premier plan), sol en perspective, premier plan,
# objets qui defilent selon leur plan (set_view_x), dessins du couloir 2 (trousseau, placard), murs
# en profondeur
var _depth_of_field: DepthOfField
var _depth_walls: Array[DepthWalls] = []
var _foreground_blur: DepthOfField
var _floor_perspective: FloorPerspective
var _foreground: ForegroundProps
var _depth_nodes: Array[Node] = []
var _lane_2_visuals: Array[Dictionary] = []
var _blur_tween: Tween
var _level_number := 0
# Textes du ticket de reussite, tires une fois par niveau
var _suspicion := LevelResult.pick(LevelResult.SUSPICIONS, RandomNumberGenerator.new())
var _closet_line := LevelResult.pick(LevelResult.CLOSET_LINES, RandomNumberGenerator.new())
var _closet_note := LevelResult.pick(LevelResult.CLOSET_NOTES, RandomNumberGenerator.new())
var _spotter := HrWarning.Spotter.WATCHING

@onready var _player: CharacterBody2D = $Player
@onready var _goal: Area2D = $Arrivee
@onready var _key: Area2D = get_node_or_null("Cle")
@onready var _door: StaticBody2D = get_node_or_null("Porte")
@onready var _post_it: Area2D = get_node_or_null("PostIt")
@onready var _code_door: StaticBody2D = get_node_or_null("PorteDigicode")
@onready var _colleague: Area2D = get_node_or_null("Collegue")
@onready var _closet: Area2D = get_node_or_null("Placard")
@onready var _janitor_keys: Area2D = get_node_or_null("CleConcierge")
@onready var _key_indicator: Label = $Interface/IndicateurCle
@onready var _janitor_indicator: Label = $Interface/IndicateurConcierge
@onready var _whistle_indicator: Label = $Interface/IndicateurSifflet
@onready var _success_message: Control = $Interface/MessageSucces
@onready var _success_title: Label = $Interface/MessageSucces/Titre
@onready var _success_details: Label = $Interface/MessageSucces/Details
@onready var _success_record: Label = $Interface/MessageSucces/Record
@onready var _success_coins: Label = $Interface/MessageSucces/Pieces
@onready var _wheel_offer: Button = $Interface/MessageSucces/Roue
@onready var _success_sign: Label = $Interface/MessageSucces/Plaque
@onready var _success_rank: Label = $Interface/MessageSucces/Rang
@onready var _success_paper: ToiletPaper = $Interface/MessageSucces/Papier
@onready var _success_stamp: Label = $Interface/MessageSucces/Tampon
@onready var _next_button: Button = $Interface/MessageSucces/Boutons/Suivant
@onready var _game_over_message: Control = $Interface/MessageGameOver
@onready var _game_over_details: Label = $Interface/MessageGameOver/Details
@onready var _game_over_stamp: Label = $Interface/MessageGameOver/Titre
@onready var _game_over_sheet: Panel = $Interface/MessageGameOver/Fiche
@onready var _game_over_replay_button: Button = $Interface/MessageGameOver/Boutons/Rejouer
@onready var _game_over_form: Label = $Interface/MessageGameOver/Formulaire
@onready var _photo: TextureRect = $Interface/MessageGameOver/Photo
@onready var _photo_frame: ReferenceRect = $Interface/MessageGameOver/Photo/Cadre
@onready var _photo_caption: Label = $Interface/MessageGameOver/Photo/Legende
@onready var _photo_no_signal: Label = $Interface/MessageGameOver/Photo/PasDeSignal
@onready var _chrono: Label = $Interface/Chrono
@onready var _keypad: Panel = $Interface/Digicode
@onready var _keypad_entry: Label = $Interface/Digicode/Saisie
@onready var _keypad_error: Label = $Interface/Digicode/Erreur
@onready var _keypad_keys: KeypadKeys = $Interface/Digicode/Touches
@onready var _quiz_panel: Control = $Interface/Collegue
@onready var _quiz_speech: SpeechBubble = $Interface/Collegue/Dialogue
@onready var _quiz_cloud: SpeechBubble = $Interface/Collegue/Reflexion
@onready var _quiz_title: Label = $Interface/Collegue/Titre
@onready var _quiz_help: Label = $Interface/Collegue/Aide
@onready var _quiz_question: Label = $Interface/Collegue/Question


func _ready() -> void:
	# Lance seul (F6, scenes de test), le niveau joue sa musique ; dans le jeu, Game l'a deja lancee
	if Music.current == MusicRules.NONE:
		Music.start_level()
	# Decor d'open space en parallaxe, ajoute a tous les niveaux
	if not has_node("Decor"):
		add_child(BACKDROP_SCENE.instantiate())
	_limit_camera_to_walls()
	_managers = _find_in_group("managers")
	_patrolling_managers = _find_in_group("patrolling_managers")
	_hr_managers = _find_in_group(HR_GROUP)
	_add_whistle_visuals()
	_add_home_desk()
	_desks = _find_in_group("desks")
	_corridors = _find_in_group(Corridor2.GROUP)
	for corridor in _corridors:
		# Dessines en premier : le placard et le trousseau (meme z) passent devant le fond du couloir
		move_child(corridor, 0)
	_add_depth()
	_goal.body_entered.connect(_on_arrivee_body_entered)
	_hide_rooms_behind_doors()
	for manager in _managers:
		# Connecte avant le game over pour savoir quel manager a repere le joueur
		manager.body_spotted.connect(_remember_spotter.bind(manager))
		manager.body_spotted.connect(_on_manager_body_spotted)
	if _has_code():
		_post_it.body_exited.connect(_on_post_it_body_exited)
		_post_it.get_node("Code").text = _door_code.code()
	if _colleague:
		_colleague.body_entered.connect(_on_collegue_body_entered)
	_next_button.pressed.connect(next_requested.emit)
	_wheel_offer.pressed.connect(wheel_requested.emit)
	for screen in [_success_message, _game_over_message]:
		screen.get_node("Boutons/Rejouer").pressed.connect(restart_requested.emit)
		screen.get_node("Boutons/Selection").pressed.connect(menu_requested.emit)
	$Interface/MessageSucces/Pied.text = LevelResult.pick(LevelResult.BOSS_NOTES, RandomNumberGenerator.new())
	configure(0, false)
	_refresh_chrono()


# Chaque porte fermee cache la piece derriere elle jusqu'au mur droit, et les managers
# ne voient pas a travers
func _hide_rooms_behind_doors() -> void:
	_doors = [_door, _code_door].filter(func(door: Node) -> bool: return door != null)
	for door in _doors:
		door.cover_until(_wall_rect($MurDroit).position.x)
	for manager in _managers:
		manager.doors = _doors
		# Le Boss marque aussi le sol du couloir 2 quand le niveau en a un
		if manager.has_method("show_lane_2_line"):
			manager.show_lane_2_line(not _corridors.is_empty())


# Profondeur du decor : sol en perspective sur le Sol, premier plan flou, vue floue, et la liste de
# ce qui defile selon son plan
func _add_depth() -> void:
	var floor_node := $Sol as Control
	_floor_perspective = FloorPerspective.new()
	_floor_perspective.name = "SolPerspective"
	_floor_perspective.floor_rect = floor_node.get_rect()
	add_child(_floor_perspective)
	move_child(_floor_perspective, floor_node.get_index() + 1)
	var doors := [_door, _code_door].filter(func(door: Node) -> bool: return door != null)
	var door_walls := doors.map(func(door: Node2D) -> Vector2:
		return Vector2(door.position.x - DepthWalls.DOOR_HALF_WIDTH, door.position.x + DepthWalls.DOOR_HALF_WIDTH))
	var lane_2_walls := []
	var solid_spans: Array[Vector2] = []
	var building := Vector2(_wall_rect($MurGauche).end.x, _wall_rect($MurDroit).position.x)
	# La porte des toilettes est prise dans un mur qui traverse toute la profondeur jusqu'au mur de droite
	var toilet_wall := Vector2($Arrivee.position.x + ($Arrivee/Visuel as Control).offset_left, building.y)
	for corridor: Corridor2 in _corridors:
		corridor.set_door_walls(door_walls + [toilet_wall])
		# Les portions sans ouverture deviennent un mur plein : plus de cloison basse devant
		var closed := LaneRules.closed_portions(corridor.span(), corridor.blocks(), corridor.passages_x())
		corridor.set_cuts(door_walls + closed + [toilet_wall])
		solid_spans.append_array(closed)
		lane_2_walls.append_array(corridor.walls_x())
	# Les managers du couloir 2 ne voient pas au-dela des murs de leur couloir
	for manager: Node in _patrolling_managers + _hr_managers:
		var corridor := _corridor_at(manager.global_position.x) if manager.lane == LaneRules.Lane.LANE_2 else null
		if corridor != null:
			manager.walls = corridor.blocks()
	_depth_walls.clear()
	for part: DepthWalls.Part in [DepthWalls.Part.FRONT, DepthWalls.Part.BACK]:
		var walls := DepthWalls.new()
		walls.name = "MursProfondeur" if part == DepthWalls.Part.FRONT else "MursProfondeurFond"
		walls.part = part
		walls.building = building
		walls.doors = doors
		walls.lane_2_walls = lane_2_walls
		walls.solid_spans = solid_spans
		walls.toilet_wall = toilet_wall
		add_child(walls)
		_depth_walls.append(walls)
	# Partie avant dessinee avant les cloisons des couloirs (meme z) ; celle du fond apres leur
	# moquette (meme z), avant le placard et le trousseau
	move_child(_depth_walls[0], 0)
	move_child(_depth_walls[1], _corridors.size() + 1)
	if _corridors.is_empty():
		_add_back_floor(building, door_walls + [toilet_wall])
	_stick_post_it(solid_spans)
	_depth_of_field = DepthOfField.new()
	_depth_of_field.name = "Profondeur"
	add_child(_depth_of_field)
	_foreground = get_node_or_null("PremierPlan")
	if _foreground == null:
		_foreground = ForegroundProps.new()
		_foreground.name = "PremierPlan"
		var walls := LevelBounds.camera_limits(_wall_rect($MurGauche), _wall_rect($MurDroit))
		_foreground.props = DepthRules.foreground_props(walls.x, walls.y, hash(scene_file_path + name))
		add_child(_foreground)
	_foreground_blur = DepthOfField.new()
	_foreground_blur.name = "ProfondeurPremierPlan"
	_foreground_blur.blur_layer = DepthRules.FOREGROUND_LAYER
	_foreground_blur.radius = DepthRules.FOREGROUND_BLUR_RADIUS
	add_child(_foreground_blur)
	_foreground_blur.set_blurred(_foreground, true)
	for node in [_player] + _desks + _managers + _corridors:
		if node.has_method("set_view_x") and not node in _depth_nodes:
			_depth_nodes.append(node)
	for node in [_janitor_keys, _closet]:
		if node != null:
			var visual: Control = node.get_node("Visuel")
			_lane_2_visuals.append({"visual": visual, "base_x": visual.position.x, "anchor": node})
	_apply_depth()


# Chaque image : tout defile selon son plan autour du centre de l'ecran (DepthRules) ; contre un mur
# la camera s'arrete et plus rien ne glisse. Le premier plan suit le bas visible de l'ecran.
func _process(_delta: float) -> void:
	_apply_depth()


func _view_x() -> float:
	var camera: Camera2D = _player.get_node("Camera2D")
	return camera.get_screen_center_position().x


func _apply_depth() -> void:
	var ref_x := _view_x()
	for node in _depth_nodes:
		node.set_view_x(ref_x)
	# Trousseau et placard : au plan du couloir 2, ou le joueur les prend (la touche suit le trousseau)
	for entry in _lane_2_visuals:
		var anchor: Node2D = entry.anchor
		entry.visual.position.x = entry.base_x + DepthRules.offset(anchor.global_position.x, ref_x, DepthRules.LANE_2_PARALLAX)
	if _janitor_keys != null:
		var prompt: Label = _janitor_keys.get_node("Touche")
		prompt.position.x = -prompt.size.x / 2.0 + DepthRules.offset(_janitor_keys.global_position.x, ref_x, DepthRules.LANE_2_PARALLAX)
	for walls in _depth_walls:
		walls.view_x = ref_x
	_floor_perspective.view_x = ref_x
	if _back_floor != null:
		_back_floor.view_x = ref_x - _back_floor.position.x
		_back_partition.view_x = ref_x - _back_floor.position.x
	_foreground.view_x = ref_x
	var screen_bottom := get_viewport().canvas_transform.affine_inverse() * Vector2(0, get_viewport().get_visible_rect().size.y)
	_foreground.bottom_y = screen_bottom.y


# Sans couloir 2, le Boss et les murs de fin reposent quand meme sur un sol : la moquette du fond,
# d'un mur a l'autre (dessinee avant les murs du fond, au meme z), derriere la meme cloison basse que
# les autres niveaux, sans ouverture et coupee aux murs, avec du mobilier decoratif entre les deux
func _add_back_floor(building: Vector2, walls: Array) -> void:
	_back_floor = Corridor2Visual.new()
	_back_floor.name = "SolDuFond"
	_back_floor.part = Corridor2Visual.Part.FLOOR
	_back_floor.z_index = BACK_FLOOR_Z
	_back_floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back_floor.position = Vector2(building.x, 0)
	_back_floor.length = building.y - building.x
	_back_floor.size = Vector2(_back_floor.length, 120)
	add_child(_back_floor)
	move_child(_back_floor, 0)
	var cuts: Array[Vector2] = []
	var wall_spans: Array[Vector2] = []
	for wall: Vector2 in walls:
		cuts.append(wall - Vector2.ONE * building.x)
		wall_spans.append(wall)
	_back_partition = Corridor2Visual.new()
	_back_partition.name = "CloisonDuFond"
	_back_partition.part = Corridor2Visual.Part.PARTITION
	_back_partition.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back_partition.position = _back_floor.position
	_back_partition.length = _back_floor.length
	_back_partition.cuts = cuts
	_back_partition.size = _back_floor.size
	_back_partition.z_index = BACK_PARTITION_Z
	add_child(_back_partition)
	# Dessinee avant les Boss : leur cone jusqu'au sol du couloir 1 (meme z) passe devant elle
	move_child(_back_partition, 1)
	var bosses_x := _managers.filter(func(manager: Node) -> bool:
		return not manager.is_in_group("patrolling_managers") and not manager.is_in_group(HR_GROUP)).map(
		func(manager: Node2D) -> float: return manager.global_position.x)
	var decor := BackOfficeDecor.new()
	decor.name = "DecorDuFond"
	decor.items = DepthRules.back_decor(building, bosses_x, wall_spans, hash(scene_file_path))
	add_child(decor)
	_depth_nodes.append(decor)


# Devant le couloir 2, hors d'un mur plein, le post-it est colle sur la cloison basse (sinon il flotte
# au-dessus de la moquette du fond)
func _stick_post_it(solid_spans: Array[Vector2]) -> void:
	if _post_it == null or _corridors.is_empty():
		return
	var x := _post_it.position.x
	if solid_spans.any(func(span: Vector2) -> bool: return x > span.x and x < span.y):
		return
	var visual: Control = _post_it.get_node("Visuel")
	var height := visual.size.y
	visual.position.y = POST_IT_ON_PARTITION_TOP
	visual.size.y = height


# Le joueur demarre a son bureau : un vrai bureau de travail, dessine derriere lui
func _add_home_desk() -> void:
	if has_node("BureauPerso"):
		return
	var desk: Node2D = HOME_DESK_SCENE.instantiate()
	desk.position = Vector2(_player.position.x, 0)
	add_child(desk)
	move_child(desk, _player.get_index())


# Les murs sont les bords du batiment : au depart le joueur est a gauche de l'ecran
func _limit_camera_to_walls() -> void:
	var camera: Camera2D = _player.get_node("Camera2D")
	camera.zoom = Vector2.ONE * LevelBounds.CAMERA_ZOOM
	var limits := LevelBounds.camera_limits(_wall_rect($MurGauche), _wall_rect($MurDroit))
	camera.limit_left = limits.x
	camera.limit_right = limits.y
	camera.limit_bottom = LevelBounds.camera_bottom(($Sol as Control).get_rect())


func _wall_rect(wall: Node2D) -> Rect2:
	var shape: RectangleShape2D = wall.get_node("CollisionShape2D").shape
	return LevelBounds.wall_rect(wall.position, shape.size)


# Appele par le jeu au chargement : numero du niveau et bouton Next ou Finish
func configure(number: int, is_last: bool) -> void:
	_level_number = number
	_success_title.text = LevelResult.success_title(number) + "\n" + _suspicion
	_next_button.text = LevelResult.next_label(is_last)


# Appele par le jeu au chargement : la photo choisie pour le badge, agrafee a l'avertissement RH
func set_employee_icon(id: String) -> void:
	$Interface/MessageGameOver/PhotoIdentite.icon_id = id
	$BureauPerso/Visuel/Photo.icon_id = id
	_player.set_look(id)


# Appele par le jeu une fois le score enregistre
func show_best(best: int, is_new: bool) -> void:
	_success_record.text = LevelResult.best_line(best, is_new)
	_success_record.visible = true


# Pieces gagnees pour la roue des recompenses, imprimees sous le meilleur score
func show_coins(amount: int, replay: bool) -> void:
	_success_coins.text = RewardWheel.coins_line(amount, replay)
	_success_coins.visible = true


# La roue des recompenses a droite des boutons, avec le solde (donne par le jeu) ; quand un tour est
# payable, une pastille et un post-it le disent
func show_wheel_offer(balance: int, ready: bool) -> void:
	_wheel_offer.text = "%s\n%s" % [WHEEL_OFFER_TITLE, RewardWheel.balance_line(balance)]
	var badge: Control = _wheel_offer.get_node("Notification")
	var note: Label = _wheel_offer.get_node("PostIt")
	note.text = LevelResult.SPIN_AVAILABLE
	if ready and not badge.visible:
		UiFx.pop_in(badge)
		UiFx.pop_in(note)
	badge.visible = ready
	note.visible = ready


# Cherche dans le niveau seulement, pas dans tout l'arbre
func _find_in_group(group: String) -> Array[Node]:
	var found: Array[Node] = []
	for node in find_children("*", "", true, false):
		if node.is_in_group(group):
			found.append(node)
	return found


func _has_key_door() -> bool:
	return _key != null and _door != null


func _has_code() -> bool:
	return _post_it != null and _code_door != null


func _has_closet() -> bool:
	return _closet != null and _janitor_keys != null


func _physics_process(delta: float) -> void:
	var time_left_before := _score.time_left(time_limit)
	_score.update(delta)
	_refresh_chrono()
	if _progress.can_move() and time_limit > 0.0 and LevelScore.warning_tick(time_left_before, _score.time_left(time_limit)):
		Sfx.play(SoundBank.HEARTBEAT)
	if _progress.can_move() and _score.is_time_up(time_limit):
		_fail(HrWarning.Spotter.TIME_UP)
	_update_music_tension()
	_update_whistle(delta)
	_update_quiz_reaction(delta)
	_refresh_desks()
	if _has_key_door():
		_refresh_key_prompt()
	if _has_closet():
		_refresh_janitor_keys_prompt()
	_refresh_door_prompts()
	_refresh_passage_prompts()
	if _colleague:
		_colleague.set_asking(_quiz.is_talking())


# Couche tension de la musique : le joueur dans la zone d'un Boss, une patrouille ou une RH proche
# (meme couloir, pas derriere une porte fermee) ou attiree, ou les dernieres secondes du chrono
func _update_music_tension() -> void:
	if not _progress.can_move():
		return
	var time_warning := time_limit > 0.0 and _score.time_left(time_limit) <= LevelScore.TIME_WARNING
	Music.set_tension(MusicRules.tension_wanted(_in_boss_zone(), _manager_near(), _manager_attracted(), time_warning))


func _in_boss_zone() -> bool:
	for manager in _managers:
		if not manager.has_method("zone_width"):
			continue
		var dx: float = _player.global_position.x - manager.global_position.x
		if MusicRules.in_zone(dx, manager.zone_width()) and LineOfSight.can_see(manager, _player, _doors):
			return true
	return false


func _manager_near() -> bool:
	for manager: Node2D in _patrolling_managers + _hr_managers:
		var dx: float = _player.global_position.x - manager.global_position.x
		if MusicRules.manager_near(dx, manager.lane == _player.lane()) and LineOfSight.can_see(manager, _player, _doors):
			return true
	return false


func _manager_attracted() -> bool:
	for patrol in _patrolling_managers:
		if patrol.is_attracted():
			return true
	for hr in _hr_managers:
		if hr.is_alerted():
			return true
	return false


# Pendant la question, le joueur est bloque et protege ; la reaction qui suit n'est qu'affichee
func _in_conversation() -> bool:
	return _quiz.is_talking()



func _refresh_chrono() -> void:
	_chrono.text = LevelScore.format_time(_score.chrono_seconds(time_limit))
	if _score.is_running_out(time_limit):
		_chrono.add_theme_color_override("font_color", CHRONO_ALERT_COLOR)


func _unhandled_input(event: InputEvent) -> void:
	if _in_conversation():
		_quiz_input(event)
	elif _door_code.is_keypad_open():
		_keypad_input(event)
	elif event.is_action_pressed("ui_cancel"):
		# Le meme appui ne doit pas etre retraite par le jeu (sinon la pause se refermerait aussitot)
		get_viewport().set_input_as_handled()
		if _progress.can_move():
			pause_requested.emit()
		else:
			menu_requested.emit()
	elif event.is_action_pressed("restart") and _progress.can_restart():
		restart_requested.emit()
	elif event.is_action_pressed("next_level") and _progress.can_continue():
		# Entree sur un bouton selectionne (la roue, Redo it...) est pour ce bouton
		if not _focused_button_takes(event):
			next_requested.emit()
	elif _whistle.is_frozen():
		# Il siffle : rien d'autre pendant ce temps
		pass
	elif event.is_action_pressed("whistle") and _progress.can_move():
		_try_whistle()
	elif event.is_action_pressed("work") and _progress.can_move():
		_press_work()
	elif event.is_action_pressed("grab_key") and _progress.can_move():
		_grab_key()
	elif event.is_action_pressed("move_up") and _progress.can_move():
		_switch_lane(LaneRules.Lane.LANE_2)
	elif event.is_action_pressed("move_down") and _progress.can_move():
		_switch_lane(LaneRules.Lane.LANE_1)


func _focused_button_takes(event: InputEvent) -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return focused is BaseButton and focused.is_visible_in_tree() and event.is_action("ui_accept")


# Haut passe au couloir 2, Bas revient au couloir 1, seulement devant une ouverture de la cloison
func _switch_lane(wanted: LaneRules.Lane) -> void:
	var busy: bool = _player.is_busy() or _player.is_switching() or _in_conversation()
	if LaneRules.can_switch(_player.lane(), wanted, _passage_in_reach(), _player.is_working(), busy):
		# Les pas viennent de la marche de dos ou de face du joueur
		_player.set_lane(wanted)
		_fade_lane_1(wanted)
		_follow_lane_with_camera(wanted)


# La camera monte avec le joueur dans le couloir 2 (et redescend avec lui) : on voit le sol du
# couloir ou il marche
func _follow_lane_with_camera(lane: LaneRules.Lane) -> void:
	var camera: Camera2D = _player.get_node("Camera2D")
	var bottom := LevelBounds.camera_bottom(($Sol as Control).get_rect(), lane)
	create_tween().tween_property(camera, "limit_bottom", bottom, LaneRules.SWITCH_DURATION).set_trans(Tween.TRANS_SINE)


# Dans le couloir 2, on voit tout le couloir 1 en transparence et flou : cloison, armoires, bureau
# du joueur, cle, post-it, collegue et patrouille. Portes, murs et affiches restent nets et opaques
# (les caches des portes passent aussi dans la vue floue, pour garder les pieces sombres cachees).
func _fade_lane_1(player_lane: LaneRules.Lane) -> void:
	var tween := create_tween().set_parallel()
	for item in _lane_1_items():
		tween.tween_property(item, "modulate:a", LaneRules.lane_1_alpha(player_lane), LaneRules.SWITCH_DURATION)
	if _blur_tween:
		_blur_tween.kill()
	var blurred := player_lane == LaneRules.Lane.LANE_2
	if blurred:
		_blur_lane_1(true)
	_blur_tween = create_tween()
	_blur_tween.tween_property(_depth_of_field, "radius", DepthRules.blur_radius(player_lane), LaneRules.SWITCH_DURATION)
	if not blurred:
		_blur_tween.tween_callback(_blur_lane_1.bind(false))


func _blur_lane_1(blurred: bool) -> void:
	for item in _lane_1_items():
		_depth_of_field.set_blurred(item, blurred)
	for door in _doors:
		_depth_of_field.set_blurred(door.get_node("Cache"), blurred, true)


func _lane_1_items() -> Array[CanvasItem]:
	var items: Array[CanvasItem] = []
	for corridor in _corridors:
		items.append(corridor.get_node("Cloison"))
	for node in _desks + _patrolling_managers + _hr_managers:
		if node.lane == LaneRules.Lane.LANE_1:
			items.append(node)
	for node in [_key, _post_it, _colleague]:
		if node != null:
			items.append(node)
	# Le regard du Boss sur le couloir 1 (devant la cloison basse)
	for manager in _managers:
		var cone: CanvasItem = manager.get_node_or_null("SecteurVisuelCouloir1")
		if cone != null:
			items.append(cone)
	return items


func _passages_x() -> Array:
	var passages := []
	for corridor in _corridors:
		passages.append_array(corridor.passages_x())
	return passages


func _passage_in_reach() -> bool:
	return LaneRules.passage_in_reach(_player.position.x, _passages_x())


# La touche du couloir (Haut pour aller au couloir 2, Bas pour revenir) au-dessus de l'ouverture a portee
func _refresh_passage_prompts() -> void:
	var can_switch: bool = _progress.can_move() and not _player.is_working() and not _player.is_busy() and not _player.is_switching()
	var action := "move_up" if _player.lane() == LaneRules.Lane.LANE_1 else "move_down"
	for corridor in _corridors:
		if can_switch and LaneRules.passage_in_reach(_player.position.x, corridor.passages_x()):
			corridor.show_prompt(_player.position.x, KeyBindings.label(action), LaneRules.prompt_y(_player.lane()))
		else:
			corridor.hide_prompt()


# Le digicode, le post-it et la porte passent avant le travail (voir InteractionHint)
func _press_work() -> void:
	var state := _interaction_state()
	match InteractionHint.resolve(state):
		InteractionHint.Action.TYPE_CODE:
			_set_keypad_open(true)
		InteractionHint.Action.READ_CODE:
			if not _door_code.is_code_shown():
				Sfx.play(SoundBank.POSTIT_PEEL)
			_door_code.read()
			_refresh_post_it()
		InteractionHint.Action.OPEN_DOOR:
			Sfx.play(SoundBank.DOOR_UNLOCK)
			_door_key.open_door()
			_refresh_door_key()
		InteractionHint.Action.ENTER_CLOSET:
			_enter_closet()
		InteractionHint.Action.LOCKED_CLOSET:
			Sfx.play(SoundBank.CODE_WRONG)
			_rise_text(LevelResult.CLOSET_LOCKED, "TexteFerme")
		_:
			var desk := _desk_under_player()
			var was_working: bool = _player.is_working()
			_player.press_work(desk != null, desk != null and desk.searching)
			if _player.is_working() and not was_working:
				Sfx.play(SoundBank.work_sound(desk.searching))
			_refresh_desks()


# F : prend la cle a portee, sans changer ce que fait le joueur
func _grab_key() -> void:
	var state := _interaction_state()
	if not InteractionHint.can_grab_key(state):
		return
	Sfx.play(SoundBank.KEY_GRAB)
	if state["on_janitor_keys"]:
		_closet_key.take_key()
		var flying := JanitorKeysVisual.new()
		flying.hook = false
		_announce_pickup(_janitor_keys.get_node("Visuel"), _janitor_indicator.get_node("Icone"), flying, LevelResult.JANITOR_KEYS_TAKEN)
		_refresh_closet()
		_refresh_janitor_keys_prompt()
		return
	_door_key.take_key()
	var key := KeyVisual.new()
	key.glint = false
	_announce_pickup(_key.get_node("Visuel"), _key_indicator.get_node("Icone"), key, LevelResult.KEY_TAKEN)
	_refresh_door_key()
	_refresh_key_prompt()


# La touche de prise (F par defaut) au-dessus du trousseau, seulement quand le joueur peut le prendre
func _refresh_janitor_keys_prompt() -> void:
	var prompt: Label = _janitor_keys.get_node("Touche")
	var state := _interaction_state()
	var show: bool = state["on_janitor_keys"] and InteractionHint.can_grab_key(state)
	if show and not prompt.visible:
		_label_key_prompt(prompt)
		UiFx.pop_in(prompt)
	prompt.visible = show


func _refresh_closet() -> void:
	_janitor_keys.visible = _closet_key.is_key_on_desk()
	_janitor_indicator.visible = _closet_key.has_key()


# La touche de la cle (F par defaut) dessinee au-dessus d'elle, seulement quand elle peut servir
func _refresh_key_prompt() -> void:
	var prompt: Label = _key.get_node("Touche")
	var state := _interaction_state()
	var show: bool = state["on_key"] and InteractionHint.can_grab_key(state)
	if show and not prompt.visible:
		_label_key_prompt(prompt)
		UiFx.pop_in(prompt)
	prompt.visible = show


# La touche E (action work) au-dessus d'une porte, seulement quand E agit sur elle
func _refresh_door_prompts() -> void:
	var action := InteractionHint.door_prompt(_interaction_state())
	if _has_key_door():
		_show_door_prompt(_door.get_node("Touche"), action == InteractionHint.Action.OPEN_DOOR)
	if _has_code():
		_show_door_prompt(_code_door.get_node("Touche"), action == InteractionHint.Action.TYPE_CODE)


func _show_door_prompt(prompt: Label, show: bool) -> void:
	if show and not prompt.visible:
		_label_key_prompt(prompt, KeyBindings.label("work"))
		UiFx.pop_in(prompt)
	prompt.visible = show


# Le nom de la touche choisie, la touche dessinee s'elargissant autour et restant centree sur l'objet
func _label_key_prompt(prompt: Label, text := "") -> void:
	prompt.text = text if text != "" else InteractionHint.grab_key_label()
	prompt.size = Vector2(maxf(prompt.custom_minimum_size.x, prompt.get_minimum_size().x), prompt.size.y)
	prompt.position.x = -prompt.size.x / 2.0
	prompt.pivot_offset = prompt.size / 2.0


# Ce qui est a portee du joueur, pour InteractionHint
func _interaction_state() -> Dictionary:
	return {
		"can_act": _progress.can_move() and not _door_code.is_keypad_open() and not _in_conversation(),
		"at_keypad": _has_code() and not _door_code.is_door_open() and _code_door.is_body_near(_player),
		"on_post_it": _has_code() and _post_it.overlaps_body(_player),
		"at_door": _has_key_door() and _door.is_body_near(_player),
		"door_open": _has_key_door() and _door_key.is_door_open(),
		"has_key": _has_key_door() and _door_key.has_key(),
		"on_key": _has_key_door() and _door_key.is_key_on_desk() and _key.overlaps_body(_player),
		"working": _player.is_working(),
		"on_desk": _desk_under_player() != null,
		"at_closet": _has_closet() and _closet.overlaps_body(_player),
		"has_janitor_keys": _has_closet() and _closet_key.has_key(),
		"on_janitor_keys": _has_closet() and _closet_key.is_key_on_desk() and _janitor_keys.overlaps_body(_player),
	}




# L'objet s'envole de sa place jusqu'a son indicateur (dont l'icone attend son arrivee),
# et un texte monte au-dessus du joueur. Les tweens sont lies au niveau : la pause les fige.
func _announce_pickup(visual: Control, icon: Control, flying: Control, text: String) -> void:
	icon.modulate.a = 0.0
	var from := visual.get_global_transform_with_canvas()
	flying.name = "CleEnVol"
	flying.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Interface.add_child(flying)
	flying.position = from.origin
	flying.size = visual.size * from.get_scale()
	var flight := create_tween().set_parallel()
	flight.tween_property(flying, "position", icon.get_global_rect().position, KEY_FLIGHT_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	flight.tween_property(flying, "size", icon.size, KEY_FLIGHT_DURATION)
	flight.chain().tween_callback(func() -> void:
		flying.queue_free()
		icon.modulate.a = 1.0
		UiFx.pop_in(icon))
	_rise_text(text, "TexteCle")


# Un court texte monte au-dessus de la tete du joueur et s'efface
func _rise_text(message: String, node_name: String) -> void:
	var text := Label.new()
	text.name = node_name
	text.theme_type_variation = &"HudLabel"
	text.add_theme_font_size_override("font_size", KEY_TEXT_SIZE)
	text.text = message
	add_child(text)
	text.reset_size()
	var head := _player.position + Vector2(0, PlayerLook.FEET_Y - PlayerLook.HEIGHT)
	text.position = head - Vector2(text.size.x / 2.0, text.size.y + 6.0)
	var rise := create_tween().set_parallel()
	rise.tween_property(text, "position:y", text.position.y - KEY_TEXT_RISE, KEY_TEXT_DURATION)
	rise.tween_property(text, "modulate:a", 0.0, KEY_TEXT_DURATION).set_ease(Tween.EASE_IN)
	rise.chain().tween_callback(text.queue_free)


func _refresh_door_key() -> void:
	_key.visible = _door_key.is_key_on_desk()
	_key_indicator.visible = _door_key.has_key()
	if _door_key.is_door_open():
		_door.open()


func _refresh_post_it() -> void:
	_post_it.get_node("Code").visible = _door_code.is_code_shown()


# Pendant la saisie, le panneau prend toutes les touches
func _keypad_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("work"):
		_set_keypad_open(false)
	elif event.is_action_pressed("ui_accept"):
		_keypad_keys.flash("ok")
		_submit_code()
	elif event is InputEventKey and event.pressed and not event.echo:
		var digit := _digit_of(event)
		if digit >= 0:
			_press_keypad_key(str(digit))
			_door_code.type_digit(digit)
			_keypad_error.visible = false
		elif event.keycode == KEY_BACKSPACE:
			_press_keypad_key("back")
			_door_code.erase()
	_refresh_keypad()
	get_viewport().set_input_as_handled()


# La touche dessinee s'enfonce et sonne sa tonalite de telephone
func _press_keypad_key(key: String) -> void:
	_keypad_keys.flash(key)
	Sfx.play(SoundBank.keypad_sound(key))


# Chiffre d'une touche, ou -1 : rangee du haut (AZERTY compris) ou pave numerique, par position,
# car le keycode du pave change dans un navigateur (7) et sans Verr Num (Debut)
func _digit_of(event: InputEventKey) -> int:
	if event.physical_keycode >= KEY_0 and event.physical_keycode <= KEY_9:
		return event.physical_keycode - KEY_0
	if event.physical_keycode >= KEY_KP_0 and event.physical_keycode <= KEY_KP_9:
		return event.physical_keycode - KEY_KP_0
	return -1


func _submit_code() -> void:
	match _door_code.submit():
		DoorCode.Result.WRONG:
			Sfx.play(SoundBank.CODE_WRONG)
			_score.add_wrong_code()
			_attract_patrols(_code_door.position.x, 1.0)
			_keypad_error.visible = true
		DoorCode.Result.RIGHT:
			Sfx.play(SoundBank.CODE_RIGHT)
			_code_door.open()
			_player.set_busy(false)


# Le sifflement : notes au-dessus du joueur, onde au sol (en dessous des personnages), et le sifflet
# du HUD, seulement dans les niveaux qui ont une RH
func _add_whistle_visuals() -> void:
	_whistle_indicator.visible = not _hr_managers.is_empty()
	_whistle_notes = WhistleNotes.new()
	_whistle_notes.name = "NotesSifflet"
	_whistle_notes.visible = false
	_player.add_child(_whistle_notes)
	_whistle_wave = WhistleWave.new()
	_whistle_wave.name = "OndeSifflet"
	_whistle_wave.visible = false
	_whistle_wave.z_index = -1
	add_child(_whistle_wave)


# Debout et libre seulement : ni travail, ni digicode, ni question, ni changement de couloir
func _can_whistle() -> bool:
	var free: bool = not _hr_managers.is_empty() and not _player.is_working() and not _player.is_busy() \
		and not _player.is_switching() and not _in_conversation() and not _door_code.is_keypad_open()
	return _whistle.can_whistle(free)


func _try_whistle() -> void:
	if not _can_whistle():
		return
	_whistle.start()
	_player.set_busy(true)
	Sfx.play(SoundBank.WHISTLE)
	var feet := Vector2(_player.visual_offset(), PlayerLook.FEET_Y)
	_whistle_notes.position = Vector2(_player.visual_offset(), PlayerLook.FEET_Y - PlayerLook.HEIGHT - WHISTLE_NOTES_LIFT)
	_whistle_notes.play()
	_whistle_wave.position = _player.position + feet
	_whistle_wave.play()
	var closed_doors := LineOfSight.closed_doors_x(_doors)
	for hr in _hr_managers:
		if Whistle.hears(hr.position.x, _player.position.x, closed_doors):
			hr.hear(_hr_target(hr, _player.position.x))
			Sfx.play(SoundBank.HR_HEARS)


# Une RH du couloir 2 va au point de son couloir le plus proche du bruit, sans en sortir
func _hr_target(hr: Node, target_x: float) -> float:
	var corridor := _corridor_at(hr.position.x) if hr.lane == LaneRules.Lane.LANE_2 else null
	if corridor == null:
		return target_x
	return LaneRules.clamp_to_span(target_x, corridor.segment_span(hr.post_x()), Corridor2.END_MARGIN)


# Le joueur est libere a la fin du sifflement ; le sifflet du HUD se remplit pendant le delai
func _update_whistle(delta: float) -> void:
	var was_frozen := _whistle.is_frozen()
	_whistle.update(delta)
	if was_frozen and not _whistle.is_frozen():
		_player.set_busy(false)
	_whistle_indicator.get_node("Icone").progress = _whistle.cooldown_ratio()


# Un manager attire ne traverse pas une porte fermee : il s'arrete dans la piece noire. Une
# patrouille du couloir 2 court au point de son couloir le plus proche du bruit, sans en sortir.
func _attract_patrols(target_x: float, speed_factor: float) -> void:
	var closed_doors := LineOfSight.closed_doors_x(_doors)
	for patrol in _patrolling_managers:
		var target := target_x
		var corridor := _corridor_at(patrol.position.x) if patrol.lane == LaneRules.Lane.LANE_2 else null
		if corridor != null:
			target = LaneRules.clamp_to_span(target_x, corridor.segment_span(patrol.position.x), Corridor2.END_MARGIN)
		var stop := LineOfSight.attraction_stop(patrol.position.x, target, closed_doors, _attraction_margin(patrol))
		patrol.attract(stop, speed_factor)


func _corridor_at(x: float) -> Corridor2:
	for corridor: Corridor2 in _corridors:
		if x >= corridor.span().x and x <= corridor.span().y:
			return corridor
	return null


# Assez loin de la porte pour que le manager et sa bande de vision restent sous le cache noir
func _attraction_margin(patrol: Node) -> float:
	return DoorVisual.DOOR_WIDTH / 2.0 + patrol.VISION_LENGTH


func _set_keypad_open(open: bool) -> void:
	if open:
		_door_code.open_keypad()
	else:
		_door_code.close_keypad()
	_player.set_busy(_door_code.is_keypad_open())
	_keypad_error.visible = false
	_refresh_keypad()


func _refresh_keypad() -> void:
	_keypad.visible = _door_code.is_keypad_open()
	var slots := []
	for i in DoorCode.LENGTH:
		slots.append(_door_code.entry()[i] if i < _door_code.entry().length() else "_")
	_keypad_entry.text = " ".join(slots)


# Le collegue interpelle le joueur au passage : il le bloque jusqu'a sa reponse
func _on_collegue_body_entered(body: Node2D) -> void:
	if body != _player or not _progress.can_move() or not _quiz.start():
		return
	_player.set_busy(true)
	Sfx.play(SoundBank.QUIZ_BUBBLE)
	var question := _quiz.question()
	_quiz_question.text = question["text"]
	for i in QUIZ_CHOICES:
		var label := _quiz_choice_label(i)
		label.text = question["choices"][i]
		label.reset_size()
	_quiz_panel.visible = true
	_place_quiz_bubbles()
	# La camera suit le joueur : on replace les bulles une fois qu'elle s'est posee
	_place_quiz_bubbles.call_deferred()


# Question dans une bulle de dialogue au-dessus du collegue (vers la droite),
# les trois reponses dans un nuage de reflexion au-dessus du joueur
func _place_quiz_bubbles() -> void:
	var screen := get_viewport().get_visible_rect().size
	var colleague_top: Vector2 = _colleague.get_global_transform_with_canvas() * _colleague.get_node("Tete").position
	var player_top := _player.get_global_transform_with_canvas() * Vector2(0, PlayerLook.FEET_Y - PlayerLook.HEIGHT)
	var speech := SpeechBubble.place(colleague_top, _quiz_speech.size, screen, SpeechBubble.Side.RIGHT)
	_quiz_speech.position = speech.position
	_quiz_speech.tail_x = SpeechBubble.tail_offset(colleague_top, speech)
	_quiz_title.position = speech.position + Vector2(16, 10)
	_quiz_question.position = speech.position + Vector2(16, 34)
	_quiz_help.position = speech.position + Vector2(16, speech.size.y - 26)
	# Le nuage prend la taille des trois lignes (touche, reponse) et des separateurs
	var row_height := 0.0
	var text_width := 0.0
	for i in QUIZ_CHOICES:
		var label_size := _quiz_choice_label(i).size
		row_height = maxf(row_height, maxf(label_size.y, _quiz_key(i).size.y))
		text_width = maxf(text_width, label_size.x)
	var content := Vector2(KEY_WIDTH + KEY_GAP + text_width, row_height * QUIZ_CHOICES + ROW_GAP * (QUIZ_CHOICES - 1))
	_quiz_cloud.size = content + THOUGHT_PADDING
	var cloud := SpeechBubble.place(player_top - Vector2(0, CLOUD_LIFT), _quiz_cloud.size, screen, SpeechBubble.Side.LEFT)
	# Joueur et collegue se touchent : le nuage se range a cote du dialogue
	cloud = SpeechBubble.avoid(cloud, speech, screen)
	_quiz_cloud.position = cloud.position
	var origin := cloud.position + THOUGHT_PADDING / 2.0
	for i in QUIZ_CHOICES:
		var top := origin.y + i * (row_height + ROW_GAP)
		var key := _quiz_key(i)
		var label := _quiz_choice_label(i)
		key.position = Vector2(origin.x, top + (row_height - key.size.y) / 2.0)
		label.position = Vector2(origin.x + KEY_WIDTH + KEY_GAP, top + (row_height - label.size.y) / 2.0)
		if i < QUIZ_CHOICES - 1:
			var separator: Control = get_node("Interface/Collegue/Separateur%d" % (i + 1))
			separator.size.x = content.x
			separator.position = Vector2(origin.x, top + row_height + (ROW_GAP - separator.size.y) / 2.0)
	# Une trainee droite de ronds monte de la tete jusque sous le nuage
	var trail: ThoughtTrail = $Interface/Collegue/Pensee
	trail.from = player_top
	var arrival := minf(SpeechBubble.tail_offset(player_top, cloud), cloud.size.x * TRAIL_ARRIVAL)
	trail.to = Vector2(cloud.position.x + arrival, cloud.end.y)


func _quiz_key(index: int) -> Label:
	return get_node("Interface/Collegue/Touche%d" % (index + 1))


func _quiz_choice_label(index: int) -> Label:
	return get_node("Interface/Collegue/Choix%d" % (index + 1))


# Pendant la question, seules les touches 1 a 3 comptent
func _quiz_input(event: InputEvent) -> void:
	if _quiz.is_talking() and event is InputEventKey and event.pressed and not event.echo:
		var choice := _digit_of(event) - 1
		var result := _quiz.answer(choice)
		if result == ColleagueQuiz.Result.WRONG:
			_score.add_wrong_answer()
			_attract_patrols(_colleague.position.x, ManagerPatrol.RUSH_FACTOR)
		if result != ColleagueQuiz.Result.IGNORED:
			Sfx.play(SoundBank.QUIZ_RIGHT if result == ColleagueQuiz.Result.RIGHT else SoundBank.QUIZ_WRONG)
			_start_quiz_reaction(choice, result)
	get_viewport().set_input_as_handled()


# La reponse choisie passe en vert (rebond) ou en rouge barre (secousse), les autres s'estompent
func _start_quiz_reaction(choice: int, result: ColleagueQuiz.Result) -> void:
	_reaction.start(result)
	_player.set_busy(false)
	for i in QUIZ_CHOICES:
		var style := QuizReaction.row_style(i, choice, result)
		var label := _quiz_choice_label(i)
		label.add_theme_color_override("font_color", style["color"])
		label.modulate.a = style["alpha"]
		_quiz_key(i).modulate.a = style["alpha"]
		var strike := _quiz_strike(i)
		strike.visible = style["struck"]
		strike.size.x = label.size.x
		strike.position = label.position + Vector2(0, label.size.y / 2.0)
	for node in _quiz_cloud_nodes():
		if result == ColleagueQuiz.Result.RIGHT:
			UiFx.hop(node)
		else:
			UiFx.shake(node)


func _update_quiz_reaction(delta: float) -> void:
	if not _reaction.is_active():
		return
	_reaction.update(delta)
	if not _reaction.is_active():
		_quiz_panel.visible = false
		for i in QUIZ_CHOICES:
			_quiz_choice_label(i).remove_theme_color_override("font_color")
			_quiz_choice_label(i).modulate.a = 1.0
			_quiz_key(i).modulate.a = 1.0
			_quiz_strike(i).visible = false


# Tout ce qui forme le nuage de reponses, anime d'un seul bloc
func _quiz_cloud_nodes() -> Array[Control]:
	var nodes: Array[Control] = [_quiz_cloud, $Interface/Collegue/Pensee]
	for i in QUIZ_CHOICES:
		nodes.append_array([_quiz_key(i), _quiz_choice_label(i), _quiz_strike(i)])
		if i < QUIZ_CHOICES - 1:
			nodes.append(get_node("Interface/Collegue/Separateur%d" % (i + 1)))
	return nodes


func _quiz_strike(index: int) -> ColorRect:
	return get_node("Interface/Collegue/Rature%d" % (index + 1))


func _on_post_it_body_exited(body: Node2D) -> void:
	if body != _player:
		return
	_door_code.stop_reading()
	_refresh_post_it()


func _desk_under_player() -> Area2D:
	for desk: Area2D in _desks:
		if desk.overlaps_body(_player):
			return desk
	return null


# Le tiroir de l'armoire ou le joueur fouille est ouvert, les autres sont fermes
func _refresh_desks() -> void:
	var used := _desk_under_player() if _player.is_working() else null
	for desk in _desks:
		desk.set_in_use(desk == used)


func _on_arrivee_body_entered(body: Node2D) -> void:
	if body != _player or not _progress.can_move():
		return
	# Le joueur est entre : la porte des toilettes passe a OCCUPIED
	_goal.get_node("Visuel").occupied = true
	_succeed(_score.score(par_time))


# Sortie secrete : le joueur s'enferme dans le placard avec le trousseau, bonus a la cle
func _enter_closet() -> void:
	_closet_key.open_door()
	_refresh_closet()
	Sfx.play(SoundBank.DOOR_UNLOCK)
	_closet.get_node("Visuel").occupied = true
	var score := _score.score(par_time) + LevelResult.CLOSET_BONUS
	_success_title.text = LevelResult.success_title(_level_number) + "\n" + _closet_line
	$Interface/MessageSucces/Pied.text = _closet_note
	closet_found.emit()
	_succeed(score, true)


func _succeed(score: int, via_closet := false) -> void:
	_progress.reach_goal()
	_freeze_level()
	# La fanfare joue seule, puis la musique du ticket
	Music.end_level(MusicRules.end_track(true), MusicRules.end_delay(true))
	_player.visible = false
	var time_text := LevelScore.format_time(_score.elapsed())
	_success_details.text = LevelResult.closet_details(time_text, score) if via_closet else LevelResult.details(time_text, score)
	_success_rank.text = LevelResult.rank_line(score)
	_success_stamp.text = LevelResult.CLOSET_STAMP if via_closet else LevelResult.APPROVAL_STAMP
	_success_message.visible = _progress.can_continue()
	if _progress.can_continue():
		_next_button.call_deferred("grab_focus")
		UiFx.pop_in(_success_sign)
		Sfx.play(SoundBank.SUCCESS)
		_print_receipt()
		succeeded.emit(score)


# Le ticket sort du distributeur, chaque ligne apparait quand le papier l'atteint,
# puis le tampon tombe au bas de la bande
func _print_receipt() -> void:
	var lines: Array[Control] = [_success_title, _success_details, _success_rank, _success_record, _success_coins, $Interface/MessageSucces/Pied]
	_success_paper.unroll(lines)
	Sfx.play(SoundBank.PAPER_UNROLL)
	_success_stamp.modulate.a = 0.0
	var tween := _success_stamp.create_tween()
	tween.tween_interval(ToiletPaper.UNROLL_DURATION)
	tween.tween_callback(UiFx.stamp.bind(_success_stamp, STAMP_ANGLE))


func _remember_spotter(body: Node2D, manager: Node) -> void:
	if body == _player and _progress.can_move():
		if manager in _hr_managers:
			_spotter = HrWarning.Spotter.HR
		else:
			_spotter = HrWarning.Spotter.PATROLLING if manager in _patrolling_managers else HrWarning.Spotter.WATCHING


func _on_manager_body_spotted(body: Node2D) -> void:
	if body != _player or _player.is_working() or _in_conversation():
		return
	# Une fois le niveau fini, une autre detection ne doit rien changer
	if not _progress.can_move():
		return
	_fail(_spotter)


# Fin de niveau ratee : reperage par un manager ou temps ecoule
func _fail(cause: HrWarning.Spotter) -> void:
	_spotter = cause
	_progress.fail()
	_freeze_level()
	# Le dun dun DUN joue seul, puis la musique de l'avertissement RH
	Music.end_level(MusicRules.end_track(false), MusicRules.end_delay(false))
	_take_surveillance_shot()
	_fill_hr_warning()
	_game_over_message.visible = _progress.is_game_over()
	if _progress.is_game_over():
		Sfx.play(SoundBank.BUSTED)
		_game_over_replay_button.call_deferred("grab_focus")
		UiFx.stamp(_game_over_stamp, STAMP_ANGLE)
		UiFx.shake(_game_over_sheet)


func _fill_hr_warning() -> void:
	var has_key := _has_key_door() and _door_key.has_key()
	var knows_code := _has_code() and _door_code.has_read_code()
	_game_over_form.text = HrWarning.form_text(_spotter, has_key, knows_code, _level_number, not _hr_managers.is_empty())
	_game_over_stamp.text = HrWarning.stamp_text(_spotter)
	var time_text := LevelScore.format_time(_score.elapsed())
	_game_over_details.text = HrWarning.stats(time_text, _score.wrong_codes(), _score.wrong_answers())
	_photo_caption.text = SurveillanceShot.caption(time_text)


# Derniere image dessinee (donc sans l'ecran de game over), recadree sur le joueur.
# Sans rendu (headless), la photo affiche NO SIGNAL.
func _take_surveillance_shot() -> void:
	var image: Image = null
	if DisplayServer.get_name() != "headless":
		image = get_viewport().get_texture().get_image()
	var has_image := image != null and not image.is_empty()
	_photo_no_signal.visible = not has_image
	_photo_frame.visible = has_image
	if not has_image:
		_photo.texture = null
		return
	# Le cadre vise le dessin du joueur (decale au fond par la parallaxe), pas son corps
	var focus := get_viewport().canvas_transform * _player.to_global(Vector2(_player.visual_offset(), 0))
	var crop := SurveillanceShot.crop_rect(focus, image.get_size(), SURVEILLANCE_CROP)
	_photo.texture = ImageTexture.create_from_image(image.get_region(crop))
	var center := SurveillanceShot.frame_position(focus, crop, _photo.size)
	_photo_frame.position = center - _photo_frame.size / 2.0


func _freeze_level() -> void:
	_score.stop()
	_refresh_chrono()
	_set_keypad_open(false)
	_player.set_physics_process(_progress.can_move())
	if not _progress.can_move():
		_player.stand_still()
		# Le sifflet du HUD ne passe pas sur l'ecran de fin
		_whistle_indicator.visible = false
	for manager in _managers:
		manager.set_physics_process(_progress.can_move())
