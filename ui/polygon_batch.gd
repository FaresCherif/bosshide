class_name PolygonBatch
extends RefCounted

# Regroupe des polygones convexes en un seul dessin. draw_colored_polygon fait un dessin par forme, ce
# qui faisait ramer la version Web : le navigateur relaie chaque dessin un par un a la carte
# graphique. L'ordre d'ajout est l'ordre de dessin, la transparence se cumule donc comme avant.

var points := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()


func add(polygon: PackedVector2Array, color: Color) -> void:
	var first := points.size()
	points.append_array(polygon)
	for i in polygon.size():
		colors.append(color)
	# Eventail depuis le premier point
	for i in range(1, polygon.size() - 1):
		indices.append_array([first, first + i, first + i + 1])


func add_rect(rect: Rect2, color: Color) -> void:
	add(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]), color)


# Halo ou ombre douce : des ellipses de plus en plus petites, l'une sur l'autre
func add_ellipse(center: Vector2, size: Vector2, color: Color) -> void:
	var ellipse := ContactShadow.ellipse(size)
	for i in ellipse.size():
		ellipse[i] += center
	add(ellipse, color)


# A appeler dans _draw : dessine tout d'un coup et vide le lot, pret pour les formes suivantes
func flush(item: CanvasItem) -> void:
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), indices, points, colors)
	points.clear()
	colors.clear()
	indices.clear()
