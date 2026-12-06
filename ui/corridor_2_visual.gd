@tool
class_name Corridor2Visual
extends Control

# Couloir 2 (affichage seulement). Deux calques du meme dessin :
# - FLOOR, derriere le joueur du couloir 2 : moquette vue dans les ouvertures et cartons qui ferment les bouts ;
# - PARTITION, devant lui : la cloison basse de bureau (tissu gris-bleu, liseré alu), coupee aux
#   ouvertures, transparente quand le joueur est dans le couloir 2.
# Coordonnees locales : x de 0 a length, sol du couloir 1 a y = 32 (FLOOR_Y).

enum Part { FLOOR, PARTITION }

const FLOOR_Y := 32.0
const PARTITION_TOP := -44.0
const LANE_2_FLOOR_Y := -24.0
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


func _draw_floor() -> void:
	# Moquette du couloir 2, qui descend vers le couloir 1 dans chaque ouverture
	for middle: float in passages:
		var left := middle - LaneRules.PASSAGE_WIDTH / 2.0
		var right := middle + LaneRules.PASSAGE_WIDTH / 2.0
		draw_rect(Rect2(left, LANE_2_FLOOR_Y - 6.0, right - left, FLOOR_Y - LANE_2_FLOOR_Y + 6.0), CARPET)
		# Fleche peinte au sol : on peut passer ici
		var x := middle
		var color := MARKING
		draw_line(Vector2(x, LANE_2_FLOOR_Y + 4), Vector2(x, FLOOR_Y - 6), color, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 6, LANE_2_FLOOR_Y + 10), Vector2(x + 6, LANE_2_FLOOR_Y + 10), Vector2(x, LANE_2_FLOOR_Y + 2)]), color)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 6, FLOOR_Y - 12), Vector2(x + 6, FLOOR_Y - 12), Vector2(x, FLOOR_Y - 4)]), color)
	# Cartons empiles aux deux bouts : le couloir s'arrete la
	for x: float in [0.0, length - BOX_SIZE.x]:
		_draw_box(Vector2(x, LANE_2_FLOOR_Y - BOX_SIZE.y))
		_draw_box(Vector2(x + 4, LANE_2_FLOOR_Y - BOX_SIZE.y * 2))


func _draw_box(top_left: Vector2) -> void:
	var box := Rect2(top_left, BOX_SIZE)
	draw_rect(box, CARDBOARD)
	draw_rect(Rect2(top_left, Vector2(BOX_SIZE.x, 5)), CARDBOARD_DARK)
	draw_line(Vector2(box.get_center().x, top_left.y), Vector2(box.get_center().x, top_left.y + 10), CARDBOARD_DARK, 2.0)
	draw_rect(box, INK, false, 1.0)


func _draw_partition() -> void:
	var height := FLOOR_Y - PARTITION_TOP
	for span: Vector2 in partition_spans(length, passages):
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
