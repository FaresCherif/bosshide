class_name PolygonBatch
extends RefCounted

# Regroupe des polygones convexes en un seul dessin. draw_colored_polygon fait un dessin par forme, ce
# qui faisait ramer la version Web : le navigateur relaie chaque dessin un par un a la carte
# graphique. L'ordre d'ajout est l'ordre de dessin, la transparence se cumule donc comme avant.
# Un lot garde d'une image a l'autre (lumieres animees) ne recalcule pas ses triangles tant que les
# memes formes s'y ajoutent dans le meme ordre.

# Appliquee aux formes ajoutees ensuite (comme draw_set_transform)
var transform := Transform2D.IDENTITY
var points := PackedVector2Array()
var colors := PackedColorArray()
# Trois indices par triangle, en eventail depuis le premier point de chaque forme
var indices: PackedInt32Array:
	get:
		if _sizes != _indexed_sizes:
			_indices = _fans(_sizes)
			_indexed_sizes = _sizes.duplicate()
		return _indices

# Nombre de points de chaque forme, et celui des formes dont _indices donne les triangles
var _sizes := PackedInt32Array()
var _indexed_sizes := PackedInt32Array()
var _indices := PackedInt32Array()

static var _unit_circles := {}


static func _fans(sizes: PackedInt32Array) -> PackedInt32Array:
	var fans := PackedInt32Array()
	var first := 0
	for count in sizes:
		for i in range(1, count - 1):
			fans.append(first)
			fans.append(first + i)
			fans.append(first + i + 1)
		first += count
	return fans


static func unit_circle(segments: int) -> PackedVector2Array:
	if not _unit_circles.has(segments):
		var circle := PackedVector2Array()
		for i in segments:
			circle.append(Vector2.from_angle(TAU * i / segments))
		_unit_circles[segments] = circle
	return _unit_circles[segments]


func add(polygon: PackedVector2Array, color: Color) -> void:
	var tints := PackedColorArray()
	tints.resize(polygon.size())
	tints.fill(color)
	add_tinted(polygon, tints)


# Une couleur par point (degrade)
func add_tinted(polygon: PackedVector2Array, tints: PackedColorArray) -> void:
	points.append_array(transform * polygon)
	colors.append_array(tints)
	_sizes.append(polygon.size())


func add_rect(rect: Rect2, color: Color) -> void:
	add(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]), color)


# Cadre d'epaisseur width, a cheval sur le bord du rectangle
func add_frame(rect: Rect2, color: Color, width: float) -> void:
	var outer := rect.grow(width / 2.0)
	add_rect(Rect2(outer.position, Vector2(outer.size.x, width)), color)
	add_rect(Rect2(outer.position.x, outer.end.y - width, outer.size.x, width), color)
	add_rect(Rect2(outer.position.x, outer.position.y + width, width, outer.size.y - 2.0 * width), color)
	add_rect(Rect2(outer.end.x - width, outer.position.y + width, width, outer.size.y - 2.0 * width), color)


func add_line(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	var side := (to - from).normalized().orthogonal() * width / 2.0
	add(PackedVector2Array([from + side, to + side, to - side, from - side]), color)


func add_disc(center: Vector2, radius: float, color: Color, segments := 64) -> void:
	add(Transform2D(Vector2(radius, 0), Vector2(0, radius), center) * unit_circle(segments), color)


# Arc d'epaisseur width, de l'angle from a l'angle to, en steps morceaux
func add_arc(center: Vector2, radius: float, from: float, to: float, steps: int, color: Color, width: float) -> void:
	var inner := radius - width / 2.0
	var outer := radius + width / 2.0
	var before := Vector2.from_angle(from)
	for s in steps:
		var after := Vector2.from_angle(lerpf(from, to, float(s + 1) / steps))
		add(PackedVector2Array([center + before * outer, center + after * outer, center + after * inner, center + before * inner]), color)
		before = after


# Halo ou ombre douce : des ellipses de plus en plus petites, l'une sur l'autre
func add_ellipse(center: Vector2, size: Vector2, color: Color) -> void:
	add(Transform2D(0.0, center) * ContactShadow.ellipse(size), color)


# A appeler dans _draw : dessine tout d'un coup et vide le lot, pret pour les formes suivantes
func flush(item: CanvasItem) -> void:
	if not _sizes.is_empty():
		RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), indices, points, colors)
	points.clear()
	colors.clear()
	_sizes.clear()
	transform = Transform2D.IDENTITY
