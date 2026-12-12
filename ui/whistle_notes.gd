class_name WhistleNotes
extends Node2D

# Croches qui montent au-dessus de la tete du joueur quand il sifflote (affichage seulement) :
# trois notes parties l'une apres l'autre, qui ondulent, montent de RISE et s'effacent en DURATION.

const DURATION := Whistle.FREEZE
const COUNT := 3
const RISE := 46.0
const SWAY := 7.0
const SPREAD := 14.0
const INK := Color(0.12, 0.1, 0.1, 1)
const FILL := Color(1.0, 0.92, 0.45, 1)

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


# Position et opacite de chaque note au temps time ; une note pas encore partie a une opacite nulle
static func notes(time: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var life := DURATION * 0.6
	for i in COUNT:
		var t := clampf((time - i * DURATION * 0.2) / life, 0.0, 1.0)
		var started := time >= i * DURATION * 0.2
		var side := -1.0 if i % 2 == 0 else 1.0
		result.append({
			"position": Vector2(side * SPREAD * (0.5 + i * 0.4) + sin(t * TAU) * SWAY, -t * RISE),
			"alpha": (1.0 - t) if started and t < 1.0 else 0.0,
		})
	return result


func _draw() -> void:
	if not is_playing():
		return
	for note: Dictionary in notes(_time):
		if note["alpha"] > 0.0:
			_draw_note(note["position"], note["alpha"])


# Une croche : tete penchee, hampe et crochet
func _draw_note(at: Vector2, alpha: float) -> void:
	var ink := Color(INK, alpha)
	var fill := Color(FILL, alpha)
	var head := PackedVector2Array()
	for k in 16:
		var a := TAU * k / 16.0
		head.append(at + Vector2(cos(a) * 6.0, sin(a) * 4.2).rotated(-0.4))
	draw_colored_polygon(head, fill)
	head.append(head[0])
	draw_polyline(head, ink, 2.0)
	var top := at + Vector2(5.0, -20.0)
	draw_line(at + Vector2(5.0, -1.5), top, ink, 2.5)
	draw_polyline(PackedVector2Array([top, top + Vector2(6.0, 5.0), top + Vector2(7.0, 11.0)]), ink, 2.5)
