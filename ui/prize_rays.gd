class_name PrizeRays
extends Control

# Rayons dores nets qui tournent lentement derriere la carte d'un lot Legendary, depuis le centre du
# noeud (affichage seulement ; un parent qui coupe a la feuille les empeche de deborder)

const RAYS := 12
const SPEED := 0.3
const COLOR := Color(1, 0.82, 0.28, 0.26)

# Longueur des rayons
@export var reach := 300.0:
	set(value):
		reach = value
		_rays.queue_redraw()


# Dessines une fois, puis leur noeud tourne autour du centre
var _rays := Node2D.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rays.draw.connect(_draw_rays)
	add_child(_rays, false, Node.INTERNAL_MODE_FRONT)
	resized.connect(_center_rays)
	_center_rays()


func _notification(what: int) -> void:
	# Jamais entre dans l'arbre : _rays n'a pas de parent pour le liberer
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_rays) and _rays.get_parent() == null:
		_rays.free()


func _center_rays() -> void:
	_rays.position = size / 2.0


func _process(_delta: float) -> void:
	_rays.rotation = Time.get_ticks_msec() / 1000.0 * SPEED


func _draw_rays() -> void:
	var batch := PolygonBatch.new()
	var half := PI / RAYS * 0.5
	for i in RAYS:
		var angle := TAU * i / RAYS
		batch.add(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(angle - half) * reach,
			Vector2.from_angle(angle + half) * reach]), COLOR)
	batch.flush(_rays)
