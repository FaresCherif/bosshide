@tool
class_name KeypadKeys
extends Control

# Touches dessinees du panneau du digicode, en grille de telephone. La touche tapee
# s'enfonce un court instant (flash), appele par le niveau a chaque saisie.

const LAYOUT := [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["back", "0", "ok"]]
const LABELS := {"back": "<-", "ok": "OK"}
const FLASH_TIME := 0.12
const GAP := 8.0
const DEPTH := 4.0
const KEY_COLOR := Color(0.86, 0.87, 0.89, 1)
const BACK_COLOR := Color(0.92, 0.6, 0.45, 1)
const OK_COLOR := Color(0.55, 0.85, 0.55, 1)
const INK := Color(0.12, 0.12, 0.15, 1)

var _pressed := ""
var _time_left := 0.0


# Case (colonne, ligne) d'une touche, ou (-1, -1) si elle n'existe pas
static func cell(key: String) -> Vector2i:
	for row in LAYOUT.size():
		var col: int = LAYOUT[row].find(key)
		if col >= 0:
			return Vector2i(col, row)
	return Vector2i(-1, -1)


func flash(key: String) -> void:
	_pressed = key
	_time_left = FLASH_TIME
	queue_redraw()


func is_pressed(key: String) -> bool:
	return _pressed == key


func _ready() -> void:
	resized.connect(queue_redraw)


func _process(delta: float) -> void:
	if _pressed == "":
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_pressed = ""
		queue_redraw()


func _draw() -> void:
	var key_size := Vector2((size.x - GAP * 2) / 3.0, (size.y - GAP * 3) / 4.0)
	for row in LAYOUT.size():
		for col in 3:
			var key: String = LAYOUT[row][col]
			var rect := Rect2(Vector2(col, row) * (key_size + Vector2(GAP, GAP)), key_size - Vector2(0, DEPTH))
			_draw_key(key, rect)


func _draw_key(key: String, rect: Rect2) -> void:
	var color: Color = {"back": BACK_COLOR, "ok": OK_COLOR}.get(key, KEY_COLOR)
	if is_pressed(key):
		# Enfoncee : plus de tranche, plus sombre
		rect.position.y += DEPTH
		color = color.darkened(0.2)
	else:
		draw_rect(Rect2(rect.position + Vector2(0, DEPTH), rect.size), color.darkened(0.45))
	draw_rect(rect, color)
	draw_rect(rect, INK, false, 1.5)
	var font := get_theme_default_font()
	var font_size := int(rect.size.y * 0.55)
	var baseline := rect.position.y + (rect.size.y + font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	draw_string(font, Vector2(rect.position.x, baseline), LABELS.get(key, key), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, INK)
