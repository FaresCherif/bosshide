@tool
class_name KeyVisual
extends Control

# Cle des archives (affichage seulement) : etiquette en carton "ARCHIVES" a gauche, ficelle,
# anneau et tige en laiton a droite. Dessinee dans un cadre de BASE_SIZE mis a l'echelle du
# controle : la meme cle sert posee sur l'armoire, en vol et en icone dans le HUD.
# Un reflet passe de temps en temps (glint), sans deplacer la cle.

const BASE_SIZE := Vector2(47, 16)
const TAG_TEXT := "ARCHIVES"
const BRASS := Color(0.9, 0.72, 0.28, 1)
const CARD := Color(0.93, 0.87, 0.72, 1)
const INK := Color(0.12, 0.1, 0.08, 1)
const GLINT_PERIOD := 1.5
const GLINT_DURATION := 0.2

@export var glint := true:
	set(value):
		glint = value
		queue_redraw()

var _time := 0.0


# Le reflet passe au debut de chaque periode
static func glint_visible(time: float) -> bool:
	return fmod(time, GLINT_PERIOD) < GLINT_DURATION


func is_glinting() -> bool:
	return glint and glint_visible(_time)


func _ready() -> void:
	resized.connect(queue_redraw)


func _process(delta: float) -> void:
	var was_glinting := is_glinting()
	_time += delta
	if is_glinting() != was_glinting:
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, size / BASE_SIZE)
	# Etiquette et sa ficelle
	var tag := Rect2(0, 3, 24, 10)
	draw_line(Vector2(tag.end.x, 8), Vector2(27, 8), INK, 1.0)
	draw_rect(tag, CARD)
	draw_rect(tag, INK, false, 1.0)
	draw_circle(Vector2(tag.end.x - 2, 8), 1.0, INK)
	draw_string(get_theme_default_font(), Vector2(tag.position.x, tag.end.y - 2.5), TAG_TEXT, HORIZONTAL_ALIGNMENT_CENTER, tag.size.x - 2, 5, INK)
	# Anneau, tige et dents
	var ring := Vector2(31.5, 8)
	draw_circle(ring, 4.5, BRASS)
	draw_arc(ring, 4.5, 0, TAU, 16, INK, 1.0)
	draw_circle(ring, 1.8, INK)
	draw_rect(Rect2(36, 6.5, 10.5, 3), BRASS)
	draw_rect(Rect2(42, 9.5, 2, 2.5), BRASS)
	draw_rect(Rect2(45, 9.5, 1.5, 3.5), BRASS)
	if is_glinting():
		var star := Vector2(39, 6)
		draw_line(star + Vector2(-3, 0), star + Vector2(3, 0), Color.WHITE, 1.0)
		draw_line(star + Vector2(0, -3), star + Vector2(0, 3), Color.WHITE, 1.0)
	draw_set_transform(Vector2.ZERO)
