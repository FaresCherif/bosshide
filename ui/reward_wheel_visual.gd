@tool
class_name RewardWheelVisual
extends Control

# Roue des recompenses facon jeu tele (affichage seulement) : cases aux couleurs franches de leur
# rarete, fins separateurs blancs, l'icone de chaque lot dans un rond blanc pres du bord (toujours
# droite), bord dore avec des ampoules qui font un chenillard pendant la rotation, moyeu « HR » et
# aiguille rouge en haut qui bascule quand une case passe. Une tenue deja gagnee garde sa case,
# grisee avec une coche verte. Un seul reflet fait le tour de la roue et ne se voit que sur les cases
# Legendary encore a gagner.
# La case i commence a l'aiguille et suit le sens horaire, decalee de angle (voir RewardWheel.segment_at).
# Avec top_only, la roue est grande et centree sur le bord bas : seule sa moitie haute se voit.

const JOKE_COLORS := {"email": Color(0.7, 0.66, 0.6, 1), "pizza": Color(0.86, 0.71, 0.5, 1)}
const JOKE_COLOR := Color(0.74, 0.74, 0.72, 1)
# Une tenue deja gagnee : sa couleur tire vers ce gris
const OWNED_GREY := Color(0.8, 0.82, 0.86, 1)
const OWNED_MIX := 0.92
const OWNED_ICON_TINT := Color(1, 1, 1, 0.4)
const CHECK_COLOR := Color(0.22, 0.62, 0.32, 1)
const SEPARATOR_COLOR := Color(1, 1, 1, 0.95)
const RIM_COLOR := Color(0.86, 0.66, 0.22, 1)
const RIM_DARK := Color(0.5, 0.34, 0.1, 1)
const PEG_COLOR := Color(0.96, 0.82, 0.38, 1)
const POINTER_COLOR := Color(0.84, 0.15, 0.22, 1)
const BULB_ON := Color(1, 0.97, 0.78, 1)
const BULB_OFF := Color(0.62, 0.45, 0.2, 1)
const RIM_WIDTH := 16.0
# Place laissee au-dessus de la roue pour l'aiguille et son pivot
const POINTER_ROOM := 16.0
# Ampoules du bord : nombre, et pas du chenillard pendant la rotation (par seconde)
const BULBS := 36
const CHASE_RATE := 12.0
# Icones : rond blanc a cette part du rayon, photo a l'interieur
const ICON_AT := 0.78
const ICON_RADIUS := 30.0
const ICON_PHOTO_SIZE := Vector2(42, 50)
const ICON_JOKE_SIZE := Vector2(48, 48)
const ICON_SILHOUETTE := Color(0.2, 0.22, 0.27, 1)
# Hauteur sur laquelle une icone s'estompe avant la coupe du bas
const ICON_FADE := 40.0
# Reflet qui fait le tour de la roue (radians par seconde, largeur en radians)
const SHINE_SPEED := 1.4
const SHINE_WIDTH := 0.5
const SHINE_ALPHA := 0.55
# Bascule de l'aiguille quand une case la pousse, puis retour en FLAP_DECAY par seconde
const FLAP_ANGLE := 0.45
const FLAP_DECAY := 6.0

@export var top_only := false:
	set(value):
		top_only = value
		_place_icons()
		queue_redraw()
@export var segments: Array = []:
	set(value):
		segments = value
		_rebuild_icons()
		queue_redraw()
@export var angle := 0.0:
	set(value):
		angle = value
		_place_icons()
		queue_redraw()
# Pendant la rotation, les ampoules font un chenillard
var spinning := false:
	set(value):
		spinning = value
		queue_redraw()

var _flap := 0.0
var _icons: Array[Control] = []


func _ready() -> void:
	resized.connect(_place_icons)
	resized.connect(queue_redraw)
	_rebuild_icons()


# Une case passe sous l'aiguille ; strength (0 a 1) regle la bascule
func kick(strength := 1.0) -> void:
	_flap = maxf(_flap, strength)
	queue_redraw()


func _process(delta: float) -> void:
	if _flap > 0.0:
		_flap = maxf(_flap - delta * FLAP_DECAY, 0.0)
	# Le reflet et le chenillard bougent tout le temps
	queue_redraw()


func wheel_radius() -> float:
	if top_only:
		return minf(size.x / 2.0 - RIM_WIDTH - 2.0, size.y - RIM_WIDTH - POINTER_ROOM)
	return minf(size.x, size.y) / 2.0 - RIM_WIDTH - 2.0


func wheel_center() -> Vector2:
	if top_only:
		return Vector2(size.x / 2.0, size.y)
	return size / 2.0


# Case sous l'aiguille, -1 sans case
func segment_under_pointer() -> int:
	return RewardWheel.segment_at(angle, segments.size())


# Debut de la case i, en angle a l'ecran (0 a droite, sens horaire)
func slice_start(i: int) -> float:
	return -PI / 2.0 + angle + i * TAU / maxi(segments.size(), 1)


# Centre du rond blanc de l'icone de la case i, en coordonnees du noeud
func icon_center(i: int) -> Vector2:
	var width := TAU / maxi(segments.size(), 1)
	return wheel_center() + Vector2.from_angle(slice_start(i) + width / 2.0) * wheel_radius() * ICON_AT


# Couleur de chaque case : celle de sa rarete (chaque blague a la sienne), grisee si la tenue est gagnee
static func colors_for(list: Array) -> Array:
	var colors := []
	for segment: Dictionary in list:
		var color: Color
		if segment.get("kind", "") == RewardWheel.JOKE:
			color = JOKE_COLORS.get(segment.get("id", ""), JOKE_COLOR)
		else:
			color = Rarity.color(segment.get("rarity", ""))
		if segment.get("owned", false):
			color = color.lerp(OWNED_GREY, OWNED_MIX)
		colors.append(color)
	return colors


# Une icone par case : la photo de la tenue (sans fond ni cadre) ou le dessin de la blague
func _rebuild_icons() -> void:
	if not is_inside_tree():
		return
	for icon in _icons:
		icon.queue_free()
	_icons.clear()
	for segment: Dictionary in segments:
		var icon: Control
		if segment.get("kind", "") == RewardWheel.JOKE:
			var joke := JokePrizeIcon.new()
			joke.prize = segment.get("id", "email")
			joke.size = ICON_JOKE_SIZE
			icon = joke
		else:
			var photo := IdPhoto.new()
			photo.icon_id = segment.get("id", "classic")
			photo.background = Color(0, 0, 0, 0)
			photo.silhouette = ICON_SILHOUETTE
			photo.scanline_color = Color(0, 0, 0, 0)
			photo.framed = false
			photo.clip_contents = true
			photo.size = ICON_PHOTO_SIZE
			icon = photo
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(icon)
		_icons.append(icon)
	_place_icons()


# Sur une roue top_only, une icone s'estompe en approchant de la coupe du bas et se cache avant
# de la toucher : rien ne disparait d'un coup
func _place_icons() -> void:
	for i in mini(_icons.size(), segments.size()):
		var icon := _icons[i]
		icon.position = icon_center(i) - icon.size / 2.0
		var tint := OWNED_ICON_TINT if segments[i].get("owned", false) else Color.WHITE
		var fade := slice_fade(i)
		icon.modulate = Color(tint, tint.a * fade)
		icon.visible = fade > 0.0


# Opacite de l'icone de la case i et de son rond : 1 loin de la coupe du bas, 0 quand le rond la touche
func slice_fade(i: int) -> float:
	if not top_only:
		return 1.0
	var bottom := icon_center(i).y + ICON_RADIUS + 2.0
	return clampf((size.y - bottom) / ICON_FADE, 0.0, 1.0)


func icons() -> Array[Control]:
	return _icons


func _draw() -> void:
	var center := wheel_center()
	var radius := wheel_radius()
	if radius <= 0.0:
		return
	draw_circle(center, radius + RIM_WIDTH, RIM_DARK)
	draw_circle(center, radius + RIM_WIDTH - 2.0, RIM_COLOR)
	var count := segments.size()
	if count == 0:
		draw_circle(center, radius, JOKE_COLOR)
	var width := TAU / maxi(count, 1)
	var colors := colors_for(segments)
	for i in count:
		_draw_slice(center, radius, slice_start(i), width, colors[i])
		if segments[i].get("rarity", "") == Rarity.LEGENDARY and not segments[i].get("owned", false):
			_draw_shine(center, radius, slice_start(i), width)
	for i in count:
		draw_line(center, center + Vector2.from_angle(slice_start(i)) * radius, SEPARATOR_COLOR, 2.0)
	draw_arc(center, radius, 0.0, TAU, 96, RIM_DARK, 2.0)
	for i in count:
		var fade := slice_fade(i)
		if fade > 0.0:
			_draw_icon_plate(icon_center(i), segments[i].get("owned", false), fade)
	_draw_bulbs(center, radius)
	_draw_hub(center, radius)
	_draw_pointer(center, radius)


func _draw_slice(center: Vector2, radius: float, start: float, width: float, color: Color) -> void:
	if width <= 0.001:
		return
	var points := PackedVector2Array([center])
	var steps := maxi(int(width / 0.06), 3)
	for s in steps + 1:
		points.append(center + Vector2.from_angle(start + width * s / steps) * radius)
	draw_colored_polygon(points, color)


# Angle a l'ecran du reflet commun : il tourne avec la roue, a SHINE_SPEED de plus
func shine_angle() -> float:
	return -PI / 2.0 + angle + fposmod(Time.get_ticks_msec() / 1000.0 * SHINE_SPEED, TAU)


# On ne dessine que la partie du reflet commun qui tombe dans cette case, plus claire au milieu
# du reflet et vers le bord
func _draw_shine(center: Vector2, radius: float, start: float, width: float) -> void:
	var sweep := start + width / 2.0 + wrapf(shine_angle() - (start + width / 2.0), -PI, PI)
	var lo := maxf(start, sweep - SHINE_WIDTH / 2.0)
	var hi := minf(start + width, sweep + SHINE_WIDTH / 2.0)
	if hi <= lo:
		return
	var steps := 6
	for s in steps:
		var a := lerpf(lo, hi, float(s) / steps)
		var b := lerpf(lo, hi, float(s + 1) / steps)
		var points := PackedVector2Array([
			center + Vector2.from_angle(a) * radius * 0.3, center + Vector2.from_angle(a) * radius,
			center + Vector2.from_angle(b) * radius, center + Vector2.from_angle(b) * radius * 0.3])
		var colors := PackedColorArray([
			Color(1, 1, 1, _shine_alpha(a, sweep) * 0.15), Color(1, 1, 1, _shine_alpha(a, sweep)),
			Color(1, 1, 1, _shine_alpha(b, sweep)), Color(1, 1, 1, _shine_alpha(b, sweep) * 0.15)])
		draw_polygon(points, colors)


func _shine_alpha(at: float, sweep: float) -> float:
	return SHINE_ALPHA * clampf(1.0 - absf(at - sweep) / (SHINE_WIDTH / 2.0), 0.0, 1.0)


# Rond blanc sous l'icone ; une tenue gagnee a un rond gris et une coche verte
func _draw_icon_plate(at: Vector2, owned: bool, alpha := 1.0) -> void:
	draw_circle(at, ICON_RADIUS + 2.0, Color(0, 0, 0, 0.12 * alpha))
	draw_circle(at, ICON_RADIUS, Color(Color(0.92, 0.92, 0.9) if owned else Color.WHITE, alpha))
	if owned:
		var badge := at + Vector2(ICON_RADIUS - 2.0, -ICON_RADIUS * 0.45)
		draw_circle(badge, 9.0, Color(CHECK_COLOR, alpha))
		draw_polyline(PackedVector2Array([badge + Vector2(-4.5, 0), badge + Vector2(-1.5, 3.5), badge + Vector2(4.5, -3.5)]),
			Color(1, 1, 1, alpha), 2.0)


# Ampoules fixes sur le bord : toutes allumees au repos, en chenillard pendant la rotation
func _draw_bulbs(center: Vector2, radius: float) -> void:
	var step := int(Time.get_ticks_msec() / 1000.0 * CHASE_RATE)
	for i in BULBS:
		var at := center + Vector2.from_angle(-PI / 2.0 + TAU * i / BULBS) * (radius + RIM_WIDTH / 2.0)
		var lit := not spinning or (i + step) % 3 == 0
		if lit:
			draw_circle(at, 5.0, Color(BULB_ON, 0.35))
		draw_circle(at, 3.2, BULB_ON if lit else BULB_OFF)


func _draw_hub(center: Vector2, radius: float) -> void:
	var hub := radius * 0.18
	draw_circle(center, hub + 3.0, RIM_DARK)
	draw_circle(center, hub, RIM_COLOR)
	draw_arc(center, hub * 0.75, 0.0, TAU, 32, RIM_DARK, 2.0)
	var font := get_theme_font("font", "Label")
	# Roue coupee par le bas : le texte remonte dans la moitie visible du moyeu
	var size_px := int(hub * (0.5 if top_only else 0.8))
	var baseline := -hub * 0.18 if top_only else font.get_ascent(size_px) / 2.0 - 2.0
	var text_width := font.get_string_size("HR", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	draw_string(font, center + Vector2(-text_width / 2.0, baseline), "HR",
		HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, RIM_DARK)


# Aiguille au-dessus de la roue, pointe vers le bas, pivot en haut ; elle bascule a gauche quand une case passe
func _draw_pointer(center: Vector2, radius: float) -> void:
	var pivot := center - Vector2(0, radius + RIM_WIDTH + 6.0)
	var length := RIM_WIDTH + 26.0
	draw_set_transform(pivot, -_flap * FLAP_ANGLE, Vector2.ONE)
	var tip := PackedVector2Array([Vector2(-11, 0), Vector2(11, 0), Vector2(0, length)])
	draw_colored_polygon(PackedVector2Array([tip[0] + Vector2(2, 3), tip[1] + Vector2(2, 3), tip[2] + Vector2(2, 3)]), Color(0, 0, 0, 0.3))
	draw_colored_polygon(tip, POINTER_COLOR)
	draw_polyline(PackedVector2Array([tip[0], tip[1], tip[2], tip[0]]), POINTER_COLOR.darkened(0.4), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(pivot, 7.0, RIM_DARK)
	draw_circle(pivot, 3.0, PEG_COLOR)
