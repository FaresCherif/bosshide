@tool
class_name ContactShadow
extends Node2D

# Ombre douce posee au sol sous un personnage ou un meuble (affichage seulement) : une ellipse
# aplatie, plus sombre au centre, centree sur la position du noeud (les pieds).

const COLOR := Color(0.02, 0.02, 0.05, 1)
const LAYERS := 4
const POINTS := 24

@export var size := Vector2(40, 9):
	set(value):
		size = value
		queue_redraw()
@export_range(0.0, 1.0) var strength := 0.45:
	set(value):
		strength = value
		queue_redraw()


# Ajoute une ombre sous un dessin (personnage ou meuble), aux pieds feet (coordonnees du dessin),
# dessinee derriere lui : elle suit son echelle, sa teinte et son decalage de parallaxe
static func attach(visual: CanvasItem, feet: Vector2, world_width: float) -> ContactShadow:
	var shadow := ContactShadow.new()
	shadow.name = "Ombre"
	shadow.position = feet
	var visual_scale := (visual as Node2D).scale.x if visual is Node2D else (visual as Control).scale.x
	shadow.size = DepthRules.shadow_size(world_width, 1.0) / maxf(visual_scale, 0.01)
	shadow.show_behind_parent = true
	visual.add_child(shadow)
	visual.move_child(shadow, 0)
	return shadow


# Contour d'une ellipse de cette taille, centree sur l'origine
static func ellipse(ellipse_size: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in POINTS:
		var angle := TAU * i / POINTS
		points.append(Vector2(cos(angle) * ellipse_size.x, sin(angle) * ellipse_size.y) / 2.0)
	return points


func _draw() -> void:
	# Des ellipses de plus en plus petites : le bord est flou, le centre plus sombre
	var batch := PolygonBatch.new()
	for i in LAYERS:
		var shrink := 1.0 - float(i) / LAYERS * 0.6
		var color := COLOR
		color.a = strength / LAYERS
		batch.add_ellipse(Vector2.ZERO, size * shrink, color)
	batch.flush(self)
