@tool
class_name AnnualDiploma
extends Control

# Diplome du bilan annuel (affichage seulement) : accroche a un clou par une cordelette,
# cadre dore aux coins ornes, parchemin creme avec un double filet et une ligne de signature.

const NAIL_HEIGHT := 40.0
const FRAME_WIDTH := 26.0
const INNER_MARGIN := 12.0
const CORNER_SIZE := 14.0
const GOLD := Color(0.78, 0.6, 0.22, 1)
const GOLD_DARK := Color(0.5, 0.36, 0.1, 1)
const GOLD_LIGHT := Color(0.95, 0.82, 0.45, 1)
const PARCHMENT := Color(0.98, 0.95, 0.84, 1)
const INK := Color(0.42, 0.3, 0.16, 1)
const CORD := Color(0.3, 0.22, 0.14, 1)
const NAIL := Color(0.35, 0.35, 0.38, 1)
const SHADOW := Color(0, 0, 0, 0.28)

# Ligne de signature, en coordonnees du diplome (le label de signature se pose dessus)
@export var signature_from := Vector2(330, 430)
@export var signature_to := Vector2(540, 430)


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	_draw_cord()
	draw_rect(Rect2(rect.position + Vector2(8, 10), rect.size), SHADOW)
	_draw_frame(rect)
	var paper := rect.grow(-FRAME_WIDTH)
	draw_rect(paper, PARCHMENT)
	draw_rect(paper.grow(-INNER_MARGIN), INK, false, 2.0)
	draw_rect(paper.grow(-INNER_MARGIN - 5.0), INK, false, 1.0)
	draw_line(signature_from, signature_to, INK, 2.0)


# Cordelette du clou jusqu'aux deux pitons du haut du cadre
func _draw_cord() -> void:
	var nail := Vector2(size.x / 2.0, -NAIL_HEIGHT)
	for x in [size.x * 0.25, size.x * 0.75]:
		draw_line(nail, Vector2(x, FRAME_WIDTH * 0.5), CORD, 3.0)
		draw_circle(Vector2(x, FRAME_WIDTH * 0.5), 4.0, GOLD_DARK)
	draw_circle(nail, 7.0, NAIL)
	draw_circle(nail - Vector2(2, 2), 2.5, Color(0.7, 0.7, 0.74, 1))


func _draw_frame(rect: Rect2) -> void:
	draw_rect(rect, GOLD)
	# Biseaux : clair en haut a gauche, sombre en bas a droite
	var w := FRAME_WIDTH
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 4)), GOLD_LIGHT)
	draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), GOLD_LIGHT)
	draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 4), Vector2(rect.size.x, 4)), GOLD_DARK)
	draw_rect(Rect2(rect.position + Vector2(rect.size.x - 4, 0), Vector2(4, rect.size.y)), GOLD_DARK)
	draw_rect(rect.grow(-w + 3), GOLD_DARK, false, 3.0)
	for corner in [Vector2(w / 2, w / 2), Vector2(rect.size.x - w / 2, w / 2),
			Vector2(w / 2, rect.size.y - w / 2), Vector2(rect.size.x - w / 2, rect.size.y - w / 2)]:
		_draw_ornament(corner)


# Losange dore avec un point au centre, dans chaque coin du cadre
func _draw_ornament(center: Vector2) -> void:
	var s := CORNER_SIZE / 2.0
	var points := PackedVector2Array([center + Vector2(0, -s), center + Vector2(s, 0), center + Vector2(0, s), center + Vector2(-s, 0)])
	draw_colored_polygon(points, GOLD_LIGHT)
	points.append(points[0])
	draw_polyline(points, GOLD_DARK, 1.5)
	draw_circle(center, 2.0, GOLD_DARK)
