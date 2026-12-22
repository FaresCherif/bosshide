@tool
class_name FilingCabinetVisual
extends Control

# Armoire metallique a trois tiroirs, posee au sol en bas du controle (affichage seulement).
# Quand le joueur y fait semblant de chercher (open), le tiroir du haut est tire et des dossiers depassent.

const BODY_COLOR := Color(0.55, 0.57, 0.6, 1)
const DRAWER_COLOR := Color(0.64, 0.66, 0.69, 1)
const INK := Color(0.1, 0.1, 0.12, 1)
# Dessus de l'armoire dans le controle : un peu plus haut que le plateau d'un bureau
const TOP_Y := 44.0
const WIDTH := 72.0
const DRAWERS := 3
const DRAWER_HEIGHT := 15.0
const LABELS := ["A-H", "I-P", "Q-Z"]
const FOLDER_COLORS := [Color(0.89, 0.76, 0.48), Color(0.8, 0.3, 0.28), Color(0.35, 0.5, 0.75), Color(0.89, 0.76, 0.48), Color(0.4, 0.62, 0.4)]

@export var open := false:
	set(value):
		# Le niveau le regle a chaque image
		if value == open:
			return
		open = value
		queue_redraw()


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var left := (size.x - WIDTH) / 2.0
	var bottom := size.y
	if open:
		_draw_folders(left)
	# Caisson, dessus et socle
	draw_rect(Rect2(left, TOP_Y, WIDTH, bottom - TOP_Y), BODY_COLOR)
	draw_rect(Rect2(left, TOP_Y, WIDTH, bottom - TOP_Y), INK, false, 2.0)
	draw_rect(Rect2(left - 2, TOP_Y - 3, WIDTH + 4, 4), BODY_COLOR.lightened(0.25))
	draw_rect(Rect2(left + 2, bottom - 4, WIDTH - 4, 4), INK)
	for i in DRAWERS:
		_draw_drawer(left, TOP_Y + 3 + i * DRAWER_HEIGHT, i, open and i == 0)


func _draw_drawer(left: float, y: float, index: int, pulled: bool) -> void:
	# Un tiroir tire avance vers nous : un peu plus large, plus bas, avec son ombre
	var front := Rect2(left + 3, y, WIDTH - 6, DRAWER_HEIGHT - 2)
	if pulled:
		front = front.grow_individual(2, -1, 2, 3)
		draw_rect(Rect2(front.position.x, front.end.y, front.size.x, 3), Color(0, 0, 0, 0.35))
	draw_rect(front, DRAWER_COLOR)
	draw_rect(front, INK, false, 1.5)
	var center := front.get_center().x
	# Porte-etiquette et poignee
	var label := Rect2(center - 8, front.position.y + 2, 16, 6)
	draw_rect(label, Color(0.96, 0.95, 0.9, 1))
	draw_string(get_theme_default_font(), Vector2(label.position.x, label.end.y - 0.5), LABELS[index], HORIZONTAL_ALIGNMENT_CENTER, label.size.x, 6, INK)
	draw_rect(Rect2(center - 7, front.end.y - 4, 14, 2.5), INK)


# Dossiers qui depassent du tiroir ouvert, chacun avec son onglet
func _draw_folders(left: float) -> void:
	var count := FOLDER_COLORS.size()
	var step := (WIDTH - 12) / count
	for i in count:
		var x := left + 6 + i * step
		var height := 10.0 + (i * 7) % 6
		var rect := Rect2(x, TOP_Y - height, step - 1, height + 2)
		draw_rect(rect, FOLDER_COLORS[i])
		draw_rect(rect, INK, false, 1.0)
		draw_rect(Rect2(x + 2 + (i % 2) * 3, rect.position.y - 3, 5, 3), FOLDER_COLORS[i].darkened(0.15))
