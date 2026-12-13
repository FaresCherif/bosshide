extends Node2D

# La RH postee : de face a son poste, elle surveille une bande de ZONE_WIDTH sous elle. Un
# sifflement (hear) l'attire : de profil, elle voit devant elle comme le manager qui patrouille,
# cherche en regardant a gauche et a droite, puis rentre (HrDuty). Un « ? » montre qu'elle a entendu.

signal body_spotted(body: Node2D)

const GROUP := "hr_managers"
const ZONE_WIDTH := 200.0
const VISION_LENGTH := 150.0
# Ses yeux, au-dessus de ses pieds (dans le couloir 1) : son cone de vision part de la
const EYES_HEIGHT := 76.0
const STEP_PITCH_JITTER := 0.1
const SHADOW_WIDTH := 44.0

@export var speed := HrDuty.SPEED
# Couloir de son poste : dans le couloir 2 (a LaneRules.LANE_2_Y), elle ne voit que ce couloir
@export var lane := LaneRules.Lane.LANE_1

# Portes du niveau (donnees par le niveau) : elle ne voit pas a travers une porte fermee
var doors: Array = []
# Murs de sa portion du couloir 2 (de x a x, x du niveau ; donnes par le niveau) : murs des portes,
# ouvertes ou non, du couloir 2 et des toilettes. Sa vue s'arrete au premier, meme quand il est attire.
var walls: Array = []
var _duty: HrDuty
var _view_offset := 0.0
var _was_alerted := false

@onready var _zone: Area2D = $Zone
@onready var _zone_shape: CollisionShape2D = $Zone/CollisionShape2D
@onready var _zone_visual: VisionCone = $ZoneVisuelle
@onready var _body_visual: AnimatedSprite2D = $Visuel
@onready var _question: Label = $Question


func _ready() -> void:
	_duty = HrDuty.new(position.x, speed)
	_zone.collision_mask = LaneRules.layers(lane)
	ContactShadow.attach(_body_visual, Vector2.ZERO, SHADOW_WIDTH)
	if lane == LaneRules.Lane.LANE_2:
		z_index = LaneRules.LANE_2_Z_INDEX
		_body_visual.scale *= LaneRules.LANE_2_SCALE
		_body_visual.modulate = LaneRules.LANE_2_TINT
	_body_visual.sprite_frames = _frames()
	_body_visual.frame_changed.connect(_on_visual_frame_changed)
	_question.visible = false
	_refresh_display()


func _physics_process(delta: float) -> void:
	_duty.update(delta)
	_refresh_display()
	for body in _zone.get_overlapping_bodies():
		if LineOfSight.can_see(self, body, doors) and not LineOfSight.walled(global_position.x, body.global_position.x, walls):
			body_spotted.emit(body)


# Le sifflement du joueur : elle va voir a target_x
func hear(target_x: float) -> void:
	_duty.hear(target_x)
	_refresh_display()


func is_front() -> bool:
	return _duty.is_front()


func is_alerted() -> bool:
	return _duty.is_alerted()


func post_x() -> float:
	return _duty.get_post_x()


# Appele par le niveau a chaque image : au couloir 2, le dessin defile moins vite
func set_view_x(ref_x: float) -> void:
	if lane != LaneRules.Lane.LANE_2:
		return
	_view_offset = DepthRules.offset(global_position.x, ref_x, DepthRules.LANE_2_PARALLAX)
	_body_visual.position.x = _view_offset
	_zone_visual.position.x = _view_offset
	_question.position.x = _view_offset - _question.size.x / 2.0


func _lane_scale() -> float:
	return LaneRules.LANE_2_SCALE if lane == LaneRules.Lane.LANE_2 else 1.0


func _on_visual_frame_changed() -> void:
	if ManagerLook.is_rush_step(_duty.is_alerted(), _body_visual.animation, _body_visual.frame):
		Sfx.play(SoundBank.RUSH_STEP, STEP_PITCH_JITTER)


func _frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var paths := ManagerLook.hr_paths()
	for animation in paths:
		frames.add_animation(animation)
		frames.set_animation_speed(animation, ManagerLook.WALK_FPS)
		for path in paths[animation]:
			frames.add_frame(animation, load(path))
	return frames


# De face : la bande sous elle ; de profil : devant elle, du cote regarde
func _refresh_display() -> void:
	position.x = _duty.get_x()
	var front := _duty.is_front()
	var direction := _duty.get_direction()
	var shape := _zone_shape.shape as RectangleShape2D
	var eyes_y := PlayerLook.FEET_Y - EYES_HEIGHT * _lane_scale()
	if front:
		# Sa bande s'arrete aux murs de chaque cote
		var left := -LineOfSight.reach(global_position.x, -1.0, ZONE_WIDTH / 2.0, walls)
		var right := LineOfSight.reach(global_position.x, 1.0, ZONE_WIDTH / 2.0, walls)
		shape.size.x = maxf(right - left, 1.0)
		_zone_shape.position.x = (left + right) / 2.0
		_zone_visual.apex = Vector2(0.0, eyes_y)
		_zone_visual.left_x = left
		_zone_visual.right_x = right
	else:
		var length := LineOfSight.reach(global_position.x, direction, VISION_LENGTH, walls)
		shape.size.x = maxf(length, 1.0)
		_zone_shape.position.x = direction * length / 2.0
		_zone_visual.apex = Vector2(direction * 6.0, eyes_y)
		_zone_visual.left_x = minf(0.0, direction * length)
		_zone_visual.right_x = maxf(0.0, direction * length)
	_body_visual.flip_h = not front and direction < 0
	var current_speed := _duty.get_speed()
	_body_visual.speed_scale = ManagerLook.walk_speed_scale(current_speed)
	var animation := ManagerLook.hr_animation(front, current_speed)
	if _body_visual.animation != animation or not _body_visual.is_playing():
		_body_visual.play(animation)
	_refresh_question()


# Le « ? » apparait (avec un petit bond) quand elle entend et reste pendant qu'elle cherche
func _refresh_question() -> void:
	var alerted := _duty.is_alerted()
	if alerted and not _was_alerted:
		_question.visible = true
		if is_inside_tree():
			UiFx.pop_in(_question)
	elif not alerted:
		_question.visible = false
	_was_alerted = alerted
