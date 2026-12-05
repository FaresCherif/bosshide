class_name Cutscene
extends Node2D

# Petite scene animee jouee hors des niveaux (intro avant le niveau 1, fin avant le bilan annuel) :
# elle joue les etapes de CutsceneBeats avec ses acteurs, son decor et sa camera (affichage et
# touches seulement). Entree, Espace ou un clic passent a l'etape suivante ; Echap passe la scene.

signal finished

const BUBBLE_WIDTH := 300.0
const SPEECH_PADDING := Vector2(18, 12)
const THOUGHT_PADDING := Vector2(34, 26)
const CAMERA_Y := -144.0

@export_enum("intro", "ending") var beats_name := "intro"

var _beats: Array = []
var _index := -1
var _remaining := 0.0
var _done := false
var _tween: Tween
var _camera_tween: Tween
var _bubble_actor := ""

@onready var _camera: Camera2D = $Camera2D
@onready var _bubble: SpeechBubble = $Interface/Bulle
@onready var _bubble_text: Label = $Interface/Bulle/Texte
@onready var _caption: Label = $Interface/Legende
@onready var _veil: ColorRect = $Interface/Voile
@onready var _title: Label = $Interface/Titre
@onready var _subtitle: Label = $Interface/SousTitre


func _ready() -> void:
	_camera.zoom = Vector2.ONE * LevelBounds.CAMERA_ZOOM
	_camera.make_current()
	_beats = CutsceneBeats.beats(beats_name)
	for node: CanvasItem in [_bubble, _caption, _veil, _title, _subtitle]:
		node.visible = false
	next_beat()


func _process(delta: float) -> void:
	if _done:
		return
	if _bubble.visible:
		_place_bubble()
	_remaining -= delta
	if _remaining <= 0.0:
		next_beat()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		skip()
	elif event.is_action_pressed("ui_accept") or _is_click(event):
		get_viewport().set_input_as_handled()
		next_beat()


func _is_click(event: InputEvent) -> bool:
	var click := event as InputEventMouseButton
	return click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT


# Le joueur et la photo de son bureau prennent la photo du badge
func set_employee_icon(icon_id: String) -> void:
	var player := get_node_or_null("Acteurs/" + CutsceneBeats.ACTOR_NODES["player"]) as CutsceneActor
	if player:
		player.set_icon(icon_id)
	var photo := get_node_or_null("Bureau/Photo") as IdPhoto
	if photo:
		photo.icon_id = icon_id


func current_index() -> int:
	return _index


func is_done() -> bool:
	return _done


# Termine l'etape en cours (une marche est posee a l'arrivee) et passe a la suivante
func next_beat() -> void:
	if _done:
		return
	_finish_beat()
	var next := CutsceneBeats.next_index(_index, _beats.size())
	if next < 0:
		_end()
	else:
		_start_beat(next)


func skip() -> void:
	if _done:
		return
	_finish_beat()
	_end()


func _end() -> void:
	_done = true
	_bubble.visible = false
	finished.emit()


func actor_node(actor: String) -> Node2D:
	return get_node("Acteurs/" + CutsceneBeats.ACTOR_NODES[actor])


func _start_beat(index: int) -> void:
	_index = index
	var beat: Dictionary = _beats[index]
	_remaining = CutsceneBeats.duration(beat)
	# Ceux qui ecoutent reagissent pendant l'etape
	var faces: Dictionary = beat.get("faces", {})
	for actor: String in faces:
		_set_face(actor, faces[actor])
	match beat["action"]:
		"caption":
			_caption.text = beat["text"]
			_caption.visible = true
		"say", "think":
			if beat.has("frame"):
				_set_face(beat["actor"], beat["frame"])
			_show_bubble(beat)
		"look", "pose":
			(actor_node(beat["actor"]) as CutsceneActor).set_pose(beat["frame"], beat.get("facing_left", false))
		"walk":
			var walker := actor_node(beat["actor"]) as CutsceneActor
			walker.position.x = beat["from_x"]
			_tween = walker.walk_to(beat["to_x"], _remaining)
			if beat.has("camera_x"):
				_pan_camera(beat["camera_x"], _remaining)
		"camera":
			_pan_camera(beat["to_x"], _remaining)
		"door":
			_door().occupied = beat["occupied"]
			# Le verrou claque quand quelqu'un s'enferme ; la lumiere quand il ressort
			Sfx.play(SoundBank.DOOR_UNLOCK if beat["occupied"] else SoundBank.LIGHTS_ON)
		"show":
			var shown := actor_node(beat["actor"])
			if beat.has("x"):
				shown.position.x = beat["x"]
			shown.visible = true
		"hide":
			actor_node(beat["actor"]).visible = false
		"title":
			_veil.visible = true
			_title.text = beat["text"]
			_subtitle.text = beat.get("subtitle", "")
			_title.visible = true
			_subtitle.visible = _subtitle.text != ""
			UiFx.pop_in(_title)


# Pose l'etat final de l'etape en cours ; le titre reste jusqu'a la fin de la scene
func _finish_beat() -> void:
	if _index < 0:
		return
	var beat: Dictionary = _beats[_index]
	for tween: Tween in [_tween, _camera_tween]:
		if tween:
			tween.kill()
	match beat["action"]:
		"caption":
			_caption.visible = false
		"say", "think":
			_bubble.visible = false
		"walk":
			(actor_node(beat["actor"]) as CutsceneActor).finish_walk(beat["to_x"])
			if beat.has("camera_x"):
				_camera.position.x = beat["camera_x"]
		"camera":
			_camera.position.x = beat["to_x"]


# Change l'image d'un acteur sans changer le sens de son regard
func _set_face(actor: String, frame: String) -> void:
	var node := actor_node(actor) as CutsceneActor
	node.set_pose(frame, node.facing_left())


func _pan_camera(x: float, duration: float) -> void:
	_camera_tween = create_tween()
	_camera_tween.tween_property(_camera, "position:x", x, maxf(duration, 0.01)) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _door() -> ToiletDoorVisual:
	return actor_node("door").get_node("Visuel")


# Bulle a la taille du texte (largeur maxi BUBBLE_WIDTH), au-dessus de la tete de l'acteur
func _show_bubble(beat: Dictionary) -> void:
	var thought: bool = beat["action"] == "think"
	var padding := THOUGHT_PADDING if thought else SPEECH_PADDING
	var font := _bubble_text.get_theme_font("font")
	var font_size := _bubble_text.get_theme_font_size("font_size")
	var width := minf(ceilf(font.get_string_size(beat["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x) + 4.0, BUBBLE_WIDTH)
	_bubble_text.text = beat["text"]
	_bubble_text.position = padding
	_bubble_text.size = Vector2(width, 0.0)
	# Hauteur des lignes reellement coupees a cette largeur
	var lines := _bubble_text.get_line_count()
	var height := lines * _bubble_text.get_line_height() + (lines - 1) * _bubble_text.get_theme_constant("line_spacing")
	_bubble_text.size = Vector2(width, height)
	_bubble.thought = thought
	_bubble.size = _bubble_text.size + padding * 2.0
	_bubble_actor = beat["actor"]
	_bubble.visible = true
	_place_bubble()
	Sfx.play(SoundBank.QUIZ_BUBBLE)


func _place_bubble() -> void:
	var head := actor_node(_bubble_actor).get_node("Tete") as Node2D
	var anchor := head.get_global_transform_with_canvas().origin
	var screen := get_viewport().get_visible_rect().size
	var side := SpeechBubble.Side.RIGHT if anchor.x < screen.x / 2.0 else SpeechBubble.Side.LEFT
	var rect := SpeechBubble.place(anchor, _bubble.size, screen, side)
	_bubble.position = rect.position
	_bubble.tail_x = SpeechBubble.tail_offset(anchor, rect)
	_bubble.tail_target = anchor - rect.position if _bubble.thought else Vector2.ZERO
