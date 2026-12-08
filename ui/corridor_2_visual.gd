@tool
class_name Corridor2Visual
extends Control

# Couloir 2 (affichage seulement). Deux calques du meme dessin :
# - FLOOR, derriere le joueur du couloir 2 : sa moquette sur toute la longueur (on la voit au-dessus
#   de la cloison et dans les ouvertures) et les cartons qui ferment les bouts ;
# - PARTITION, devant lui : la cloison basse de bureau (tissu gris-bleu, liseré alu), coupee aux
#   ouvertures, transparente quand le joueur est dans le couloir 2.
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
const CARDBOARD := Color(0.6, 0.45, 0.28, 1)
const CARDBOARD_DARK := Color(0.45, 0.33, 0.2, 1)
const INK := Color(0.12, 0.12, 0.14, 1)
const POST_SPACING := 120.0
const BOX_SIZE := Vector2(34, 26)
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
# x du joueur en local : point de fuite des les, et aucun decalage la ou il est
@export var view_x := 300.0:
	set(value):
		if is_equal_approx(view_x, value):
			return
		view_x = value
		queue_redraw()


# Morceaux de cloison entre les ouvertures, en x local
static func partition_spans(total: float, openings: PackedFloat32Array) -> Array[Vector2]:
	var spans: Array[Vector2] = []
	var sorted := Array(openings)
	sorted.sort()
	var start := 0.0
	for middle: float in sorted:
		var gap_start := middle - LaneRules.PASSAGE_WIDTH / 2.0
		if gap_start > start:
			spans.append(Vector2(start, gap_start))
		start = maxf(start, middle + LaneRules.PASSAGE_WIDTH / 2.0)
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
	draw_colored_polygon(_band(FLOOR_TOP, FLOOR_Y), CARPET)
	var far_end := PARTITION_TOP
	for i in DEPTH_BANDS:
		var y0 := lerpf(FLOOR_TOP, far_end, float(i) / DEPTH_BANDS)
		var y1 := lerpf(FLOOR_TOP, far_end, float(i + 1) / DEPTH_BANDS)
		var shade := Color(0, 0, 0, FAR_DARKEN * (1.0 - float(i) / DEPTH_BANDS))
		draw_colored_polygon(_band(y0, y1), shade)
	# Les qui fuient vers le joueur
	var x := SEAM_SPACING / 2.0
	while x < length:
		var seam := DepthRules.seam(x, view_x, FLOOR_TOP, FLOOR_Y)
		draw_line(seam[0], seam[1], SEAM, 1.0)
		x += SEAM_SPACING
	# Halos des neons au sol, sur le chemin du couloir 2
	x = LIGHT_SPACING / 2.0
	while x < length:
		var center := _at(x, LANE_2_FLOOR_Y)
		for k in LIGHT_LAYERS:
			draw_colored_polygon(_ellipse_at(center, LIGHT_SIZE * (1.0 - float(k) / LIGHT_LAYERS)), LIGHT)
		x += LIGHT_SPACING
	# Plinthe au pied du mur du fond
	draw_line(_at(0, FLOOR_TOP - 2), _at(length, FLOOR_TOP - 2), INK.lightened(0.15), 4.0)
	for middle: float in passages:
		# Fleche peinte au sol dans l'ouverture : on peut passer d'un couloir a l'autre ici
		var top := PARTITION_TOP + 6.0
		draw_line(_at(middle, top + 4), _at(middle, FLOOR_Y - 6), MARKING, 2.0)
		_draw_arrow_head(_at(middle, top + 2), -1.0, DepthRules.parallax_at_y(top))
		_draw_arrow_head(_at(middle, FLOOR_Y - 4), 1.0, 1.0)
	# Cartons empiles aux deux bouts : le couloir s'arrete la (a l'echelle du couloir 2)
	var box := BOX_SIZE * LaneRules.LANE_2_SCALE
	for end_x: float in [0.0, length - box.x]:
		var foot := _at(end_x, LANE_2_FLOOR_Y)
		_draw_box(Vector2(foot.x, LANE_2_FLOOR_Y - box.y), box)
		_draw_box(Vector2(foot.x + 3, LANE_2_FLOOR_Y - box.y * 2), box)


func _ellipse_at(center: Vector2, ellipse_size: Vector2) -> PackedVector2Array:
	var points := ContactShadow.ellipse(ellipse_size)
	for i in points.size():
		points[i] += center
	return points


# Pointe de fleche : vers le haut (direction -1) ou vers le bas (1), plus petite au loin
func _draw_arrow_head(tip: Vector2, direction: float, factor: float) -> void:
	var half := 6.0 * factor
	var back := tip.y - direction * 8.0 * factor
	draw_colored_polygon(PackedVector2Array([tip, Vector2(tip.x - half, back), Vector2(tip.x + half, back)]), MARKING)


func _draw_box(top_left: Vector2, box_size: Vector2) -> void:
	var box := Rect2(top_left, box_size)
	draw_rect(box, CARDBOARD)
	draw_rect(Rect2(top_left, Vector2(box_size.x, 4)), CARDBOARD_DARK)
	draw_line(Vector2(box.get_center().x, top_left.y), Vector2(box.get_center().x, top_left.y + 8), CARDBOARD_DARK, 2.0)
	draw_rect(box, INK, false, 1.0)


func _draw_partition() -> void:
	var height := FLOOR_Y - PARTITION_TOP
	var spans := partition_spans(length, passages)
	for span: Vector2 in spans:
		# Tranche du haut, vue d'au-dessus, et chants dans les ouvertures (du cote oppose au joueur)
		draw_colored_polygon(DepthRules.partition_top_face(span.x, span.y, view_x, PARTITION_TOP), RAIL.darkened(0.1))
		if span.y < length:
			_draw_reveal(DepthRules.opening_reveal(span.y, true, view_x, PARTITION_TOP, FLOOR_Y))
		if span.x > 0.0:
			_draw_reveal(DepthRules.opening_reveal(span.x, false, view_x, PARTITION_TOP, FLOOR_Y))
	for span: Vector2 in spans:
		var width := span.y - span.x
		draw_rect(Rect2(span.x, PARTITION_TOP, width, height), FABRIC)
		# Tissu plus sombre en bas, montants reguliers, liseré alu en haut et aux bords
		draw_rect(Rect2(span.x, FLOOR_Y - 10, width, 10), FABRIC_DARK)
		var post := span.x + POST_SPACING
		while post < span.y - 10.0:
			draw_rect(Rect2(post - 1.5, PARTITION_TOP, 3, height), RAIL.darkened(0.3))
			post += POST_SPACING
		draw_rect(Rect2(span.x, PARTITION_TOP, width, 5), RAIL)
		draw_rect(Rect2(span.x, PARTITION_TOP, 4, height), RAIL.darkened(0.15))
		draw_rect(Rect2(span.y - 4, PARTITION_TOP, 4, height), RAIL.darkened(0.15))


func _draw_reveal(points: PackedVector2Array) -> void:
	if points.size() == 4:
		draw_colored_polygon(points, PARTITION_EDGE)
