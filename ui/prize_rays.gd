class_name PrizeRays
extends Control

# Rayons dores nets qui tournent lentement derriere la carte d'un lot Legendary, depuis le centre du
# noeud (affichage seulement ; un parent qui coupe a la feuille les empeche de deborder)

const RAYS := 12
const SPEED := 0.3
const COLOR := Color(1, 0.82, 0.28, 0.26)

# Longueur des rayons
@export var reach := 300.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var center := size / 2.0
	var turn := Time.get_ticks_msec() / 1000.0 * SPEED
	var half := PI / RAYS * 0.5
	for i in RAYS:
		var angle := turn + TAU * i / RAYS
		draw_colored_polygon(PackedVector2Array([center,
			center + Vector2.from_angle(angle - half) * reach,
			center + Vector2.from_angle(angle + half) * reach]), COLOR)
