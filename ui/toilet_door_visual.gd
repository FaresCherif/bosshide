@tool
class_name ToiletDoorVisual
extends Control

# Porte des toilettes a l'arrivee (affichage seulement) : pictogramme WC et voyant au-dessus,
# vert "VACANT", puis rouge "OCCUPIED" quand le joueur est entre.

const FRAME_COLOR := Color(0.22, 0.22, 0.25, 1)
const LEAF_COLOR := Color(0.86, 0.87, 0.84, 1)
const SIGN_COLOR := Color(0.25, 0.45, 0.75, 1)
const INK := Color(0.1, 0.1, 0.12, 1)
const VACANT_COLOR := Color(0.25, 0.8, 0.35, 1)
const OCCUPIED_COLOR := Color(0.9, 0.22, 0.18, 1)
# Hauteur du voyant au-dessus de l'encadrement
const INDICATOR_HEIGHT := 12.0

@export var occupied := false:
	set(value):
		occupied = value
		queue_redraw()


static func sign_text(is_occupied: bool) -> String:
	return "OCCUPIED" if is_occupied else "VACANT"


static func sign_color(is_occupied: bool) -> Color:
	return OCCUPIED_COLOR if is_occupied else VACANT_COLOR


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var frame := Rect2(0, INDICATOR_HEIGHT + 2, size.x, size.y - INDICATOR_HEIGHT - 2)
	var leaf := frame.grow_individual(-4, -4, -4, 0)
	draw_rect(frame, FRAME_COLOR)
	draw_rect(leaf, LEAF_COLOR)
	draw_rect(leaf, INK, false, 1.5)
	# Voyant au-dessus de la porte
	var indicator := Rect2(2, 0, size.x - 4, INDICATOR_HEIGHT)
	draw_rect(indicator, INK)
	draw_string(get_theme_default_font(), Vector2(indicator.position.x, indicator.end.y - 2.5), sign_text(occupied), HORIZONTAL_ALIGNMENT_CENTER, indicator.size.x, 9, sign_color(occupied))
	# Plaque bleue avec un homme et une femme
	var plate := Rect2(leaf.get_center().x - 14, leaf.position.y + 10, 28, 22)
	draw_rect(plate, SIGN_COLOR)
	_draw_person(Vector2(plate.position.x + 8, plate.position.y + 5), false)
	_draw_person(Vector2(plate.end.x - 8, plate.position.y + 5), true)
	draw_line(Vector2(plate.get_center().x, plate.position.y + 3), Vector2(plate.get_center().x, plate.end.y - 3), Color.WHITE, 1.0)
	# Poignee et loquet
	var handle := Vector2(leaf.position.x + 7, leaf.position.y + leaf.size.y * 0.55)
	draw_rect(Rect2(handle.x - 2, handle.y - 1.5, 9, 3), INK)
	draw_circle(handle + Vector2(0, 9), 2.5, sign_color(occupied))


# Pictogramme : tete et corps (une robe pour la femme)
func _draw_person(head: Vector2, dress: bool) -> void:
	draw_circle(head, 2.2, Color.WHITE)
	if dress:
		draw_colored_polygon(PackedVector2Array([head + Vector2(0, 3), head + Vector2(4, 11), head + Vector2(-4, 11)]), Color.WHITE)
	else:
		draw_rect(Rect2(head.x - 2.5, head.y + 3, 5, 8), Color.WHITE)
	draw_line(head + Vector2(-1.5, 10), head + Vector2(-1.5, 15), Color.WHITE, 1.5)
	draw_line(head + Vector2(1.5, 10), head + Vector2(1.5, 15), Color.WHITE, 1.5)
