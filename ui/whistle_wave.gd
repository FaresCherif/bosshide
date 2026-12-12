class_name WhistleWave
extends Node2D

# Onde du sifflement au sol (affichage seulement) : une ellipse aplatie partie des pieds du joueur,
# qui s'etend jusqu'au rayon ou la RH entend (Whistle.RADIUS) et s'efface en DURATION.

const DURATION := 0.7
const START_RADIUS := 24.0
# Ellipse vue en perspective : bien plus large que haute
const FLATTEN := 0.12
const COLOR := Color(1.0, 0.85, 0.35, 0.8)
const WIDTH := 3.0
const SEGMENTS := 64

var _time := DURATION


func play() -> void:
	_time = 0.0
	visible = true
	queue_redraw()


func is_playing() -> bool:
	return _time < DURATION


func _process(delta: float) -> void:
	if not is_playing():
		return
	_time += delta
	if not is_playing():
		visible = false
	queue_redraw()


# Rayon horizontal de l'onde au temps time : vite au debut, jusqu'au rayon d'ecoute
static func radius_at(time: float) -> float:
	var t := clampf(time / DURATION, 0.0, 1.0)
	return lerpf(START_RADIUS, Whistle.RADIUS, 1.0 - pow(1.0 - t, 2.0))


static func alpha_at(time: float) -> float:
	return clampf(1.0 - time / DURATION, 0.0, 1.0)


func _draw() -> void:
	if not is_playing():
		return
	var radius := radius_at(_time)
	var points := PackedVector2Array()
	for k in SEGMENTS + 1:
		var a := TAU * k / SEGMENTS
		points.append(Vector2(cos(a) * radius, sin(a) * radius * FLATTEN))
	draw_polyline(points, Color(COLOR, COLOR.a * alpha_at(_time)), WIDTH, true)
