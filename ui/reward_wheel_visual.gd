@tool
class_name RewardWheelVisual
extends Control

# Roue des recompenses dessinee : cases colorees avec leur nom, picots sur le bord, moyeu « HR »
# et aiguille fixe en haut qui bascule quand un picot la touche (affichage seulement).
# La case i commence a l'aiguille et suit le sens horaire, decalee de angle (voir RewardWheel.segment_at).

const OUTFIT_COLORS := [
	Color(1, 0.86, 0.35, 1),
	Color(0.47, 0.68, 0.92, 1),
	Color(0.56, 0.84, 0.62, 1),
	Color(0.97, 0.6, 0.52, 1),
	Color(0.75, 0.64, 0.92, 1),
]
const JOKE_COLOR := Color(0.74, 0.74, 0.72, 1)
const LIGHTEN_TWIN := 0.35
# Chaque blague a sa couleur, pour qu'elles se distinguent quand elles finissent cote a cote
const JOKE_COLORS := {"email": Color(0.74, 0.74, 0.72, 1), "pizza": Color(0.86, 0.71, 0.5, 1)}
const TEXT_COLOR := Color(0.15, 0.14, 0.13, 1)
const RIM_COLOR := Color(0.36, 0.22, 0.13, 1)
const PEG_COLOR := Color(0.96, 0.82, 0.38, 1)
const POINTER_COLOR := Color(0.84, 0.15, 0.22, 1)
const RIM_WIDTH := 12.0
const MAX_FONT_SIZE := 17
const MIN_FONT_SIZE := 10
# Bascule de l'aiguille quand un picot la pousse, puis retour en FLAP_DECAY par seconde
const FLAP_ANGLE := 0.45
const FLAP_DECAY := 6.0

@export var segments: Array = []:
	set(value):
		segments = value
		queue_redraw()
@export var angle := 0.0:
	set(value):
		angle = value
		queue_redraw()

# Case gagnee qui se referme (voir start_collapse) : son poids passe de 1 a 0
@export var collapse := 1.0:
	set(value):
		collapse = value
		queue_redraw()

var _flap := 0.0
var _collapse_index := -1
# Position de l'aiguille dans la case qui se referme (0 = debut, 1 = fin), gardee pendant la fermeture
var _collapse_position := 0.5


func _ready() -> void:
	resized.connect(queue_redraw)


# La case index, sous l'aiguille, va se refermer (collapse anime de 1 a 0 par l'ecran de la roue)
func start_collapse(index: int) -> void:
	if index < 0 or index >= segments.size():
		return
	var width := TAU / segments.size()
	_collapse_position = clampf((fposmod(-angle, TAU) - index * width) / width, 0.0, 1.0)
	_collapse_index = index
	collapse = 1.0


# Fin de la fermeture : la roue prend ses nouvelles cases, l'aiguille entre les deux voisines
# de la case disparue (rien ne saute)
func finish_collapse(new_segments: Array) -> void:
	if _collapse_index >= 0 and new_segments.size() > 0:
		angle = -_collapse_index * TAU / new_segments.size()
	_collapse_index = -1
	collapse = 1.0
	segments = new_segments


# Debut et largeur de chaque case, en tenant compte de la case qui se referme
func slice_starts() -> Array:
	var count := segments.size()
	var weights := []
	var total := 0.0
	for i in count:
		var weight := collapse if i == _collapse_index else 1.0
		weights.append(weight)
		total += weight
	var unit := TAU / maxf(total, 0.0001)
	var start := -PI / 2.0 + angle
	if _collapse_index >= 0:
		var before := 0.0
		for i in _collapse_index:
			before += weights[i]
		start = -PI / 2.0 - (before + _collapse_position * weights[_collapse_index]) * unit
	var slices := []
	for i in count:
		slices.append([start, weights[i] * unit])
		start += weights[i] * unit
	return slices


# Un picot passe sous l'aiguille
func kick() -> void:
	_flap = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	if _flap > 0.0:
		_flap = maxf(_flap - delta * FLAP_DECAY, 0.0)
		queue_redraw()


# Couleur de chaque case : fixe pour une tenue donnee (son rang dans EmployeeProfile.ICONS), pour que
# rien ne change de couleur quand une case disparait ; une case de la meme couleur que sa voisine
# (ou que la premiere, pour la derniere) est eclaircie
static func colors_for(list: Array) -> Array:
	var ids: Array = EmployeeProfile.ICONS.map(func(icon): return icon["id"])
	var colors := []
	for i in list.size():
		var segment: Dictionary = list[i]
		var color: Color
		if segment.get("kind", "") == RewardWheel.JOKE:
			color = JOKE_COLORS.get(segment.get("id", ""), JOKE_COLOR)
		else:
			var rank: int = ids.find(segment.get("id", ""))
			color = OUTFIT_COLORS[(rank if rank >= 0 else i) % OUTFIT_COLORS.size()]
		if i > 0 and color.is_equal_approx(colors[i - 1]):
			color = color.lightened(LIGHTEN_TWIN)
		if i == list.size() - 1 and i > 0 and color.is_equal_approx(colors[0]):
			color = color.lightened(LIGHTEN_TWIN)
		colors.append(color)
	return colors


func wheel_radius() -> float:
	return minf(size.x, size.y) / 2.0 - RIM_WIDTH - 2.0


func _draw() -> void:
	var center := size / 2.0
	var radius := wheel_radius()
	if radius <= 0.0:
		return
	draw_circle(center + Vector2(4, 6), radius + RIM_WIDTH, Color(0, 0, 0, 0.25))
	draw_circle(center, radius + RIM_WIDTH, RIM_COLOR)
	draw_arc(center, radius + RIM_WIDTH - 2.0, 0.0, TAU, 64, RIM_COLOR.lightened(0.25), 2.0)
	var count := segments.size()
	if count == 0:
		draw_circle(center, radius, JOKE_COLOR)
	var slices := slice_starts()
	var colors := colors_for(segments)
	for i in count:
		_draw_slice(center, radius, slices[i][0], slices[i][1], colors[i])
	for i in count:
		var start: float = slices[i][0]
		var width: float = slices[i][1]
		draw_line(center, center + Vector2.from_angle(start) * radius, Color(1, 1, 1, 0.85), 2.0)
		if width > TAU / maxi(count, 1) * 0.5:
			_draw_label(center, radius, start + width / 2.0, width, segments[i])
	for i in count:
		var peg := center + Vector2.from_angle(slices[i][0]) * (radius + RIM_WIDTH / 2.0)
		draw_circle(peg, 3.5, PEG_COLOR)
		draw_circle(peg, 1.5, PEG_COLOR.darkened(0.4))
	_draw_hub(center, radius)
	_draw_pointer(center, radius)


func _draw_slice(center: Vector2, radius: float, start: float, width: float, color: Color) -> void:
	var points := PackedVector2Array([center])
	if width <= 0.001:
		return
	var steps := maxi(int(width / 0.08), 3)
	for s in steps + 1:
		points.append(center + Vector2.from_angle(start + width * s / steps) * radius)
	draw_colored_polygon(points, color)


# Nom le long du rayon, du moyeu vers le bord, reduit pour tenir dans la case
func _draw_label(center: Vector2, radius: float, middle: float, width: float, segment: Dictionary) -> void:
	var font := get_theme_font("font", "Label")
	var text: String = segment.get("name", "")
	var inner := radius * 0.27
	var available := radius * 0.95 - inner
	var size_px := MAX_FONT_SIZE
	# La hauteur de la case au milieu du texte limite aussi la taille
	var thickness := 2.0 * sin(width / 2.0) * (inner + available / 2.0)
	while size_px > MIN_FONT_SIZE and (font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > available or size_px > thickness * 0.9):
		size_px -= 1
	draw_set_transform(center, middle, Vector2.ONE)
	var baseline := font.get_ascent(size_px) / 2.0 - 1.0
	draw_string(font, Vector2(inner, baseline), text, HORIZONTAL_ALIGNMENT_RIGHT, available, size_px, TEXT_COLOR)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_hub(center: Vector2, radius: float) -> void:
	var hub := radius * 0.2
	draw_circle(center, hub + 3.0, RIM_COLOR)
	draw_circle(center, hub, PEG_COLOR)
	draw_arc(center, hub * 0.75, 0.0, TAU, 32, PEG_COLOR.darkened(0.25), 2.0)
	var font := get_theme_font("font", "Label")
	var size_px := int(hub * 0.8)
	var text_width := font.get_string_size("HR", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	draw_string(font, center + Vector2(-text_width / 2.0, font.get_ascent(size_px) / 2.0 - 2.0), "HR",
		HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, RIM_COLOR)


# Aiguille au-dessus de la roue, pointe vers le bas, pivot en haut ; elle bascule a gauche quand un picot passe
func _draw_pointer(center: Vector2, radius: float) -> void:
	var pivot := center - Vector2(0, radius + RIM_WIDTH + 6.0)
	var length := RIM_WIDTH + 26.0
	draw_set_transform(pivot, -_flap * FLAP_ANGLE, Vector2.ONE)
	var tip := PackedVector2Array([Vector2(-11, 0), Vector2(11, 0), Vector2(0, length)])
	draw_colored_polygon(PackedVector2Array([tip[0] + Vector2(2, 3), tip[1] + Vector2(2, 3), tip[2] + Vector2(2, 3)]), Color(0, 0, 0, 0.3))
	draw_colored_polygon(tip, POINTER_COLOR)
	draw_polyline(PackedVector2Array([tip[0], tip[1], tip[2], tip[0]]), POINTER_COLOR.darkened(0.4), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(pivot, 7.0, RIM_COLOR)
	draw_circle(pivot, 3.0, PEG_COLOR)
