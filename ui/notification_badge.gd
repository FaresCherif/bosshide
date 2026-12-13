@tool
class_name NotificationBadge
extends Control

# Pastille rouge de notification (affichage seulement) : un rond rouge cerne de blanc avec un « ! »,
# qui pulse doucement pour attirer l'oeil

const FILL := Color(0.86, 0.16, 0.14, 1)
const RIM := Color(1, 1, 1, 1)
const RIM_WIDTH := 2.5
const PULSE_SPEED := 4.0
const PULSE_AMOUNT := 0.08

var _time := 0.0


static func pulse_scale(time: float) -> float:
	return 1.0 + PULSE_AMOUNT * (0.5 + 0.5 * sin(time * PULSE_SPEED))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_center_pivot)
	_center_pivot()


func _center_pivot() -> void:
	pivot_offset = size / 2.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	scale = Vector2.ONE * pulse_scale(_time)


func _draw() -> void:
	var center := size / 2.0
	var radius := minf(size.x, size.y) / 2.0
	draw_circle(center, radius, RIM)
	draw_circle(center, radius - RIM_WIDTH, FILL)
	# « ! » : un trait et un point
	var half := radius * 0.16
	draw_rect(Rect2(center.x - half, center.y - radius * 0.55, half * 2.0, radius * 0.7), RIM)
	draw_circle(Vector2(center.x, center.y + radius * 0.42), half * 1.15, RIM)
