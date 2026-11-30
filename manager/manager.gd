extends Node2D

signal body_spotted(body: Node2D)

const ARROW_MAX_ANGLE := deg_to_rad(60.0)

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

@onready var _body_visual: Sprite2D = $Visuel
@onready var _zone_visual: ColorRect = $ZoneVisuelle
@onready var _sector_visual: ColorRect = $SecteurVisuel
@onready var _arrow: Node2D = $Fleche
@onready var _zone: Area2D = $Zone
@onready var _zone_width: float = $Zone/CollisionShape2D.shape.size.x


func _ready() -> void:
	for frame in ManagerLook.FRONT_FRAMES + [ManagerLook.BACK]:
		_textures[frame] = load(ManagerLook.watch_path(frame))
	_watch = ManagerWatch.new(facing_duration, back_duration, sector_duration)
	_watch.update(start_offset)
	_refresh_display()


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
	_zone_visual.visible = facing
	_sector_visual.visible = facing
	var sector_width := _sector_visual.size.x
	_sector_visual.position.x = _watch.current_sector() * sector_width - sector_width / 2.0
	_arrow.visible = _watch.is_arrow_visible()
	_arrow.rotation = -_watch.look_position() * ARROW_MAX_ANGLE
