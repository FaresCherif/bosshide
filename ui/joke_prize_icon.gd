@tool
class_name JokePrizeIcon
extends Control

# Lot d'une case blague de la roue : une enveloppe (« Thank-you email ») ou une part de pizza
# vide, juste la boite (« Pizza party ») ; avant le tirage, un paquet cadeau mystere (affichage seulement)

@export_enum("email", "pizza", "mystery") var prize := "email":
	set(value):
		prize = value
		queue_redraw()


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	match prize:
		"pizza":
			_draw_pizza_box()
		"mystery":
			_draw_gift()
		_:
			_draw_envelope()


# Paquet cadeau a ruban rouge, un gros point d'interrogation dessus
func _draw_gift() -> void:
	var paper := Color(0.47, 0.68, 0.92, 1)
	var ribbon := Color(0.84, 0.15, 0.22, 1)
	var box := Rect2(size.x * 0.14, size.y * 0.38, size.x * 0.72, size.y * 0.5)
	var lid := Rect2(size.x * 0.08, size.y * 0.26, size.x * 0.84, size.y * 0.14)
	draw_rect(Rect2(box.position + Vector2(3, 4), box.size), Color(0, 0, 0, 0.2))
	draw_rect(box, paper)
	draw_rect(lid, paper.lightened(0.15))
	draw_rect(Rect2(size.x * 0.45, lid.position.y, size.x * 0.1, box.end.y - lid.position.y), ribbon)
	for side in [-1.0, 1.0]:
		var knot := Vector2(size.x * 0.5, lid.position.y)
		draw_colored_polygon(PackedVector2Array([knot, knot + Vector2(side * size.x * 0.2, -size.y * 0.14),
			knot + Vector2(side * size.x * 0.22, size.y * 0.02)]), ribbon)
	draw_rect(box, paper.darkened(0.35), false, 2.0)
	draw_rect(lid, paper.darkened(0.35), false, 2.0)
	var font := get_theme_font("font", "Label")
	var size_px := int(size.y * 0.32)
	draw_string(font, Vector2(box.position.x, box.end.y - size.y * 0.08), "?", HORIZONTAL_ALIGNMENT_CENTER,
		box.size.x * 0.42, size_px, Color(1, 1, 1, 0.95))


func _draw_envelope() -> void:
	var rect := Rect2(size.x * 0.1, size.y * 0.25, size.x * 0.8, size.y * 0.55)
	var paper := Color(0.97, 0.96, 0.92, 1)
	var line := Color(0.45, 0.43, 0.4, 1)
	draw_rect(Rect2(rect.position + Vector2(3, 4), rect.size), Color(0, 0, 0, 0.2))
	draw_rect(rect, paper)
	draw_rect(rect, line, false, 2.0)
	var middle := rect.get_center() + Vector2(0, rect.size.y * 0.1)
	draw_polyline(PackedVector2Array([rect.position, middle, Vector2(rect.end.x, rect.position.y)]), line, 2.0)
	# Petit coeur rouge sur le rabat : merci, c'est tout
	var heart := middle - Vector2(0, rect.size.y * 0.18)
	var r := size.x * 0.05
	draw_circle(heart + Vector2(-r * 0.7, 0), r, Color(0.84, 0.15, 0.22, 1))
	draw_circle(heart + Vector2(r * 0.7, 0), r, Color(0.84, 0.15, 0.22, 1))
	draw_colored_polygon(PackedVector2Array([heart + Vector2(-r * 1.6, r * 0.3), heart + Vector2(r * 1.6, r * 0.3), heart + Vector2(0, r * 2.0)]), Color(0.84, 0.15, 0.22, 1))


func _draw_pizza_box() -> void:
	var cardboard := Color(0.78, 0.6, 0.4, 1)
	var dark := cardboard.darkened(0.35)
	var box := Rect2(size.x * 0.08, size.y * 0.45, size.x * 0.84, size.y * 0.35)
	draw_rect(Rect2(box.position + Vector2(3, 4), box.size), Color(0, 0, 0, 0.2))
	draw_rect(box, cardboard)
	draw_rect(box, dark, false, 2.0)
	# Couvercle ouvert, en perspective, et le fond vide
	var lid := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y),
		Vector2(box.end.x - size.x * 0.06, size.y * 0.12), Vector2(box.position.x + size.x * 0.06, size.y * 0.12)])
	draw_colored_polygon(lid, cardboard.lightened(0.1))
	draw_polyline(PackedVector2Array([lid[0], lid[1], lid[2], lid[3], lid[0]]), dark, 2.0)
	draw_rect(Rect2(box.position + Vector2(6, 4), Vector2(box.size.x - 12, box.size.y * 0.35)), cardboard.darkened(0.15))
	# Quelques miettes
	for crumb in [Vector2(0.3, 0.6), Vector2(0.55, 0.57), Vector2(0.7, 0.62)]:
		draw_circle(Vector2(size.x * crumb.x, size.y * crumb.y), 2.0, Color(0.9, 0.7, 0.3, 1))
	var font := get_theme_font("font", "Label")
	draw_string(font, Vector2(lid[3].x, size.y * 0.33), "PIZZA", HORIZONTAL_ALIGNMENT_CENTER,
		lid[2].x - lid[3].x, int(size.y * 0.15), Color(0.84, 0.15, 0.22, 1))
