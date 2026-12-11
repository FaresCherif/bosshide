@tool
class_name DoorVisual
extends Control

# Porte d'un niveau (affichage seulement). La porte occupe la droite du controle, posee au sol :
# - KEY : porte en bois des archives, avec poignee et serrure ;
# - KEYPAD : porte metallique "STAFF ONLY", avec un boitier a clavier au mur, a gauche (cote d'arrivee
#   du joueur), dont le voyant passe du rouge au vert a l'ouverture.
# Ouverte, vue de cote : plus d'encadrement, un trait gris sur le mur (dessine par DepthWalls,
# derriere) montre ou le battant est fixe.
# Le battant a tourne vers nous sur ses gonds (montant droit) et depasse a droite, vu de biais,
# retenu par une cale en bois, avec l'affichette "KEEP THIS DOOR CLOSED" scotchee dessus.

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
# Battant ouvert vers nous : sa largeur vue de biais, et de combien son bord libre (plus pres) grandit
const LEAF_SWING := 22.0
# Trait de la porte ouverte, la ou le battant est fixe : fin, d'un gris beton plus fonce que le mur
const OUTLINE_WIDTH := 1.5
const HINGE_LINE_COLOR := Color(0.4, 0.4, 0.42, 1)
const LEAF_GROW := 6.0
const WEDGE_COLOR := Color(0.62, 0.45, 0.25, 1)
const SIGN_COLOR := Color(0.97, 0.96, 0.9, 1)
const SIGN_INK := Color(0.8, 0.12, 0.1, 1)
const SIGN_LINES := ["KEEP THIS", "DOOR CLOSED"]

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


# Parties de l'encadrement a peindre : fermee, tout le cadre (le battant le recouvre) ; ouverte,
# rien (vue de cote, l'encadrement ne se voit pas), seul un trait gris (hinge_line) montre ou le
# battant est fixe
static func frame_rects(frame: Rect2, is_open: bool) -> Array[Rect2]:
	if not is_open:
		return [frame]
	return []


# Trait de la porte ouverte : la ou le battant est fixe (cote droit), du haut de la porte au sol
static func hinge_line(frame: Rect2) -> PackedVector2Array:
	return PackedVector2Array([Vector2(frame.end.x, frame.position.y), frame.end])


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var frame := frame_rect()
	for rect in frame_rects(frame, open):
		draw_rect(rect, FRAME_COLOR)
	if open:
		draw_polyline(hinge_line(frame), HINGE_LINE_COLOR, OUTLINE_WIDTH)
		_draw_open_leaf(open_leaf(frame))
	else:
		_draw_leaf(opening())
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
	_draw_fitted(PLATES[style], Vector2(plate.get_center().x, plate.end.y - 2.5), plate.size.x - 2, 8, text_color)


# Ouverture de la porte (sans l'encadrement), en coordonnees du controle
func opening() -> Rect2:
	return Rect2(size.x - DOOR_WIDTH, 0, DOOR_WIDTH, size.y).grow_individual(-JAMB, -JAMB, -JAMB, 0)


# Encadrement de la porte, a droite du controle, pose au sol
func frame_rect() -> Rect2:
	return Rect2(size.x - DOOR_WIDTH, 0, DOOR_WIDTH, size.y)


# Battant ouvert vers nous, vu de biais : gonds au montant droit de l'encadrement, bord libre a
# droite, plus grand car plus pres. Points : haut des gonds, haut du bord libre, bas du bord libre,
# bas des gonds.
static func open_leaf(frame: Rect2) -> PackedVector2Array:
	var hinge := frame.end.x
	var top := frame.position.y + JAMB
	var bottom := frame.end.y
	return PackedVector2Array([
		Vector2(hinge, top), Vector2(hinge + LEAF_SWING, top - LEAF_GROW),
		Vector2(hinge + LEAF_SWING, bottom + LEAF_GROW), Vector2(hinge, bottom)])


# Point du battant ouvert : u des gonds (0) au bord libre (1), v du haut (0) au bas (1)
static func _on_leaf(leaf: PackedVector2Array, u: float, v: float) -> Vector2:
	return leaf[0].lerp(leaf[3], v).lerp(leaf[1].lerp(leaf[2], v), u)


func _draw_open_leaf(leaf: PackedVector2Array) -> void:
	draw_colored_polygon(leaf, _leaf_color().darkened(0.1))
	var outline := leaf.duplicate()
	outline.append(leaf[0])
	draw_polyline(outline, INK, 1.5)
	# Poignee pres du bord libre
	draw_line(_on_leaf(leaf, 0.8, 0.52), _on_leaf(leaf, 0.8, 0.58), INK, 2.0)
	_draw_sign(leaf)
	# Cale en bois glissee sous le bord libre
	var foot := leaf[2]
	var wedge := PackedVector2Array([foot + Vector2(-8, 0), foot + Vector2(6, 0), foot + Vector2(-8, -5)])
	draw_colored_polygon(wedge, WEDGE_COLOR)
	wedge.append(wedge[0])
	draw_polyline(wedge, INK, 1.0)


# Affichette scotchee sur le battant ouvert, de biais avec lui
func _draw_sign(leaf: PackedVector2Array) -> void:
	var corners := [_on_leaf(leaf, 0.1, 0.3), _on_leaf(leaf, 0.9, 0.3), _on_leaf(leaf, 0.9, 0.46), _on_leaf(leaf, 0.1, 0.46)]
	draw_colored_polygon(PackedVector2Array(corners), SIGN_COLOR)
	# Texte pose sur l'affichette : une boite de box x box etiree sur ses coins
	var box := 36.0
	draw_set_transform_matrix(Transform2D((corners[1] - corners[0]) / box, (corners[3] - corners[0]) / box, corners[0]))
	for i in SIGN_LINES.size():
		_draw_fitted(SIGN_LINES[i], Vector2(box / 2.0, 14 + i * 14), box - 2, 12, SIGN_INK)
	draw_set_transform_matrix(Transform2D.IDENTITY)


# Texte centre en x sur center.x, sur la ligne de base center.y, rapetisse pour tenir dans width
func _draw_fitted(text: String, center: Vector2, width: float, max_size: int, color: Color) -> void:
	var font := get_theme_default_font()
	var font_size := max_size
	while font_size > 4 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		font_size -= 1
	var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, Vector2(center.x - text_width / 2.0, center.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


# Boitier a clavier au mur : touches et voyant
func _draw_keypad_box(box: Rect2) -> void:
	draw_rect(box, Color(0.25, 0.26, 0.3, 1))
	draw_rect(box, INK, false, 1.5)
	draw_circle(Vector2(box.get_center().x, box.position.y + 4), 2.2, led_color(open))
	for row in 3:
		for col in 3:
			draw_rect(Rect2(box.position.x + 3 + col * 4, box.position.y + 9 + row * 4.5, 2.5, 2.5), Color(0.8, 0.82, 0.85, 1))
