@tool
class_name BroomBadge
extends Control

# Petit balai dessine au marqueur sur le post-it d'un niveau dont le placard de menage a ete trouve.
# Dessine dans un cadre de BASE_SIZE mis a l'echelle du controle.

const BASE_SIZE := Vector2(32, 32)
const HANDLE := Color(0.55, 0.35, 0.18, 1)
const BRISTLES := Color(0.85, 0.68, 0.25, 1)
const INK := Color(0.17, 0.17, 0.2, 1)


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, size / BASE_SIZE)
	# Manche en diagonale, botte de paille en bas a gauche
	draw_line(Vector2(27, 3), Vector2(13, 19), INK, 4.0)
	draw_line(Vector2(27, 3), Vector2(13, 19), HANDLE, 2.5)
	var bristles := PackedVector2Array([Vector2(10, 16), Vector2(16, 22), Vector2(9, 31), Vector2(1, 23)])
	draw_colored_polygon(bristles, BRISTLES)
	bristles.append(bristles[0])
	draw_polyline(bristles, INK, 1.5)
	for i in 3:
		draw_line(Vector2(8 + i * 2, 21 + i), Vector2(3 + i * 2, 26 + i), INK, 1.0)
	draw_line(Vector2(9, 16), Vector2(17, 22), INK, 2.0)
