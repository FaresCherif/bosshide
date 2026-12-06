extends CharacterBody2D

const STEP_PITCH_JITTER := 0.08

var _work := PlayerWork.new()
var _look := PlayerLook.new()
var _icon_id := ""
var _lane := LaneRules.Lane.LANE_1
var _switch_tween: Tween

@onready var _visual: AnimatedSprite2D = $Visuel
# Dessin du couloir 1, celui de la scene
@onready var _front_position := _visual.position
@onready var _front_scale := _visual.scale


func _ready() -> void:
	if _icon_id == "":
		set_look(EmployeeProfile.DEFAULT_ICON)
	_visual.frame_changed.connect(_on_visual_frame_changed)
	# Passer a la marche repart de l'image 0 sans changement d'image signale : le premier pas sonne ici
	_visual.animation_changed.connect(_on_visual_frame_changed)
	_refresh_display()


func _unhandled_input(event: InputEvent) -> void:
	# Seul un nouvel appui compte : une touche deja maintenue n'arrete pas le travail
	if event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
		_work.stop()
		_refresh_display()


func _physics_process(_delta: float) -> void:
	var direction := 0.0 if is_switching() else _work.allowed_direction(Input.get_axis("move_left", "move_right"))
	velocity.x = PlayerMovement.horizontal_velocity(direction)
	move_and_slide()
	_look.face(direction)
	_refresh_display(direction)


func is_working() -> bool:
	return _work.is_working()


func press_work(on_desk: bool, searching := false) -> void:
	_work.press_work(on_desk, searching)
	_refresh_display()


func lane() -> LaneRules.Lane:
	return _lane


func is_switching() -> bool:
	return _switch_tween != null and _switch_tween.is_running()


# Appele par le niveau devant une ouverture de la cloison : le corps reste a sa hauteur, seuls ses
# calques (ce qui le voit, ce qui le bloque) et son dessin changent
func set_lane(lane: LaneRules.Lane, animated := true) -> void:
	_lane = lane
	collision_layer = LaneRules.layers(lane)
	collision_mask = LaneRules.mask(lane)
	var back := lane == LaneRules.Lane.LANE_2
	z_index = LaneRules.LANE_2_Z_INDEX if back else 0
	var position_to := _front_position + (Vector2(0, LaneRules.LANE_2_OFFSET_Y) if back else Vector2.ZERO)
	var scale_to := _front_scale * (LaneRules.LANE_2_SCALE if back else 1.0)
	var tint := LaneRules.LANE_2_TINT if back else Color.WHITE
	if _switch_tween:
		_switch_tween.kill()
	if not animated:
		_visual.position = position_to
		_visual.scale = scale_to
		_visual.modulate = tint
		return
	_switch_tween = create_tween().set_parallel()
	_switch_tween.tween_property(_visual, "position", position_to, LaneRules.SWITCH_DURATION).set_trans(Tween.TRANS_SINE)
	_switch_tween.tween_property(_visual, "scale", scale_to, LaneRules.SWITCH_DURATION)
	_switch_tween.tween_property(_visual, "modulate", tint, LaneRules.SWITCH_DURATION)


func is_busy() -> bool:
	return _work.is_busy()


func set_busy(busy: bool) -> void:
	_work.set_busy(busy)


# Appele par le niveau : l'apparence de la photo choisie pour le badge
func set_look(icon_id: String) -> void:
	_icon_id = icon_id
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var paths := PlayerLook.frame_paths(icon_id)
	for animation in paths:
		frames.add_animation(animation)
		frames.set_animation_speed(animation, PlayerLook.FPS[animation])
		for path in paths[animation]:
			frames.add_frame(animation, load(path))
	$Visuel.sprite_frames = frames
	_refresh_display()


# Appele par le niveau quand il fige le joueur : pas de marche sur place
func stand_still() -> void:
	_refresh_display()


# Les pas sur la moquette, un peu differents a chaque fois
func _on_visual_frame_changed() -> void:
	if PlayerLook.is_step_frame(_visual.animation, _visual.frame):
		Sfx.play(SoundBank.STEP, STEP_PITCH_JITTER)


func _refresh_display(direction: float = 0.0) -> void:
	if _visual == null:
		return
	_visual.flip_h = _look.facing_left()
	var animation := PlayerLook.animation(direction, _work.is_working(), _work.is_searching())
	if _visual.animation != animation or not _visual.is_playing():
		_visual.play(animation)
