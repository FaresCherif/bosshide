@tool
class_name WhistleIcon
extends Control

# Sifflet du HUD (affichage seulement) : un sifflet d'arbitre chrome avec son cordon rouge, et un
# arc qui se remplit pendant le delai entre deux sifflements (progress de 0 a 1). Terne tant qu'on
# ne peut pas siffler, net et cerne de jaune quand il est pret.

const BASE_SIZE := Vector2(40, 32)
const CHROME := Color(0.82, 0.84, 0.88, 1)
const SHADE := Color(0.52, 0.55, 0.6, 1)
const CORD := Color(0.84, 0.2, 0.22, 1)
const INK := Color(0.1, 0.1, 0.12, 1)
const READY := Color(1.0, 0.85, 0.3, 1)
const WAITING_ALPHA := 0.45

@export_range(0.0, 1.0) var progress := 1.0:
	set(value):
		value = clampf(value, 0.0, 1.0)
		if value == progress:
			return
		progress = value
		queue_redraw()


func _ready() -> void:
	resized.connect(queue_redraw)


func is_ready() -> bool:
	return progress >= 1.0


func _draw() -> void:
	var k := minf(size.x / BASE_SIZE.x, size.y / BASE_SIZE.y)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	var alpha := 1.0 if is_ready() else WAITING_ALPHA
	var center := Vector2(15, 18)
	# Arc du delai autour de la chambre
	draw_arc(center, 14.0, -PI / 2.0, -PI / 2.0 + TAU * progress, 32, READY if is_ready() else Color(READY, 0.8), 2.5, true)
	# Cordon et anneau
	draw_polyline(PackedVector2Array([Vector2(30, 13), Vector2(35, 6), Vector2(39, 2)]), Color(CORD, alpha), 2.5)
	draw_arc(Vector2(30, 13), 3.0, 0.0, TAU, 12, Color(SHADE, alpha), 1.5)
	# Embouchure puis chambre ronde
	draw_rect(Rect2(16, 11, 15, 7), Color(CHROME, alpha))
	draw_rect(Rect2(16, 11, 15, 7), Color(INK, alpha), false, 1.5)
	draw_circle(center, 9.0, Color(CHROME, alpha))
	draw_arc(center, 9.0, 0.0, TAU, 24, Color(INK, alpha), 1.5)
	draw_circle(center + Vector2(-3, -3), 2.5, Color(1, 1, 1, alpha * 0.8))
	draw_circle(center + Vector2(2, 2), 3.0, Color(SHADE, alpha))
	draw_set_transform(Vector2.ZERO)
