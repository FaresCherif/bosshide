@tool
class_name Corridor2Visual
extends Control

# Couloir 2 (affichage seulement). Deux calques du meme dessin :
# - FLOOR, derriere le joueur du couloir 2 : sa moquette d'un mur a l'autre (on la voit au-dessus
#   de la cloison et dans les ouvertures) ;
# - PARTITION, devant lui : la cloison basse de bureau (tissu gris-bleu, liseré alu), coupee aux
#   ouvertures et aux portes (cuts), transparente et floue quand le joueur est dans le couloir 2.
# Les murs (du batiment, des portes, du couloir 2) sont dessines par DepthWalls.
# Coordonnees locales : x de 0 a length, sol du couloir 1 a y = 32 (FLOOR_Y).
# Profondeur : view_x (le x du joueur, en local) est le point vers lequel fuient les les de la
# moquette ; le fond defile moins vite (DepthRules), la cloison montre sa tranche et ses chants.

enum Part { FLOOR, PARTITION }

const FLOOR_Y := 32.0
const PARTITION_TOP := -44.0
# Ligne des pieds du joueur du couloir 2, et haut de sa moquette (contre le mur du fond)
const LANE_2_FLOOR_Y := LaneRules.LANE_2_Y + 32.0
const FLOOR_TOP := LaneRules.LANE_2_FLOOR_TOP
const FABRIC := Color(0.33, 0.38, 0.46, 1)
const FABRIC_DARK := Color(0.27, 0.31, 0.38, 1)
const RAIL := Color(0.7, 0.72, 0.75, 1)
const CARPET := Color(0.17, 0.19, 0.24, 1)
const MARKING := Color(0.85, 0.75, 0.3, 0.8)
const INK := Color(0.12, 0.12, 0.14, 1)
const POST_SPACING := 120.0
# Les de la moquette, halos des neons au sol, bandes plus sombres vers le fond
const SEAM_SPACING := 48.0
const SEAM := Color(0.24, 0.26, 0.32, 1)
const LIGHT_SPACING := 240.0
const LIGHT := Color(0.75, 0.8, 0.95, 0.022)
const LIGHT_SIZE := Vector2(170, 24)
const LIGHT_LAYERS := 8
const DEPTH_BANDS := 6
const FAR_DARKEN := 0.35
const PARTITION_EDGE := Color(0.22, 0.25, 0.31, 1)

@export var part := Part.PARTITION:
	set(value):
		part = value
		queue_redraw()
@export var length := 600.0:
	set(value):
		length = value
		queue_redraw()
# Milieux des ouvertures, en x local
@export var passages := PackedFloat32Array():
	set(value):
		passages = value
		queue_redraw()
# Passages des portes (debut et fin en x local) : la cloison s'y arrete
@export var cuts: Array[Vector2] = []:
	set(value):
		cuts = value
		queue_redraw()
# Centre de l'ecran en x local : point de fuite des les
@export var view_x := 300.0:
	set(value):
		if is_equal_approx(view_x, value):
			return
		view_x = value
		queue_redraw()


# Morceaux de cloison entre les ouvertures et les passages des portes (gaps), en x local
static func partition_spans(total: float, openings: PackedFloat32Array, gaps: Array[Vector2] = []) -> Array[Vector2]:
	var holes: Array[Vector2] = gaps.duplicate()
	for middle: float in openings:
		holes.append(Vector2(middle - LaneRules.PASSAGE_WIDTH / 2.0, middle + LaneRules.PASSAGE_WIDTH / 2.0))
	holes.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var spans: Array[Vector2] = []
	var start := 0.0
	for hole: Vector2 in holes:
		if hole.x > start:
			spans.append(Vector2(start, minf(hole.x, total)))
		start = maxf(start, hole.y)
	if start < total:
		spans.append(Vector2(start, total))
	return spans


func _draw() -> void:
	if part == Part.FLOOR:
		_draw_floor()
	else:
		_draw_partition()


# x dessine d'un point du sol en x local, a la hauteur y (plus loin = defile moins vite)
func _at(x: float, y: float) -> Vector2:
	return Vector2(DepthRules.project(x, view_x, DepthRules.parallax_at_y(y)), y)


# Bande de moquette de y0 (loin) a y1 (pres), d'un bout a l'autre du couloir
func _band(y0: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([_at(0, y0), _at(length, y0), _at(length, y1), _at(0, y1)])


func _draw_floor() -> void:
	# Moquette du couloir 2, du mur du fond jusqu'au couloir 1, plus sombre au fond
	var batch := PolygonBatch.new()
	batch.add(_band(FLOOR_TOP, FLOOR_Y), CARPET)
	var far_end := PARTITION_TOP
	for i in DEPTH_BANDS:
		var y0 := lerpf(FLOOR_TOP, far_end, float(i) / DEPTH_BANDS)
		var y1 := lerpf(FLOOR_TOP, far_end, float(i + 1) / DEPTH_BANDS)
		var shade := Color(0, 0, 0, FAR_DARKEN * (1.0 - float(i) / DEPTH_BANDS))
		batch.add(_band(y0, y1), shade)
	batch.flush(self)
	# Les qui fuient vers le joueur
	var x := SEAM_SPACING / 2.0
	while x < length:
		var seam := DepthRules.seam(x, view_x, FLOOR_TOP, FLOOR_Y)
		if DepthRules.on_screen(minf(seam[0].x, seam[1].x), maxf(seam[0].x, seam[1].x), view_x):
			draw_line(seam[0], seam[1], SEAM, 1.0)
		x += SEAM_SPACING
	# Halos des neons au sol, sur le chemin du couloir 2
	x = LIGHT_SPACING / 2.0
	while x < length:
		var center := _at(x, LANE_2_FLOOR_Y)
		if DepthRules.on_screen(center.x - LIGHT_SIZE.x / 2.0, center.x + LIGHT_SIZE.x / 2.0, view_x):
			for k in LIGHT_LAYERS:
				batch.add_ellipse(center, LIGHT_SIZE * (1.0 - float(k) / LIGHT_LAYERS), LIGHT)
		x += LIGHT_SPACING
	batch.flush(self)
	# Plinthe au pied du mur du fond
	draw_line(_at(0, FLOOR_TOP - 2), _at(length, FLOOR_TOP - 2), INK.lightened(0.15), 4.0)
	for middle: float in passages:
		# Fleche peinte au sol dans l'ouverture : on peut passer d'un couloir a l'autre ici
		var top := PARTITION_TOP + 6.0
		draw_line(_at(middle, top + 4), _at(middle, FLOOR_Y - 6), MARKING, 2.0)
		_draw_arrow_head(_at(middle, top + 2), -1.0, DepthRules.parallax_at_y(top))
		_draw_arrow_head(_at(middle, FLOOR_Y - 4), 1.0, 1.0)


# Pointe de fleche : vers le haut (direction -1) ou vers le bas (1), plus petite au loin
func _draw_arrow_head(tip: Vector2, direction: float, factor: float) -> void:
	var half := 6.0 * factor
	var back := tip.y - direction * 8.0 * factor
	draw_colored_polygon(PackedVector2Array([tip, Vector2(tip.x - half, back), Vector2(tip.x + half, back)]), MARKING)


func _draw_partition() -> void:
	var height := FLOOR_Y - PARTITION_TOP
	var spans := partition_spans(length, passages, cuts)
	var batch := PolygonBatch.new()
	for span: Vector2 in spans:
		# Tranche du haut, vue d'au-dessus, et chants dans les ouvertures (du cote oppose au joueur)
		batch.add(DepthRules.partition_top_face(span.x, span.y, view_x, PARTITION_TOP), RAIL.darkened(0.1))
		if span.y < length:
			_add_reveal(batch, DepthRules.opening_reveal(span.y, true, view_x, PARTITION_TOP, FLOOR_Y))
		if span.x > 0.0:
			_add_reveal(batch, DepthRules.opening_reveal(span.x, false, view_x, PARTITION_TOP, FLOOR_Y))
	for span: Vector2 in spans:
		var width := span.y - span.x
		batch.add_rect(Rect2(span.x, PARTITION_TOP, width, height), FABRIC)
		# Tissu plus sombre en bas, montants reguliers, liseré alu en haut et aux bords
		batch.add_rect(Rect2(span.x, FLOOR_Y - 10, width, 10), FABRIC_DARK)
		var post := span.x + POST_SPACING
		while post < span.y - 10.0:
			batch.add_rect(Rect2(post - 1.5, PARTITION_TOP, 3, height), RAIL.darkened(0.3))
			post += POST_SPACING
		batch.add_rect(Rect2(span.x, PARTITION_TOP, width, 5), RAIL)
		batch.add_rect(Rect2(span.x, PARTITION_TOP, 4, height), RAIL.darkened(0.15))
		batch.add_rect(Rect2(span.y - 4, PARTITION_TOP, 4, height), RAIL.darkened(0.15))
	batch.flush(self)


func _add_reveal(batch: PolygonBatch, points: PackedVector2Array) -> void:
	if points.size() == 4:
		batch.add(points, PARTITION_EDGE)
