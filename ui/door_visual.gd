@tool
class_name DoorVisual
extends Control

# Porte d'un niveau (affichage seulement). La porte occupe la droite du controle, posee au sol :
# - KEY : porte en bois des archives, avec poignee et serrure ;
# - KEYPAD : porte metallique "STAFF ONLY", avec un boitier a clavier au mur, a gauche (cote d'arrivee
#   du joueur), dont le voyant passe du rouge au vert a l'ouverture.
# Ouverte, il ne reste que l'encadrement (montants et linteau) : on voit le decor a travers,
# comme un passage qu'on traverse, et le battant est rabattu cote charniere (a droite).

enum Style { KEY, KEYPAD }

const DOOR_WIDTH := 52.0
const FRAME_COLOR := Color(0.22, 0.22, 0.25, 1)
# Epaisseur des montants et du linteau
const JAMB := 4.0
const WOOD_COLOR := Color(0.55, 0.36, 0.2, 1)
const METAL_COLOR := Color(0.6, 0.63, 0.67, 1)
const BRASS_COLOR := Color(0.85, 0.68, 0.3, 1)
const INK := Color(0.1, 0.1, 0.12, 1)
const LED_CLOSED := Color(0.95, 0.2, 0.15, 1)
const LED_OPEN := Color(0.25, 0.9, 0.35, 1)
const PLATES := {Style.KEY: "ARCHIVES", Style.KEYPAD: "STAFF ONLY"}

@export var style := Style.KEY:
	set(value):
		style = value
		queue_redraw()

@export var open := false:
	set(value):
		open = value
		queue_redraw()


static func led_color(is_open: bool) -> Color:
	return LED_OPEN if is_open else LED_CLOSED


# Parties de l'encadrement a peindre : fermee, tout le cadre (le battant le recouvre) ;
# ouverte, les deux montants et le linteau seulement, l'ouverture reste transparente
static func frame_rects(frame: Rect2, is_open: bool) -> Array[Rect2]:
	if not is_open:
		return [frame]
	return [
		Rect2(frame.position, Vector2(JAMB, frame.size.y)),
		Rect2(frame.end.x - JAMB, frame.position.y, JAMB, frame.size.y),
		Rect2(frame.position, Vector2(frame.size.x, JAMB)),
	]


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var frame := Rect2(size.x - DOOR_WIDTH, 0, DOOR_WIDTH, size.y)
	var leaf := frame.grow_individual(-JAMB, -JAMB, -JAMB, 0)
	for rect in frame_rects(frame, open):
		draw_rect(rect, FRAME_COLOR)
	if open:
		_draw_open_leaf(leaf)
	else:
		_draw_leaf(leaf)
	if style == Style.KEYPAD:
		_draw_keypad_box(Rect2(2, size.y * 0.42, 16, 24))


func _leaf_color() -> Color:
	return WOOD_COLOR if style == Style.KEY else METAL_COLOR


func _draw_leaf(leaf: Rect2) -> void:
	var color := _leaf_color()
	draw_rect(leaf, color)
	draw_rect(leaf, INK, false, 1.5)
	var handle_y := leaf.position.y + leaf.size.y * 0.55
	if style == Style.KEY:
		# Deux panneaux moulures, poignee ronde et serrure
		for panel in [Rect2(leaf.position.x + 6, leaf.position.y + 26, leaf.size.x - 12, leaf.size.y * 0.3),
				Rect2(leaf.position.x + 6, leaf.position.y + leaf.size.y * 0.62, leaf.size.x - 12, leaf.size.y * 0.3)]:
			draw_rect(panel, color.darkened(0.15))
			draw_rect(panel, color.darkened(0.35), false, 1.0)
		var knob := Vector2(leaf.end.x - 7, handle_y)
		draw_circle(knob, 3.5, BRASS_COLOR)
		draw_circle(knob + Vector2(0, 8), 1.6, INK)
		draw_line(knob + Vector2(0, 8), knob + Vector2(0, 12), INK, 1.4)
	else:
		# Hublot, barre anti-panique et poignee a levier
		var window := Rect2(leaf.get_center().x - 7, leaf.position.y + 24, 14, 18)
		draw_rect(window, Color(0.55, 0.7, 0.8, 1))
		draw_rect(window, INK, false, 1.5)
		draw_rect(Rect2(leaf.position.x + 4, handle_y - 2, leaf.size.x - 8, 5), color.darkened(0.25))
		draw_rect(Rect2(leaf.end.x - 12, handle_y + 10, 8, 3), INK)
	_draw_plate(leaf)


# Plaque en haut de la porte
func _draw_plate(leaf: Rect2) -> void:
	var plate := Rect2(leaf.position.x + 4, leaf.position.y + 6, leaf.size.x - 8, 12)
	draw_rect(plate, Color(0.95, 0.93, 0.85, 1) if style == Style.KEY else Color(0.85, 0.2, 0.18, 1))
	var text_color := INK if style == Style.KEY else Color.WHITE
	draw_string(get_theme_default_font(), Vector2(plate.position.x, plate.end.y - 2.5), PLATES[style], HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 8, text_color)


# Battant ouvert vers nous, vu de biais contre l'encadrement droit
func _draw_open_leaf(leaf: Rect2) -> void:
	var hinge := leaf.end.x + 4
	var depth := 14.0
	var points := PackedVector2Array([
		Vector2(hinge, leaf.position.y), Vector2(hinge + depth, leaf.position.y + 6),
		Vector2(hinge + depth, leaf.end.y - 4), Vector2(hinge, leaf.end.y)])
	draw_colored_polygon(points, _leaf_color().darkened(0.2))
	points.append(points[0])
	draw_polyline(points, INK, 1.5)


# Boitier a clavier au mur : touches et voyant
func _draw_keypad_box(box: Rect2) -> void:
	draw_rect(box, Color(0.25, 0.26, 0.3, 1))
	draw_rect(box, INK, false, 1.5)
	draw_circle(Vector2(box.get_center().x, box.position.y + 4), 2.2, led_color(open))
	for row in 3:
		for col in 3:
			draw_rect(Rect2(box.position.x + 3 + col * 4, box.position.y + 9 + row * 4.5, 2.5, 2.5), Color(0.8, 0.82, 0.85, 1))
