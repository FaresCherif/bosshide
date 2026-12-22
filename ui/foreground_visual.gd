class_name ForegroundProps
extends Node2D

# Premier plan (affichage seulement) : silhouettes sombres de mobilier tout pres de l'ecran (dossier
# de chaise, plante, corbeille, fontaine a eau) qui depassent du bas de l'ecran et defilent plus
# vite que le couloir 1. Le niveau les met dans la vue floue (DepthOfField) et leur donne le x du
# joueur (view_x) et le bas visible de l'ecran (bottom_y). Placement : DepthRules.foreground_props.

const Z := 50
const COLOR := Color(0.07, 0.07, 0.09, 0.92)
const EDGE := Color(0.16, 0.16, 0.2, 0.92)
const LEAF := Color(0.08, 0.13, 0.09, 0.92)
# Les objets sont pres de l'ecran : plus grands que le decor du niveau
const SIZE := 1.6
# Demi-largeur du plus large (la plante), flou compris
const MAX_HALF_WIDTH := 90.0

var props: Array[Dictionary] = []:
	set(value):
		props = value
		queue_redraw()
var view_x := 0.0:
	set(value):
		if is_equal_approx(view_x, value):
			return
		view_x = value
		queue_redraw()
var bottom_y := DepthRules.FLOOR_FRONT_Y:
	set(value):
		if is_equal_approx(bottom_y, value):
			return
		bottom_y = value
		queue_redraw()


func _ready() -> void:
	z_index = Z
	z_as_relative = false


# x dessine d'un objet (premier plan : il passe plus vite)
func drawn_x(prop: Dictionary) -> float:
	return DepthRules.project(prop.x, view_x, DepthRules.FOREGROUND_PARALLAX)


func _draw() -> void:
	for prop in props:
		var base := Vector2(drawn_x(prop), bottom_y)
		if not DepthRules.on_screen(base.x - MAX_HALF_WIDTH, base.x + MAX_HALF_WIDTH, view_x):
			continue
		var top: float = bottom_y - prop.rise
		match prop.kind:
			"chair":
				_draw_chair(base, top)
			"plant":
				_draw_plant(base, top)
			"bin":
				_draw_bin(base, top)
			_:
				_draw_cooler(base, top)


func _draw_chair(base: Vector2, top: float) -> void:
	# Dossier de chaise de bureau, arrondi, avec sa couture
	var width := 60.0 * SIZE
	var back := Rect2(base.x - width / 2.0, top, width, base.y - top + 20)
	draw_rect(back, COLOR)
	draw_circle(Vector2(back.position.x + 14, top + 14), 14, COLOR)
	draw_circle(Vector2(back.end.x - 14, top + 14), 14, COLOR)
	draw_rect(Rect2(back.position.x + 14, top, width - 28, 14), COLOR)
	draw_line(Vector2(back.position.x + 12, top + 10), Vector2(back.end.x - 12, top + 10), EDGE, 2.0)


func _draw_plant(base: Vector2, top: float) -> void:
	# Feuilles en eventail qui depassent d'un pot cache sous l'ecran
	for i in 7:
		var angle := lerpf(-1.1, 1.1, i / 6.0)
		var tip := base + Vector2(sin(angle) * 46.0 * SIZE, -(base.y - top) * (1.0 - absf(angle) * 0.35))
		var side := Vector2(cos(angle), sin(angle)) * 7.0
		draw_colored_polygon(PackedVector2Array([base - side, tip, base + side]), LEAF)


func _draw_bin(base: Vector2, top: float) -> void:
	# Corbeille a papier : bord epais et un papier froisse qui depasse
	var width := 44.0 * SIZE
	draw_colored_polygon(PackedVector2Array([
		Vector2(base.x - width / 2.0, top + 6), Vector2(base.x + width / 2.0, top + 6),
		Vector2(base.x + width / 2.0 - 6, base.y + 10), Vector2(base.x - width / 2.0 + 6, base.y + 10)]), COLOR)
	draw_rect(Rect2(base.x - width / 2.0 - 3, top + 4, width + 6, 6), EDGE)
	draw_circle(Vector2(base.x + 6, top + 3), 8, COLOR)


func _draw_cooler(base: Vector2, top: float) -> void:
	# Haut d'une fontaine a eau : la bonbonne sur son socle
	var width := 46.0 * SIZE
	draw_rect(Rect2(base.x - width / 2.0, top + 14, width, base.y - top), COLOR)
	draw_circle(Vector2(base.x, top + 12), 16, COLOR)
	draw_rect(Rect2(base.x - 6, top - 2, 12, 8), EDGE)
