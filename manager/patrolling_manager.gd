extends Node2D

signal body_spotted(body: Node2D)

const VISION_LENGTH := 150.0
# Ses yeux, au-dessus de ses pieds (dans le couloir 1) : son cone de vision part de la
const EYES_HEIGHT := 76.0
const STEP_PITCH_JITTER := 0.1
const SHADOW_WIDTH := 44.0

@export var left_limit := -300.0
@export var right_limit := 300.0
@export var speed := ManagerPatrol.SPEED
# Couloir de sa ronde : dans le couloir 2 (a LaneRules.LANE_2_Y), il ne voit que ce couloir
@export var lane := LaneRules.Lane.LANE_1

# Portes du niveau (donnees par le niveau) : le manager ne voit pas a travers une porte fermee
var doors: Array = []
# Murs de sa portion du couloir 2 (de x a x, x du niveau ; donnes par le niveau) : murs des portes,
# ouvertes ou non, du couloir 2 et des toilettes. Sa vue s'arrete au premier, meme quand il est attire.
var walls: Array = []
var _patrol: ManagerPatrol
# Decalage de parallaxe du dessin (couloir 2 seulement), donne par le niveau
var _view_offset := 0.0

@onready var _zone: Area2D = $Zone
@onready var _zone_shape: CollisionShape2D = $Zone/CollisionShape2D
@onready var _zone_visual: VisionCone = $ZoneVisuelle
@onready var _body_visual: AnimatedSprite2D = $Visuel


func _ready() -> void:
	_patrol = ManagerPatrol.new(left_limit, right_limit, speed)
	_zone.collision_mask = LaneRules.layers(lane)
	ContactShadow.attach(_body_visual, Vector2.ZERO, SHADOW_WIDTH)
	if lane == LaneRules.Lane.LANE_2:
		z_index = LaneRules.LANE_2_Z_INDEX
		_body_visual.scale *= LaneRules.LANE_2_SCALE
		_body_visual.modulate = LaneRules.LANE_2_TINT
	_body_visual.sprite_frames = _walk_frames()
	_body_visual.frame_changed.connect(_on_visual_frame_changed)
	_refresh_display()


func _physics_process(delta: float) -> void:
	_patrol.update(delta)
	_refresh_display()
	for body in _zone.get_overlapping_bodies():
		if LineOfSight.can_see(self, body, doors) and not LineOfSight.walled(global_position.x, body.global_position.x, walls):
			body_spotted.emit(body)


# Appele par le niveau a chaque image, ref_x etant le x du joueur : au fond, le dessin defile moins vite
func set_view_x(ref_x: float) -> void:
	if lane != LaneRules.Lane.LANE_2:
		return
	_view_offset = DepthRules.offset(global_position.x, ref_x, DepthRules.LANE_2_PARALLAX)
	_body_visual.position.x = _view_offset
	_zone_visual.position.x = _view_offset


func _lane_scale() -> float:
	return LaneRules.LANE_2_SCALE if lane == LaneRules.Lane.LANE_2 else 1.0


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
	var direction := _patrol.get_direction()
	var length := LineOfSight.reach(global_position.x, direction, VISION_LENGTH, walls)
	(_zone_shape.shape as RectangleShape2D).size.x = maxf(length, 1.0)
	_zone_shape.position.x = direction * length / 2.0
	_zone_visual.apex = Vector2(direction * 6.0, PlayerLook.FEET_Y - EYES_HEIGHT * _lane_scale())
	_zone_visual.left_x = minf(0.0, direction * length)
	_zone_visual.right_x = maxf(0.0, direction * length)
	_body_visual.flip_h = _patrol.get_direction() < 0
	var current_speed := _patrol.get_speed()
	_body_visual.speed_scale = ManagerLook.walk_speed_scale(current_speed)
	var animation := ManagerLook.patrol_animation(current_speed)
	if _body_visual.animation != animation or not _body_visual.is_playing():
		_body_visual.play(animation)
