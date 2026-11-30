@tool
class_name PostItVisual
extends Control

# Post-it colle au mur (affichage seulement) : penche dans son dessin, avec un bout de ruban
# adhesif et des gribouillis. Le noeud lui-meme ne tourne pas.

const PAPER_COLOR := Color(1, 0.92, 0.45, 1)
const TAPE_COLOR := Color(0.95, 0.95, 0.9, 0.6)
const INK := Color(0.15, 0.15, 0.3, 1)
const TILT := -0.12


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var center := size / 2.0
	draw_set_transform(center, TILT)
	var paper := Rect2(-center, size)
	draw_rect(Rect2(paper.position + Vector2(1.5, 2), paper.size), Color(0, 0, 0, 0.25))
	draw_rect(paper, PAPER_COLOR)
	# Coin recourbe en bas a droite
	var corner := paper.end
	draw_colored_polygon(PackedVector2Array([corner + Vector2(-6, 0), corner, corner + Vector2(0, -6)]), PAPER_COLOR.darkened(0.2))
	# Gribouillis : quatre chiffres illisibles et un soulignement
	for i in 4:
		var x := paper.position.x + 4 + i * 4.5
		draw_line(Vector2(x, -2), Vector2(x + 2.5, 3), INK, 1.2)
	draw_line(Vector2(paper.position.x + 3, 6), Vector2(paper.end.x - 5, 5), INK, 1.0)
	# Ruban adhesif en haut
	draw_rect(Rect2(-6, paper.position.y - 3, 12, 6), TAPE_COLOR)
	draw_set_transform(Vector2.ZERO)
