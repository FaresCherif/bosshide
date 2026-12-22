@tool
class_name WallDeviceButton
extends GlowButton

# Bouton du menu dessine comme un objet fixe au mur, avec le halo de GlowButton. Le fond vient du theme
# (TimeClockButton, ClipboardButton, ShredderButton, AlarmButton, KeyboardButton, RewardWheelButton) ; ce script ajoute les details
# dans le haut de l'objet, au-dessus du texte (affichage seulement).

const DEVICES := ["time_clock", "clipboard", "shredder", "alarm", "keyboard", "wheel"]
# Raretes des cases de la petite roue du mur (une case blague grise toutes les quatre)
const WALL_WHEEL_TIERS := [Rarity.COMMON, Rarity.RARE, Rarity.LEGENDARY, Rarity.EPIC, Rarity.COMMON, Rarity.RARE]

@export_enum("time_clock", "clipboard", "shredder", "alarm", "keyboard", "wheel") var device := "time_clock":
	set(value):
		device = value if DEVICES.has(value) else "time_clock"
		queue_redraw()


var _light_on := true


# Le voyant de la pointeuse clignote doucement
static func is_light_on(time: float) -> bool:
	return fmod(time, 1.2) < 0.8


func _process(delta: float) -> void:
	super(delta)
	var light_on := is_light_on(Time.get_ticks_msec() / 1000.0)
	if light_on != _light_on:
		_light_on = light_on
		if device == "time_clock":
			queue_redraw()


func _draw() -> void:
	match device:
		"time_clock":
			_draw_time_clock()
		"clipboard":
			_draw_clipboard()
		"shredder":
			_draw_shredder()
		"alarm":
			_draw_alarm()
		"keyboard":
			_draw_keyboard()
		"wheel":
			_draw_wheel()


# Ecran IN, voyant vert et fente a carte
func _draw_time_clock() -> void:
	var screen := Rect2(16, 12, 64, 26)
	draw_rect(screen, Color(0.08, 0.12, 0.1, 1))
	draw_string(get_theme_font("font"), Vector2(screen.position.x, screen.end.y - 6), "IN",
		HORIZONTAL_ALIGNMENT_CENTER, screen.size.x, 20, Color(0.35, 0.95, 0.45, 1))
	draw_circle(Vector2(size.x - 26, 25), 6.0, Color(0.3, 0.85, 0.4, 1) if _light_on else Color(0.15, 0.35, 0.2, 1))
	draw_rect(Rect2(16, 46, size.x - 32, 6), Color(0.15, 0.15, 0.18, 1))


# Pince metallique en haut de la planche
func _draw_clipboard() -> void:
	var metal := Color(0.72, 0.74, 0.78, 1)
	draw_rect(Rect2(size.x / 2.0 - 32, -6, 64, 24), metal.darkened(0.25))
	draw_rect(Rect2(size.x / 2.0 - 30, -4, 60, 20), metal)
	draw_rect(Rect2(size.x / 2.0 - 16, 2, 32, 7), metal.darkened(0.4))


# Fente noire avec une feuille a moitie avalee et des lamelles qui tombent dessous
func _draw_shredder() -> void:
	var paper := Color(0.97, 0.97, 0.94, 1)
	var sheet := Rect2(size.x / 2.0 - 22, -10, 44, 22)
	draw_rect(sheet, paper)
	for i in 3:
		draw_line(sheet.position + Vector2(6, 5 + i * 5), sheet.position + Vector2(36, 5 + i * 5), Color(0.6, 0.6, 0.65, 1), 1.0)
	var slot := Rect2(14, 10, size.x - 28, 8)
	draw_rect(slot, Color(0.05, 0.05, 0.06, 1))
	for i in 6:
		var x := slot.position.x + 10 + i * (slot.size.x - 20) / 5.0
		draw_line(Vector2(x, slot.end.y), Vector2(x + (i % 2) * 2 - 1, slot.end.y + 14 + (i % 3) * 4), paper, 3.0)
	# Voyant rouge du moteur
	draw_circle(Vector2(size.x - 20, 30), 4.0, Color(0.85, 0.2, 0.2, 1))


# Mention BREAK GLASS et vitre autour du texte
func _draw_alarm() -> void:
	draw_string(get_theme_font("font"), Vector2(0, 30), "BREAK GLASS",
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(1, 1, 1, 1))
	var glass := Rect2(14, 42, size.x - 28, size.y - 54)
	draw_rect(glass, Color(1, 1, 1, 0.12))
	draw_rect(glass, Color(1, 1, 1, 0.7), false, 2.0)
	draw_line(glass.position + Vector2(10, 8), glass.position + Vector2(24, 22), Color(1, 1, 1, 0.5), 2.0)


# Vieux clavier beige accroche au mur par son cable en tire-bouchon, trois rangees de touches
func _draw_keyboard() -> void:
	var cable := Color(0.22, 0.22, 0.24, 1)
	var top := Vector2(size.x / 2.0, 0)
	draw_circle(top + Vector2(0, -18), 4.0, Color(0.55, 0.56, 0.6, 1))
	for i in 4:
		draw_arc(top + Vector2(0, -15 + i * 4), 4.0, PI * 0.1, PI * 1.9, 8, cable, 2.0)
	var key_color := Color(0.95, 0.93, 0.86, 1)
	var key_edge := Color(0.55, 0.5, 0.42, 1)
	var rows := [[12, 0.0], [11, 6.0], [10, 12.0]]
	var key_size := Vector2(10, 8)
	var gap := 2.0
	for r in rows.size():
		var count: int = rows[r][0]
		var width := count * key_size.x + (count - 1) * gap
		var x: float = (size.x - width) / 2.0 + rows[r][1] - 6.0
		for k in count:
			var rect := Rect2(Vector2(x + k * (key_size.x + gap), 8 + r * (key_size.y + gap)), key_size)
			draw_rect(rect, key_edge)
			draw_rect(rect.grow_individual(-1, -1, -1, -2), key_color)
	# Barre d'espace
	var space := Rect2(size.x / 2.0 - 28, 8 + 3 * (key_size.y + gap), 56, key_size.y - 2)
	draw_rect(space, key_edge)
	draw_rect(space.grow_individual(-1, -1, -1, -2), key_color)


# Petite roue des recompenses fixee sur son panneau : cases aux couleurs des raretes, picots, moyeu
# et aiguille rouge
func _draw_wheel() -> void:
	var center := Vector2(size.x / 2.0, 62)
	var radius := 38.0
	var count := 8
	var width := TAU / count
	draw_circle(center + Vector2(2, 3), radius + 6.0, Color(0, 0, 0, 0.3))
	draw_circle(center, radius + 6.0, RewardWheelVisual.RIM_COLOR)
	for i in count:
		var start := -PI / 2.0 + i * width
		var points := PackedVector2Array([center])
		for s in 7:
			points.append(center + Vector2.from_angle(start + width * s / 6.0) * radius)
		var color: Color = RewardWheelVisual.JOKE_COLOR if i % 4 == 3 else Rarity.color(WALL_WHEEL_TIERS[i % WALL_WHEEL_TIERS.size()])
		draw_colored_polygon(points, color)
	for i in count:
		var edge := Vector2.from_angle(-PI / 2.0 + i * width)
		draw_line(center, center + edge * radius, Color(1, 1, 1, 0.8), 1.5)
		draw_circle(center + edge * (radius + 3.0), 2.0, RewardWheelVisual.PEG_COLOR)
	draw_circle(center, 9.0, RewardWheelVisual.RIM_COLOR)
	draw_circle(center, 6.5, RewardWheelVisual.PEG_COLOR)
	var tip := center - Vector2(0, radius - 8.0)
	var base_y := center.y - radius - 12.0
	draw_colored_polygon(PackedVector2Array([Vector2(center.x - 8, base_y), Vector2(center.x + 8, base_y), tip]), RewardWheelVisual.POINTER_COLOR)
	draw_circle(Vector2(center.x, base_y), 4.0, RewardWheelVisual.RIM_COLOR)
