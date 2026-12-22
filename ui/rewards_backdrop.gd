@tool
class_name RewardsBackdrop
extends Control

# Decor de l'ecran de la roue : l'open space le soir, en tons sombres pour que la roue ressorte.
# Plafond avec neons, mur, deux grandes fenetres sur la ville la nuit (immeubles aux fenetres
# allumees, lune), guirlande de fanions « EMPLOYEE OF / THE MONTH » de part et d'autre du titre,
# moquette, bureaux en silhouette avec l'ecran allume, une plante. Avec front, le noeud ne dessine que
# l'estrade posee devant le bas de la roue (elle cache la coupe).

const CEILING_HEIGHT := 34.0
const FLOOR_Y := 560.0
const WALL_TOP := Color(0.09, 0.1, 0.16, 1)
const WALL_BOTTOM := Color(0.15, 0.17, 0.25, 1)
const CEILING_COLOR := Color(0.06, 0.07, 0.1, 1)
const NEON_COLOR := Color(0.85, 0.94, 1, 1)
const SKY_TOP := Color(0.05, 0.07, 0.2, 1)
const SKY_BOTTOM := Color(0.3, 0.17, 0.36, 1)
const BUILDING_COLOR := Color(0.05, 0.06, 0.11, 1)
const LIT_WINDOW := Color(1, 0.84, 0.45, 0.85)
const FRAME_COLOR := Color(0.33, 0.35, 0.41, 1)
const CARPET_COLOR := Color(0.14, 0.15, 0.2, 1)
const SKIRTING_COLOR := Color(0.22, 0.24, 0.3, 1)
const SILHOUETTE := Color(0.05, 0.055, 0.08, 1)
const SCREEN_GLOW := Color(0.45, 0.72, 1, 0.75)
const FLAG_COLORS := [Color(0.86, 0.26, 0.3), Color(0.98, 0.8, 0.3), Color(0.3, 0.7, 0.72), Color(0.62, 0.45, 0.86)]
const FLAG_TEXT_COLOR := Color(0.12, 0.1, 0.12, 1)
const STRING_COLOR := Color(0.75, 0.72, 0.65, 0.8)
# Fenetres (rectangles en pixels du noeud a sa taille de reference 1152 x 648)
const WINDOWS := [Rect2(34, 236, 240, 270), Rect2(878, 236, 240, 270)]
# Fanions : deux guirlandes de chaque cote du titre
const GARLANDS := [["EMPLOYEE OF", Vector2(28, 40), Vector2(336, 44)], ["THE MONTH", Vector2(816, 44), Vector2(1124, 40)]]
const GARLAND_SAG := 22.0
const FLAG_SIZE := Vector2(24, 30)
# Estrade devant la roue
const PODIUM_TOP := 606.0
const PODIUM_INSET := 90.0
const PODIUM_WOOD := Color(0.24, 0.14, 0.09, 1)
const PODIUM_WOOD_DARK := Color(0.13, 0.07, 0.05, 1)
const PODIUM_TRIM := Color(0.86, 0.66, 0.22, 1)
const PODIUM_BULBS := 18

@export var front := false:
	set(value):
		front = value
		queue_redraw()


# Immeubles d'une fenetre de largeur width : [rectangle, graine] de gauche a droite, sans trou
static func skyline(width: float, height: float, seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var buildings := []
	var x := 0.0
	while x < width:
		var w := minf(rng.randf_range(26.0, 54.0), width - x)
		var h := rng.randf_range(height * 0.3, height * 0.75)
		buildings.append([Rect2(x, height - h, w, h), rng.randi()])
		x += w
	return buildings


# Points d'accroche des fanions le long d'une guirlande qui pend entre from et to
static func garland_points(from: Vector2, to: Vector2, sag: float, count: int) -> Array:
	var points := []
	for i in count:
		var k := (i + 0.5) / count
		points.append(from.lerp(to, k) + Vector2(0, sag * 4.0 * k * (1.0 - k)))
	return points


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var batch := PolygonBatch.new()
	if front:
		_add_podium(batch)
		batch.flush(self)
		return
	_add_wall(batch)
	for i in WINDOWS.size():
		_add_window(batch, WINDOWS[i], i)
	_add_floor(batch)
	_add_ceiling(batch)
	_add_desks(batch)
	batch.flush(self)
	for garland: Array in GARLANDS:
		_draw_garland(garland[0], garland[1], garland[2])


func _add_wall(batch: PolygonBatch) -> void:
	batch.add_tinted(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, FLOOR_Y), Vector2(0, FLOOR_Y)]),
		PackedColorArray([WALL_TOP, WALL_TOP, WALL_BOTTOM, WALL_BOTTOM]))


func _add_ceiling(batch: PolygonBatch) -> void:
	batch.add_rect(Rect2(0, 0, size.x, CEILING_HEIGHT), CEILING_COLOR)
	batch.add_line(Vector2(0, CEILING_HEIGHT), Vector2(size.x, CEILING_HEIGHT), Color(0, 0, 0, 0.5), 2.0)
	# Neons de part et d'autre, avec leur halo
	for x: float in [120.0, 930.0]:
		var tube := Rect2(x, CEILING_HEIGHT - 8.0, 100, 6)
		batch.add_rect(tube.grow(6.0), Color(NEON_COLOR, 0.08))
		batch.add_rect(tube.grow(3.0), Color(NEON_COLOR, 0.15))
		batch.add_rect(tube, NEON_COLOR)


func _add_window(batch: PolygonBatch, rect: Rect2, index: int) -> void:
	batch.add_rect(rect.grow(8.0), FRAME_COLOR.darkened(0.3))
	batch.add_tinted(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]),
		PackedColorArray([SKY_TOP, SKY_TOP, SKY_BOTTOM, SKY_BOTTOM]))
	if index == 0:
		batch.add_disc(rect.position + Vector2(58, 52), 16.0, Color(1, 0.96, 0.82, 0.95))
		batch.add_disc(rect.position + Vector2(52, 48), 15.0, Color(SKY_TOP, 0.9))
	# Etoiles
	var stars := RandomNumberGenerator.new()
	stars.seed = 7 + index
	for s in 14:
		batch.add_disc(rect.position + Vector2(stars.randf() * rect.size.x, stars.randf() * rect.size.y * 0.4), 1.0, Color(1, 1, 1, 0.6))
	for building: Array in skyline(rect.size.x, rect.size.y, 31 + index):
		var shape: Rect2 = building[0]
		shape.position += rect.position
		batch.add_rect(shape, BUILDING_COLOR)
		var lights := RandomNumberGenerator.new()
		lights.seed = building[1]
		var y := shape.position.y + 8.0
		while y < shape.end.y - 10.0:
			var x := shape.position.x + 5.0
			while x < shape.end.x - 7.0:
				if lights.randf() < 0.3:
					batch.add_rect(Rect2(x, y, 4, 5), LIT_WINDOW)
				x += 9.0
			y += 12.0
	# Montants et traverse
	batch.add_frame(rect, FRAME_COLOR, 6.0)
	batch.add_line(Vector2(rect.get_center().x, rect.position.y), Vector2(rect.get_center().x, rect.end.y), FRAME_COLOR, 5.0)
	batch.add_line(Vector2(rect.position.x, rect.position.y + rect.size.y * 0.38), Vector2(rect.end.x, rect.position.y + rect.size.y * 0.38), FRAME_COLOR, 4.0)
	batch.add_rect(Rect2(rect.position.x - 12, rect.end.y + 4, rect.size.x + 24, 8), FRAME_COLOR)


func _add_floor(batch: PolygonBatch) -> void:
	batch.add_rect(Rect2(0, FLOOR_Y, size.x, size.y - FLOOR_Y), CARPET_COLOR)
	batch.add_rect(Rect2(0, FLOOR_Y - 8.0, size.x, 8.0), SKIRTING_COLOR)
	# Lés de moquette qui fuient vers le centre
	var middle := size.x / 2.0
	for k in range(-8, 9):
		var top := middle + k * 80.0
		batch.add_line(Vector2(top, FLOOR_Y), Vector2(middle + k * 160.0, size.y), Color(0, 0, 0, 0.18), 1.0)


# Bureaux en silhouette aux deux bords, ecran allume, et une plante
func _add_desks(batch: PolygonBatch) -> void:
	for side in [-1, 1]:
		var x := 0.0 if side < 0 else size.x - 150.0
		var desk := Rect2(x, FLOOR_Y - 46.0, 150, 14)
		batch.add_rect(desk, SILHOUETTE)
		batch.add_rect(Rect2(x + (10.0 if side < 0 else 120.0), desk.end.y, 14, size.y - desk.end.y), SILHOUETTE)
		var screen := Rect2(x + (40.0 if side < 0 else 50.0), FLOOR_Y - 110.0, 64, 42)
		batch.add_rect(screen.grow(10.0), Color(SCREEN_GLOW, 0.06))
		batch.add_rect(screen.grow(2.0), SILHOUETTE)
		batch.add_rect(screen, Color(SCREEN_GLOW, 0.45))
		batch.add_rect(Rect2(screen.get_center().x - 4.0, screen.end.y, 8, 22), SILHOUETTE)
	# Plante sous la fenetre de droite
	var pot := Vector2(size.x - 196.0, FLOOR_Y - 4.0)
	batch.add_rect(Rect2(pot.x - 16, pot.y - 30, 32, 30), SILHOUETTE)
	for leaf in 7:
		var a := -PI / 2.0 + (leaf - 3) * 0.32
		var tip := pot + Vector2(0, -30) + Vector2.from_angle(a) * 52.0
		batch.add_line(pot + Vector2(0, -30), tip, SILHOUETTE, 7.0)
		batch.add_disc(tip, 6.0, SILHOUETTE)


func _draw_garland(text: String, from: Vector2, to: Vector2) -> void:
	var points := garland_points(from, to, GARLAND_SAG, text.length())
	var curve := PackedVector2Array()
	for s in 21:
		var k := s / 20.0
		curve.append(from.lerp(to, k) + Vector2(0, GARLAND_SAG * 4.0 * k * (1.0 - k)))
	draw_polyline(curve, STRING_COLOR, 1.5, true)
	# Tous les fanions, puis toutes les lettres : deux dessins au lieu de deux par fanion
	var flags := PolygonBatch.new()
	for i in text.length():
		if text[i] != " ":
			var at: Vector2 = points[i]
			flags.add(PackedVector2Array([at + Vector2(-FLAG_SIZE.x / 2.0, 0), at + Vector2(FLAG_SIZE.x / 2.0, 0),
				at + Vector2(0, FLAG_SIZE.y)]), FLAG_COLORS[i % FLAG_COLORS.size()])
	flags.flush(self)
	var font := get_theme_font("font", "Label")
	for i in text.length():
		if text[i] == " ":
			continue
		var at: Vector2 = points[i]
		var letter_width := font.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(font, at + Vector2(-letter_width / 2.0, 14), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, FLAG_TEXT_COLOR)


# Estrade : un plateau de bois au liseré dore, avec une rangee d'ampoules
func _add_podium(batch: PolygonBatch) -> void:
	var left := PODIUM_INSET
	var right := size.x - PODIUM_INSET
	var top := PODIUM_TOP
	batch.add_tinted(PackedVector2Array([Vector2(left, top), Vector2(right, top), Vector2(right + 30.0, size.y), Vector2(left - 30.0, size.y)]),
		PackedColorArray([PODIUM_WOOD, PODIUM_WOOD, PODIUM_WOOD_DARK, PODIUM_WOOD_DARK]))
	batch.add_line(Vector2(left, top), Vector2(right, top), PODIUM_TRIM, 4.0)
	batch.add_line(Vector2(left, top + 3.0), Vector2(right, top + 3.0), PODIUM_TRIM.darkened(0.4), 1.0)
	for i in PODIUM_BULBS:
		var at := Vector2(lerpf(left + 24.0, right - 24.0, float(i) / (PODIUM_BULBS - 1)), top + 22.0)
		batch.add_disc(at, 5.0, Color(1, 0.95, 0.7, 0.25))
		batch.add_disc(at, 2.6, Color(1, 0.95, 0.75, 1))
