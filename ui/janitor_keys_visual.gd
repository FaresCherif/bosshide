@tool
class_name JanitorKeysVisual
extends Control

# Trousseau du concierge (affichage seulement) : un gros anneau, trois cles qui pendent et une
# etiquette "JANITOR". Dessine dans un cadre de BASE_SIZE mis a l'echelle du controle : le meme
# trousseau sert accroche au mur du fond, en vol et en icone dans le HUD. hook dessine le crochet
# et la petite planche a cles vissee au mur qui le porte.

const BASE_SIZE := Vector2(26, 40)
const TAG_TEXT := "JANITOR"
const STEEL := Color(0.75, 0.77, 0.8, 1)
const BRASS := Color(0.9, 0.72, 0.28, 1)
const TAG := Color(0.95, 0.55, 0.2, 1)
const INK := Color(0.12, 0.1, 0.08, 1)
const BOARD := Color(0.55, 0.4, 0.25, 1)

@export var hook := true:
	set(value):
		hook = value
		queue_redraw()


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, size / BASE_SIZE)
	var ring := Vector2(13, 9)
	if hook:
		var board := Rect2(-5, -6, 36, 50)
		draw_rect(board, BOARD)
		draw_rect(board, INK, false, 1.0)
		draw_circle(board.position + Vector2(4, 4), 1.2, INK)
		draw_circle(board.position + Vector2(board.size.x - 4, 4), 1.2, INK)
		draw_rect(Rect2(10, 0, 6, 3), INK)
		draw_line(Vector2(13, 3), Vector2(13, 5), INK, 1.5)
	draw_arc(ring, 5.0, 0, TAU, 20, STEEL, 2.0)
	draw_arc(ring, 6.0, 0, TAU, 20, INK, 0.8)
	# Trois cles qui pendent de l'anneau, en eventail
	for i in 3:
		var angle := -0.35 + i * 0.35
		var top := ring + Vector2(sin(angle), cos(angle)) * 5.0
		var tip := top + Vector2(sin(angle), cos(angle)) * 16.0
		var color := BRASS if i == 1 else STEEL
		draw_line(top, tip, color, 2.5)
		draw_circle(top, 2.0, color)
		draw_line(tip, tip + Vector2(2.5, 0).rotated(-angle), color, 2.0)
	# Etiquette orange du concierge
	var tag := Rect2(3, 27, 20, 9)
	draw_rect(tag, TAG)
	draw_rect(tag, INK, false, 0.8)
	draw_string(get_theme_default_font(), Vector2(tag.position.x, tag.end.y - 2.2), TAG_TEXT, HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 4, INK)
