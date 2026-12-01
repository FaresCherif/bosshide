extends Node2D

signal body_spotted(body: Node2D)

const VISION_LENGTH := 150.0
const STEP_PITCH_JITTER := 0.1

@export var left_limit := -300.0
@export var right_limit := 300.0
@export var speed := ManagerPatrol.SPEED

# Portes du niveau (donnees par le niveau) : le manager ne voit pas a travers une porte fermee
var doors: Array = []
var _patrol: ManagerPatrol

@onready var _zone: Area2D = $Zone
@onready var _zone_shape: CollisionShape2D = $Zone/CollisionShape2D
@onready var _zone_visual: ColorRect = $ZoneVisuelle
@onready var _body_visual: AnimatedSprite2D = $Visuel


func _ready() -> void:
	_patrol = ManagerPatrol.new(left_limit, right_limit, speed)
	_body_visual.sprite_frames = _walk_frames()
	_body_visual.frame_changed.connect(_on_visual_frame_changed)
	_refresh_display()


func _physics_process(delta: float) -> void:
	_patrol.update(delta)
	_refresh_display()
	for body in _zone.get_overlapping_bodies():
		if LineOfSight.can_see(self, body, doors):
			body_spotted.emit(body)


func attract(target_x: float, speed_factor := 1.0) -> void:
	_patrol.attract(target_x, speed_factor)


func is_attracted() -> bool:
	return _patrol.is_attracted()


func _on_visual_frame_changed() -> void:
	if ManagerLook.is_rush_step(_patrol.is_attracted(), _body_visual.animation, _body_visual.frame):
		Sfx.play(SoundBank.RUSH_STEP, STEP_PITCH_JITTER)


# Images du manager (ManagerLook) : immobile et marche de profil, cadence selon sa vitesse
func _walk_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var paths := ManagerLook.patrol_paths()
	for animation in paths:
		frames.add_animation(animation)
		frames.set_animation_speed(animation, ManagerLook.WALK_FPS)
		for path in paths[animation]:
			frames.add_frame(animation, load(path))
	return frames


# Place le manager, met sa zone de vision devant lui et le tourne dans le sens de sa marche
func _refresh_display() -> void:
	position.x = _patrol.get_x()
	var zone_center := _patrol.get_direction() * VISION_LENGTH / 2.0
	_zone_shape.position.x = zone_center
	_zone_visual.position.x = zone_center - VISION_LENGTH / 2.0
	_body_visual.flip_h = _patrol.get_direction() < 0
	var current_speed := _patrol.get_speed()
	_body_visual.speed_scale = ManagerLook.walk_speed_scale(current_speed)
	var animation := ManagerLook.patrol_animation(current_speed)
	if _body_visual.animation != animation or not _body_visual.is_playing():
		_body_visual.play(animation)
