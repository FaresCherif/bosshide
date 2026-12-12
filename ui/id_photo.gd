@tool
class_name IdPhoto
extends Control

# Photo d'identite facon camera de surveillance : fond vert sombre, icone de
# l'employe (silhouette ou objet de bureau) et lignes de balayage (affichage seulement)

const ICON_IDS := [
	"classic", "tie", "glasses", "bun", "cap", "shades", "mug", "plant", "stapler", "paper",
	"safety", "chef", "hacker", "alien",
]
# Lignes de code derriere The Hacker
const CODE_LINES := ["0110 1001", "1 0010 11", "10 1101 0"]
const PEOPLE := ["classic", "tie", "glasses", "bun", "cap", "shades", "safety", "chef", "hacker", "alien"]

@export var icon_id := "classic":
	set(value):
		icon_id = value if supports(value) else "classic"
		queue_redraw()
@export var background := Color(0.08, 0.16, 0.1, 1)
@export var silhouette := Color(0.45, 0.75, 0.5, 1)
@export var scanline_color := Color(0, 0, 0, 0.25)
@export var scanline_spacing := 4.0
# Cadre sombre autour de la photo (sans cadre sur les cases de la roue des recompenses)
@export var framed := true


static func supports(id: String) -> bool:
	return ICON_IDS.has(id)


func _ready() -> void:
	resized.connect(queue_redraw)


func head_radius() -> float:
	return minf(size.x, size.y) * 0.2


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), background)
	if PEOPLE.has(icon_id):
		_draw_person()
	else:
		_draw_object()
	var y := 0.0
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), scanline_color, 1.0)
		y += scanline_spacing
	if framed:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6), false, 2.0)


func _dark() -> Color:
	return silhouette.darkened(0.65)


func _draw_person() -> void:
	var r := head_radius()
	var cx := size.x / 2.0
	var head := Vector2(cx, size.y * 0.4)
	draw_circle(Vector2(cx, size.y + r * 0.6), r * 2.1, silhouette.darkened(0.15))
	if icon_id == "bun":
		draw_circle(head - Vector2(0, r * 1.05), r * 0.45, silhouette)
	if icon_id == "hacker":
		# Lignes de code qui defilent derriere, puis une capuche claire et pointue autour de la tete
		var font := get_theme_font("font", "Label")
		for i in 6:
			draw_string(font, Vector2(2, size.y * (0.12 + 0.13 * i)), CODE_LINES[i % CODE_LINES.size()],
				HORIZONTAL_ALIGNMENT_LEFT, size.x - 4, int(size.y * 0.1), Color(silhouette, 0.35))
		draw_colored_polygon(PackedVector2Array([
			head + Vector2(-r * 1.45, r * 0.9), head + Vector2(-r * 1.3, -r * 0.7), head + Vector2(0, -r * 1.75),
			head + Vector2(r * 1.3, -r * 0.7), head + Vector2(r * 1.45, r * 0.9), head + Vector2(0, r * 1.5),
		]), silhouette.lightened(0.25))
	if icon_id == "alien":
		# Tete en goutte : plus large en haut
		_draw_ellipse(head - Vector2(0, r * 0.25), r * 1.15, r * 0.95, silhouette)
	draw_circle(head, r, silhouette)
	match icon_id:
		"tie":
			var top := head.y + r * 1.35
			draw_colored_polygon(PackedVector2Array([
				Vector2(cx, top), Vector2(cx + r * 0.28, top + r * 0.45),
				Vector2(cx, size.y), Vector2(cx - r * 0.28, top + r * 0.45),
			]), _dark())
		"glasses":
			for side in [-1.0, 1.0]:
				draw_arc(head + Vector2(side * r * 0.42, 0), r * 0.3, 0.0, TAU, 20, _dark(), 2.5)
			draw_line(head - Vector2(r * 0.12, 0), head + Vector2(r * 0.12, 0), _dark(), 2.0)
		"cap":
			draw_rect(Rect2(cx - r * 1.05, head.y - r * 1.05, r * 2.1, r * 0.6), _dark())
			draw_rect(Rect2(cx, head.y - r * 0.55, r * 1.45, r * 0.2), _dark())
		"shades":
			draw_rect(Rect2(cx - r * 0.85, head.y - r * 0.25, r * 1.7, r * 0.4), Color(0, 0, 0, 0.9))
		"safety":
			# Casque de chantier : dome, visiere et arete au milieu ; bandes du gilet
			draw_arc(head - Vector2(0, r * 0.35), r * 1.05, PI, TAU, 24, _dark(), r * 0.7)
			draw_rect(Rect2(cx - r * 1.35, head.y - r * 0.45, r * 2.7, r * 0.22), _dark())
			draw_line(Vector2(cx, head.y - r * 1.75), Vector2(cx, head.y - r * 0.5), silhouette, 2.0)
			for side in [-1.0, 1.0]:
				draw_line(Vector2(cx + side * r * 0.9, head.y + r * 1.4), Vector2(cx + side * r * 0.55, size.y), _dark(), r * 0.3)
			draw_line(Vector2(cx - r * 1.6, size.y - r * 0.6), Vector2(cx + r * 1.6, size.y - r * 0.6), _dark(), r * 0.22)
		"chef":
			# Toque blanche : trois bouffants et un bandeau, plus clairs que la silhouette
			var white := silhouette.lightened(0.6)
			for puff in [Vector2(-0.55, -1.7), Vector2(0.55, -1.7), Vector2(0.0, -2.0)]:
				draw_circle(head + Vector2(puff.x * r, puff.y * r), r * 0.55, white)
			draw_rect(Rect2(cx - r * 0.9, head.y - r * 1.35, r * 1.8, r * 0.5), white)
			draw_line(Vector2(cx - r * 0.9, head.y - r * 0.85), Vector2(cx + r * 0.9, head.y - r * 0.85), _dark(), 1.5)
			for i in 2:
				draw_circle(Vector2(cx, head.y + r * (1.75 + 0.55 * i)), r * 0.1, _dark())
		"hacker":
			# Deux verres ronds qui refletent un ecran, pas le bandeau d'Undercover
			for side in [-1.0, 1.0]:
				var lens := head + Vector2(side * r * 0.42, 0)
				draw_circle(lens, r * 0.3, Color(0, 0, 0, 0.9))
				draw_rect(Rect2(lens + Vector2(-r * 0.15, -r * 0.12), Vector2(r * 0.18, r * 0.1)), silhouette.lightened(0.5))
			draw_line(head - Vector2(r * 0.12, 0), head + Vector2(r * 0.12, 0), Color(0, 0, 0, 0.9), 2.0)
			for side in [-1.0, 1.0]:
				draw_line(Vector2(cx + side * r * 0.35, head.y + r * 1.3), Vector2(cx + side * r * 0.4, head.y + r * 2.1), _dark(), 2.0)
		"alien":
			# Antennes (comme en jeu) et grands yeux en amande, inclines
			for side in [-1.0, 1.0]:
				var tip := head + Vector2(side * r * 0.75, -r * 1.85)
				draw_line(head + Vector2(side * r * 0.3, -r * 0.95), tip, _dark(), 2.0)
				draw_circle(tip, r * 0.18, silhouette.lightened(0.35))
			for side in [-1.0, 1.0]:
				draw_set_transform(head + Vector2(side * r * 0.42, -r * 0.05), side * 0.45, Vector2(1.0, 0.55))
				draw_circle(Vector2.ZERO, r * 0.36, Color(0, 0, 0, 0.9))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_colored_polygon(PackedVector2Array([
				Vector2(cx, head.y + r * 1.35), Vector2(cx + r * 0.25, head.y + r * 1.75),
				Vector2(cx, size.y), Vector2(cx - r * 0.25, head.y + r * 1.75),
			]), _dark())


func _draw_object() -> void:
	var w := size.x
	var h := size.y
	match icon_id:
		"mug":
			draw_arc(Vector2(w * 0.66, h * 0.6), h * 0.09, 0.0, TAU, 20, silhouette, 4.0)
			draw_rect(Rect2(w * 0.25, h * 0.42, w * 0.4, h * 0.38), silhouette)
			for i in 3:
				var x := w * (0.32 + 0.12 * i)
				draw_polyline(PackedVector2Array([
					Vector2(x, h * 0.36), Vector2(x + 4, h * 0.3), Vector2(x - 2, h * 0.24), Vector2(x + 3, h * 0.18),
				]), silhouette.darkened(0.2), 2.0)
		"plant":
			draw_line(Vector2(w * 0.5, h * 0.62), Vector2(w * 0.5, h * 0.35), silhouette.darkened(0.3), 3.0)
			for leaf in [Vector2(0.38, 0.46), Vector2(0.62, 0.42), Vector2(0.5, 0.3)]:
				draw_circle(Vector2(w * leaf.x, h * leaf.y), w * 0.13, silhouette)
			draw_colored_polygon(PackedVector2Array([
				Vector2(w * 0.3, h * 0.62), Vector2(w * 0.7, h * 0.62),
				Vector2(w * 0.64, h * 0.9), Vector2(w * 0.36, h * 0.9),
			]), silhouette.darkened(0.35))
		"stapler":
			draw_rect(Rect2(w * 0.15, h * 0.66, w * 0.7, h * 0.08), silhouette.darkened(0.35))
			draw_colored_polygon(PackedVector2Array([
				Vector2(w * 0.15, h * 0.63), Vector2(w * 0.8, h * 0.5),
				Vector2(w * 0.86, h * 0.57), Vector2(w * 0.2, h * 0.67),
			]), silhouette)
			draw_circle(Vector2(w * 0.19, h * 0.65), w * 0.04, _dark())
		"paper":
			var rx := w * 0.25
			draw_rect(Rect2(w * 0.7, h * 0.5, w * 0.12, h * 0.36), silhouette.lightened(0.15))
			for i in 3:
				var y := h * (0.6 + 0.09 * i)
				draw_line(Vector2(w * 0.7, y), Vector2(w * 0.82, y), _dark(), 1.0)
			_draw_ellipse(Vector2(w * 0.5, h * 0.75), rx, rx * 0.35, silhouette.darkened(0.2))
			draw_rect(Rect2(w * 0.25, h * 0.35, w * 0.5, h * 0.4), silhouette)
			_draw_ellipse(Vector2(w * 0.5, h * 0.35), rx, rx * 0.35, silhouette.lightened(0.2))
			_draw_ellipse(Vector2(w * 0.5, h * 0.35), rx * 0.35, rx * 0.12, _dark())


func _draw_ellipse(center: Vector2, radius_x: float, radius_y: float, color: Color) -> void:
	draw_set_transform(center, 0.0, Vector2(1.0, radius_y / radius_x))
	draw_circle(Vector2.ZERO, radius_x, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
