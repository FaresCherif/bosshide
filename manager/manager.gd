extends Node2D

signal body_spotted(body: Node2D)

# Les yeux du Boss, sous le haut de sa tete : le cone de vision part de la
const EYES_BELOW_HEAD := 20.0

# Reglages par niveau ; start_offset avance le cycle pour desynchroniser plusieurs managers
@export var facing_duration := ManagerWatch.FACING_DURATION
@export var back_duration := ManagerWatch.BACK_DURATION
@export var sector_duration := ManagerWatch.SECTOR_DURATION
@export var start_offset := 0.0

# Portes du niveau (donnees par le niveau) : le manager ne voit pas a travers une porte fermee
var doors: Array = []
var _watch: ManagerWatch
# Images du boss (ManagerLook) : de face, les yeux sur le tiers regarde, ou de dos
var _textures := {}

# Regard en deux morceaux : le haut, des yeux aux pieds, derriere le Boss ; le bas, des pieds au
# sol du couloir 1, par-dessus la moquette du couloir 2 mais derriere tout le reste
@onready var _body_visual: Sprite2D = $Visuel
@onready var _sector_visual: VisionCone = $SecteurVisuel
@onready var _sector_floor_visual: VisionCone = $SecteurVisuelSol
@onready var _zone: Area2D = $Zone
@onready var _zone_width: float = $Zone/CollisionShape2D.shape.size.x


func _ready() -> void:
	for frame in ManagerLook.FRONT_FRAMES + [ManagerLook.BACK]:
		_textures[frame] = load(ManagerLook.watch_path(frame))
	_watch = ManagerWatch.new(facing_duration, back_duration, sector_duration)
	_watch.update(start_offset)
	_refresh_display()


# Hauteur des yeux du Boss
func eyes() -> Vector2:
	var head_top := _body_visual.position.y + (_body_visual.offset.y + ManagerLook.HEAD_TOP) * _body_visual.scale.y
	return Vector2(0, head_top + EYES_BELOW_HEAD)


# Sol regarde (de left_x a right_x) par le bas du cone ; le haut s'arrete aux pieds du Boss
func _place_cone(upper: VisionCone, lower: VisionCone, center: float, width: float) -> void:
	var apex := eyes()
	var feet := _body_visual.position.y
	var t := (feet - apex.y) / (PlayerLook.FEET_Y - apex.y)
	for cone: VisionCone in [upper, lower]:
		cone.apex = apex
	upper.left_x = (center - width / 2.0) * t
	upper.right_x = (center + width / 2.0) * t
	upper.floor_y = feet
	lower.left_x = center - width / 2.0
	lower.right_x = center + width / 2.0
	lower.floor_y = PlayerLook.FEET_Y
	lower.top_y = feet





func _physics_process(delta: float) -> void:
	_watch.update(delta)
	_refresh_display()
	# Test a chaque frame : couvre aussi le joueur deja la quand le regard arrive
	for body in _zone.get_overlapping_bodies():
		if _watch.sees(body.global_position.x - global_position.x, _zone_width) and LineOfSight.can_see(self, body, doors):
			body_spotted.emit(body)


func _refresh_display() -> void:
	var facing := _watch.is_facing()
	_body_visual.texture = _textures[ManagerLook.watch_frame(facing, _watch.current_sector())]
	for cone: VisionCone in [_sector_visual, _sector_floor_visual]:
		cone.visible = facing
	# Le cone du tiers regarde glisse avec le regard, comme la detection
	_place_cone(_sector_visual, _sector_floor_visual, _watch.look_center(_zone_width), _zone_width / 3.0)
