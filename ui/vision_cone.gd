@tool
class_name VisionCone
extends Node2D

# Cone de vision d'un manager (affichage seulement) : un triangle translucide qui part de ses yeux
# (apex) et couvre le sol regarde, de left_x a right_x a la hauteur floor_y (coordonnees locales).
# top_y coupe le haut du cone : seule la bande de top_y a floor_y est dessinee (le Boss dessine le
# haut de son regard derriere lui et le bas par-dessus la moquette du couloir 2) ; bottom_y coupe le
# bas (derriere la cloison basse, le cone du Boss s'arrete en haut de celle-ci et reprend devant).
# Les managers replacent leur cone a chaque image : il ne se redessine que si une valeur change.

@export var apex := Vector2(0, -150):
	set(value):
		if value == apex:
			return
		apex = value
		queue_redraw()
@export var left_x := -100.0:
	set(value):
		if value == left_x:
			return
		left_x = value
		queue_redraw()
@export var right_x := 100.0:
	set(value):
		if value == right_x:
			return
		right_x = value
		queue_redraw()
@export var floor_y := 32.0:
	set(value):
		if value == floor_y:
			return
		floor_y = value
		queue_redraw()
@export var top_y := -INF:
	set(value):
		if value == top_y:
			return
		top_y = value
		queue_redraw()
@export var bottom_y := INF:
	set(value):
		if value == bottom_y:
			return
		bottom_y = value
		queue_redraw()
# Second sol marque d'un lisere (le couloir 2 pour le Boss) : NAN pour aucun
@export var lane_line_y := NAN:
	set(value):
		if is_same(value, lane_line_y):
			return
		lane_line_y = value
		queue_redraw()
# Lisere plus franc au sol regarde (pas sur le haut du regard du Boss, qui s'arrete a ses pieds)
@export var floor_line := true:
	set(value):
		if value == floor_line:
			return
		floor_line = value
		queue_redraw()
@export var color := Color(0.9, 0.2, 0.2, 0.25):
	set(value):
		if value == color:
			return
		color = value
		queue_redraw()


static func polygon(eyes: Vector2, left: float, right: float, ground: float, cut := -INF, bottom := INF) -> PackedVector2Array:
	var low := minf(bottom, ground)
	var t_low := (low - eyes.y) / (ground - eyes.y)
	var low_left := eyes.lerp(Vector2(left, ground), t_low)
	var low_right := eyes.lerp(Vector2(right, ground), t_low)
	if cut <= eyes.y:
		return PackedVector2Array([eyes, low_right, low_left]) if low < ground 			else PackedVector2Array([eyes, Vector2(left, ground), Vector2(right, ground)])
	# Bande sous la coupe : les bords du triangle a la hauteur cut
	var t := (cut - eyes.y) / (ground - eyes.y)
	return PackedVector2Array([
		eyes.lerp(Vector2(left, ground), t), eyes.lerp(Vector2(right, ground), t), low_right, low_left])


func points() -> PackedVector2Array:
	return polygon(apex, left_x, right_x, floor_y, top_y, bottom_y)


# Bord du sol regarde, de left_x a right_x
func span() -> Vector2:
	return Vector2(left_x, right_x)


# Bords du lisere du second sol : la tranche du cone a cette hauteur
func lane_line_span() -> Vector2:
	return DepthRules.cone_span_at(apex, left_x, right_x, floor_y, lane_line_y)


func _draw() -> void:
	draw_colored_polygon(points(), color)
	if floor_line and bottom_y >= floor_y:
		draw_line(Vector2(left_x, floor_y), Vector2(right_x, floor_y), Color(color, minf(1.0, color.a * 3.0)), 3.0)
	if not is_nan(lane_line_y):
		var span := lane_line_span()
		draw_line(Vector2(span.x, lane_line_y), Vector2(span.y, lane_line_y), Color(color, minf(1.0, color.a * 3.0)), 3.0)
