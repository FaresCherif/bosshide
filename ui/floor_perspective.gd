class_name FloorPerspective
extends Node2D

# Sol du couloir 1 en perspective (affichage seulement), pose par le niveau sur son Sol : les les de
# la moquette s'ecartent vers le bas de l'ecran en fuyant vers le joueur (view_x), une bande plus
# claire la ou marchent les pieds, et les halos des neons du plafond.

const SEAM_SPACING := 48.0
const SEAM := Color(0.42, 0.42, 0.48, 1)
const FEET_LIGHT := Color(1, 1, 1, 0.06)
const FRONT_SHADE := Color(0, 0, 0, 0.18)
const LIGHT_SPACING := 300.0
const LIGHT := Color(1, 1, 0.95, 0.02)
const LIGHT_SIZE := Vector2(220, 16)
const LIGHT_LAYERS := 8

# Sol du niveau (rectangle du ColorRect Sol)
var floor_rect := Rect2(-600, 32, 1200, 40):
	set(value):
		floor_rect = value
		queue_redraw()
# x du joueur : la ou les les sont verticales
var view_x := 0.0:
	set(value):
		if is_equal_approx(view_x, value):
			return
		view_x = value
		queue_redraw()


func _draw() -> void:
	var top := floor_rect.position.y
	var bottom := floor_rect.end.y
	# Plus sombre vers l'avant (le bas de l'ecran), plus clair sur la ligne des pieds
	draw_rect(Rect2(floor_rect.position.x, top, floor_rect.size.x, 4), FEET_LIGHT)
	draw_rect(Rect2(floor_rect.position.x, bottom - 12, floor_rect.size.x, 12), FRONT_SHADE)
	var x := floor_rect.position.x + SEAM_SPACING / 2.0
	while x < floor_rect.end.x:
		var seam := DepthRules.seam(x, view_x, top, bottom)
		if DepthRules.on_screen(minf(seam[0].x, seam[1].x), maxf(seam[0].x, seam[1].x), view_x):
			draw_line(seam[0], seam[1], SEAM, 1.0)
		x += SEAM_SPACING
	var lights := PolygonBatch.new()
	x = floor_rect.position.x + LIGHT_SPACING / 2.0
	while x < floor_rect.end.x:
		var center := Vector2(DepthRules.project(x, view_x, DepthRules.parallax_at_y(top + 10)), top + 10)
		if DepthRules.on_screen(center.x - LIGHT_SIZE.x / 2.0, center.x + LIGHT_SIZE.x / 2.0, view_x):
			for k in LIGHT_LAYERS:
				lights.add_ellipse(center, LIGHT_SIZE * (1.0 - float(k) / LIGHT_LAYERS), LIGHT)
		x += LIGHT_SPACING
	lights.flush(self)
