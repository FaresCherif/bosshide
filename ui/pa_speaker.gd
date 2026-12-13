@tool
class_name PaSpeaker
extends Control

# Haut-parleur de sonorisation fixe au mur du menu : plaque grise, grille ronde, "PA SYSTEM",
# et des ondes qui suivent le volume (aucune a zero, barrees de rouge). Les curseurs sont des
# enfants : le volume general, et dessous celui de la musique, precede d'une note et de "Music".

const PLATE := Color(0.33, 0.34, 0.37, 1)
const PLATE_EDGE := Color(0.22, 0.23, 0.25, 1)
const GRILLE := Color(0.17, 0.17, 0.19, 1)
const GRILLE_RIM := Color(0.58, 0.59, 0.63, 1)
const HOLE := Color(0.08, 0.08, 0.09, 1)
const SCREW := Color(0.62, 0.63, 0.66, 1)
const TEXT := Color(0.92, 0.9, 0.82, 1)
const WAVE := Color(0.95, 0.85, 0.35, 1)
const MUTED := Color(0.85, 0.2, 0.2, 1)
const GRILLE_CENTER := Vector2(38, 38)
const GRILLE_RADIUS := 27.0
const WAVES := 3

# Volume de 0 a 1 : nombre d'ondes dessinees
@export_range(0.0, 1.0) var level := SoundSettings.DEFAULT_VOLUME:
	set(value):
		level = clampf(value, 0.0, 1.0)
		queue_redraw()


static func wave_count(volume: float) -> int:
	return ceili(clampf(volume, 0.0, 1.0) * WAVES)


func _draw() -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = PLATE
	plate.border_color = PLATE_EDGE
	plate.set_border_width_all(3)
	plate.set_corner_radius_all(8)
	plate.shadow_color = Color(0, 0, 0, 0.25)
	plate.shadow_size = 4
	plate.shadow_offset = Vector2(2, 3)
	draw_style_box(plate, Rect2(Vector2.ZERO, size))
	for corner in [Vector2(8, 8), Vector2(size.x - 8, 8), Vector2(8, size.y - 8), Vector2(size.x - 8, size.y - 8)]:
		draw_circle(corner, 3.0, SCREW)
		draw_line(corner - Vector2(2, 0), corner + Vector2(2, 0), PLATE_EDGE, 1.0)
	_draw_grille()
	var font := get_theme_default_font()
	draw_string(font, Vector2(74, 30), "PA SYSTEM", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, TEXT)
	draw_string(font, Vector2(74, 50), "Volume", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TEXT.darkened(0.25))
	_draw_waves(Vector2(size.x - 26, 42))
	_draw_music_label(font)


# Note de musique et "Music" devant le second curseur
func _draw_music_label(font: Font) -> void:
	var slider := get_node_or_null("Musique") as Control
	if slider == null:
		return
	var mid := slider.position.y + slider.size.y / 2.0
	draw_circle(Vector2(18, mid + 4), 3.0, WAVE)
	draw_line(Vector2(20.5, mid + 4), Vector2(20.5, mid - 7), WAVE, 1.5)
	draw_line(Vector2(20.5, mid - 7), Vector2(25, mid - 4), WAVE, 1.5)
	draw_string(font, Vector2(28, mid + 5), "Music", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TEXT.darkened(0.25))


func _draw_grille() -> void:
	draw_circle(GRILLE_CENTER, GRILLE_RADIUS, GRILLE)
	var step := 6.0
	var y := -GRILLE_RADIUS + step / 2.0
	while y < GRILLE_RADIUS:
		var x := -GRILLE_RADIUS + step / 2.0
		while x < GRILLE_RADIUS:
			if Vector2(x, y).length() < GRILLE_RADIUS - 4.0:
				draw_circle(GRILLE_CENTER + Vector2(x, y), 1.4, HOLE)
			x += step
		y += step
	draw_arc(GRILLE_CENTER, GRILLE_RADIUS, 0.0, TAU, 40, GRILLE_RIM, 3.0, true)


func _draw_waves(origin: Vector2) -> void:
	var count := wave_count(level)
	for i in WAVES:
		var color := WAVE if i < count else WAVE.darkened(0.7)
		draw_arc(origin, 5.0 + i * 5.0, -0.7, 0.7, 10, color, 2.0, true)
	if count == 0:
		draw_line(origin + Vector2(-2, -12), origin + Vector2(16, 12), MUTED, 3.0, true)
		draw_line(origin + Vector2(-2, 12), origin + Vector2(16, -12), MUTED, 3.0, true)
