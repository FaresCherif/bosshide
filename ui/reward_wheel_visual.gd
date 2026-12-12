@tool
class_name RewardWheelVisual
extends Control

# Roue des recompenses facon jeu tele (affichage seulement), inclinee et en relief : vue d'un peu
# au-dessus, sa face est une ellipse (TILT) et sa tranche doree epaisse (DEPTH) se voit le long du
# haut. Cases en degrade aux couleurs de leur rarete avec un motif par rarete (rayures Rare, etoiles
# Epic, eclats qui scintillent Legendary), fins separateurs blancs ombres, portrait en couleur de
# chaque tenue dans un rond pres du bord (toujours droit), bord dore metallique, ampoules, moyeu
# « HR » en dome et aiguille rouge en haut qui bascule quand une case passe. Une tenue deja gagnee
# garde sa case, grise et sans motif, avec une coche verte. Un reflet balaie toute la roue en tournant.
# Au repos la roue ne tourne pas, mais les lumieres vivent : les ampoules ondulent en vagues et un
# eclat court regulierement sur le bord dore. Pendant la rotation, les ampoules font un chenillard.
# La case i commence a l'aiguille et suit le sens horaire, decalee de angle (voir RewardWheel.segment_at).
# Avec top_only, la roue est grande et centree sur le bord bas : seule sa moitie haute se voit.
# Les angles et rayons sont ceux du plan de la roue ; project() les place a l'ecran.

const JOKE_COLORS := {"email": Color(0.7, 0.66, 0.6, 1), "pizza": Color(0.86, 0.71, 0.5, 1)}
const JOKE_COLOR := Color(0.74, 0.74, 0.72, 1)
# Une tenue deja gagnee : sa couleur tire vers ce gris
const OWNED_GREY := Color(0.8, 0.82, 0.86, 1)
const OWNED_MIX := 0.92
const OWNED_ICON_TINT := Color(1, 1, 1, 0.4)
const CHECK_COLOR := Color(0.22, 0.62, 0.32, 1)
const SEPARATOR_COLOR := Color(1, 1, 1, 0.95)
const SEPARATOR_SHADOW := Color(0, 0, 0, 0.2)
const RIM_COLOR := Color(0.86, 0.66, 0.22, 1)
const RIM_LIGHT := Color(1, 0.88, 0.5, 1)
const RIM_DARK := Color(0.5, 0.34, 0.1, 1)
const PEG_COLOR := Color(0.96, 0.82, 0.38, 1)
const POINTER_COLOR := Color(0.84, 0.15, 0.22, 1)
const BULB_ON := Color(1, 0.97, 0.78, 1)
const BULB_OFF := Color(0.62, 0.45, 0.2, 1)
const SHADOW_COLOR := Color(0, 0, 0, 0.22)
const SHADOW_OFFSET := Vector2(5, 7)
const RIM_WIDTH := 16.0
# Inclinaison : la face est aplatie verticalement de TILT, et le dos est DEPTH pixels plus haut
const TILT := 0.92
const DEPTH := 18.0
const SIDE_LIGHT := Color(1, 0.86, 0.45, 1)
const SIDE_DARK := Color(0.6, 0.42, 0.12, 1)
const SIDE_RIBS := 48
# Place laissee au-dessus de la roue pour l'aiguille et son pivot
const POINTER_ROOM := 16.0
# Relief des cases : plus sombres au centre, plus claires au bord
const SLICE_CENTER_DARKEN := 0.22
const SLICE_EDGE_LIGHTEN := 0.1
# Ampoules du bord : nombre, pas du chenillard pendant la rotation (par seconde), et au repos des
# vagues de lumiere (vitesse, decalage d'une ampoule a la suivante, eclat minimal)
const BULBS := 36
const CHASE_RATE := 12.0
const WAVE_SPEED := 2.4
const WAVE_STEP := 0.45
const WAVE_FLOOR := 0.2
const CHASE_OFF := 0.15
# Eclat qui court sur le bord dore au repos : une fois toutes les GLINT_PERIOD secondes, pendant
# GLINT_DURATION, de gauche a droite sur la moitie haute
const GLINT_PERIOD := 3.5
const GLINT_DURATION := 1.1
const GLINT_LENGTH := 0.35
# Icones : rond blanc a cette part du rayon, portrait ou dessin de blague a l'interieur
const ICON_AT := 0.78
const ICON_RADIUS := 32.0
const PORTRAIT_RADIUS := 29.5
const ICON_JOKE_SIZE := Vector2(48, 48)
# Hauteur sur laquelle une icone s'estompe avant la coupe du bas
const ICON_FADE := 40.0
# Motifs par rarete (rien sur une Common, une blague ou une tenue gagnee)
const STRIPES := "stripes"
const STARS := "stars"
const SPARKLES := "sparkles"
const PATTERN_COLOR := Color(1, 1, 1, 0.2)
# Rayons des rayures (part du rayon) et places des etoiles et des eclats (part de la largeur de la
# case, part du rayon) : entre le moyeu et le rond de l'icone, ou juste sous le bord
const STRIPE_RADII := [0.3, 0.38, 0.46, 0.54, 0.62, 0.93]
const STRIPE_WIDTH := 5.0
const SPOTS := [Vector2(0.32, 0.34), Vector2(0.68, 0.4), Vector2(0.45, 0.5), Vector2(0.27, 0.6),
	Vector2(0.72, 0.6), Vector2(0.5, 0.94)]
const HUB_SHARE := 0.18
const ICON_RING_SHARE := 0.1
const SPARKLE_SPEED := 3.0
# Reflet qui fait le tour de la roue (radians par seconde, largeur en radians)
const SHINE_SPEED := 1.4
const SHINE_WIDTH := 0.5
const SHINE_ALPHA := 0.4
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
	# Ampoules, eclats et reflet bougent tout le temps
	queue_redraw()


func wheel_radius() -> float:
	if top_only:
		return minf(size.x / 2.0 - RIM_WIDTH - 2.0, (size.y - DEPTH - POINTER_ROOM) / TILT - RIM_WIDTH)
	return minf(size.x / 2.0 - RIM_WIDTH - 2.0, (size.y - DEPTH) / 2.0 / TILT - RIM_WIDTH - 2.0)


func wheel_center() -> Vector2:
	if top_only:
		return Vector2(size.x / 2.0, size.y)
	return size / 2.0


# Centre du dos de la roue : au-dessus de la face, la tranche est entre les deux
func back_center() -> Vector2:
	return wheel_center() - Vector2(0, DEPTH)


# Demi-axes a l'ecran de l'ellipse de la roue, bord compris
func outer_radii() -> Vector2:
	var outer := wheel_radius() + RIM_WIDTH
	return Vector2(outer, outer * TILT)


# Haut de la roue a l'ecran (haut de la tranche)
func top_y() -> float:
	return back_center().y - outer_radii().y


# Point du plan de la roue (angle a l'ecran, distance au centre) place a l'ecran
func project(screen_angle: float, distance: float) -> Vector2:
	return wheel_center() + Vector2(cos(screen_angle), sin(screen_angle) * TILT) * distance


# Case sous l'aiguille, -1 sans case
func segment_under_pointer() -> int:
	return RewardWheel.segment_at(angle, segments.size())


# Debut de la case i, en angle a l'ecran (0 a droite, sens horaire)
func slice_start(i: int) -> float:
	return -PI / 2.0 + angle + i * TAU / maxi(segments.size(), 1)


# Centre du rond blanc de l'icone de la case i, en coordonnees du noeud
func icon_center(i: int) -> Vector2:
	var width := TAU / maxi(segments.size(), 1)
	return project(slice_start(i) + width / 2.0, wheel_radius() * ICON_AT)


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


# Motif d'une case : selon la rarete d'une tenue encore a gagner, rien sinon
static func pattern_for(segment: Dictionary) -> String:
	if segment.get("kind", "") != RewardWheel.OUTFIT or segment.get("owned", false):
		return ""
	match segment.get("rarity", ""):
		Rarity.RARE:
			return STRIPES
		Rarity.EPIC:
			return STARS
		Rarity.LEGENDARY:
			return SPARKLES
	return ""


# Eclat d'une ampoule (0 a 1) a l'instant t : chenillard pendant la rotation, vagues au repos
static func bulb_level(index: int, t: float, is_spinning: bool) -> float:
	if is_spinning:
		return 1.0 if (index + int(t * CHASE_RATE)) % 3 == 0 else CHASE_OFF
	var wave := maxf(sin(t * WAVE_SPEED - index * WAVE_STEP), 0.0)
	return WAVE_FLOOR + (1.0 - WAVE_FLOOR) * wave * wave


# Avancee (0 a 1) de l'eclat qui court sur le bord a l'instant t, -1 entre deux passages
static func rim_glint(t: float) -> float:
	var progress := fposmod(t, GLINT_PERIOD) / GLINT_DURATION
	return progress if progress < 1.0 else -1.0


# Eclat d'un scintillement de case Legendary (0 a 1), chaque place a sa phase
static func sparkle_level(spot: int, t: float) -> float:
	return maxf(sin(t * SPARKLE_SPEED + spot * 1.7), 0.0)


# Une icone par case : le portrait en couleur de la tenue ou le dessin de la blague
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
			var portrait := OutfitPortrait.new()
			portrait.icon_id = segment.get("id", "classic")
			portrait.size = Vector2.ONE * PORTRAIT_RADIUS * 2.0
			icon = portrait
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Couche sur la face inclinee
		icon.pivot_offset = icon.size / 2.0
		icon.scale = Vector2(1, TILT)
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


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _draw() -> void:
	var center := wheel_center()
	var radius := wheel_radius()
	if radius <= 0.0:
		return
	var now := _now()
	var outer := radius + RIM_WIDTH
	var face := Vector2(1, TILT)
	# Ombre sur le mur derriere, puis la tranche
	draw_set_transform(back_center() + SHADOW_OFFSET, 0.0, face)
	draw_circle(Vector2.ZERO, outer + 2.0, SHADOW_COLOR)
	_draw_side(outer)
	# La face, dessinee dans le plan de la roue puis aplatie
	draw_set_transform(center, 0.0, face)
	var origin := Vector2.ZERO
	_draw_rim(origin, radius)
	var count := segments.size()
	if count == 0:
		draw_circle(origin, radius, JOKE_COLOR)
	var width := TAU / maxi(count, 1)
	var colors := colors_for(segments)
	for i in count:
		var start := slice_start(i)
		_draw_slice(origin, radius, start, width, colors[i])
		_draw_pattern(origin, radius, start, width, pattern_for(segments[i]), now)
	_draw_shine(origin, radius)
	# Biseau : un liseré clair sous le bord, une ombre autour du moyeu
	draw_arc(origin, radius - 3.0, 0.0, TAU, 160, Color(1, 1, 1, 0.22), 4.0)
	draw_arc(origin, radius * HUB_SHARE + 8.0, 0.0, TAU, 64, Color(0, 0, 0, 0.14), 10.0)
	for i in count:
		var direction := Vector2.from_angle(slice_start(i))
		var normal := direction.orthogonal() * 1.5
		draw_line(origin + normal, origin + normal + direction * radius, SEPARATOR_SHADOW, 3.0)
		draw_line(origin, origin + direction * radius, SEPARATOR_COLOR, 2.0)
	draw_arc(origin, radius, 0.0, TAU, 160, RIM_DARK, 2.5)
	for i in count:
		var fade := slice_fade(i)
		if fade > 0.0:
			var at := Vector2.from_angle(slice_start(i) + width / 2.0) * radius * ICON_AT
			_draw_icon_plate(at, colors[i], segments[i].get("owned", false), fade)
	_draw_bulbs(origin, radius, now)
	_draw_glint(origin, radius, now)
	_draw_hub(origin, radius)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_hub_text(center, radius)
	_draw_pointer(center, radius)


# Tranche doree : des ellipses empilees du dos vers la face (claire en haut, plus sombre contre la
# face), des nervures, et un liseré clair sur l'arete du dos. Dessinee dans le plan aplati, a partir
# du dos (transformation deja posee par _draw, decalee de l'ombre)
func _draw_side(outer: float) -> void:
	var face := Vector2(1, TILT)
	var steps := int(DEPTH / 1.5)
	for s in steps + 1:
		var k := float(s) / steps
		draw_set_transform(back_center() + Vector2(0, DEPTH * k), 0.0, face)
		draw_circle(Vector2.ZERO, outer, SIDE_LIGHT.lerp(SIDE_DARK, k))
	# Nervures sur la moitie haute, entre l'arete du dos et celle de la face
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for r in SIDE_RIBS:
		var a := PI + PI * (r + 0.5) / SIDE_RIBS
		var top := back_center() + Vector2(cos(a), sin(a) * TILT) * outer
		draw_line(top, top + Vector2(0, DEPTH), Color(RIM_DARK, 0.28), 1.0)
	draw_set_transform(back_center(), 0.0, face)
	draw_arc(Vector2.ZERO, outer - 0.5, PI, TAU, 96, Color(1, 0.97, 0.8, 0.9), 2.0)
	draw_arc(Vector2.ZERO, outer, 0.0, TAU, 128, RIM_DARK, 1.5)


# Bord dore metallique : sombre dehors, une bande claire au milieu, un reflet en haut a gauche
func _draw_rim(center: Vector2, radius: float) -> void:
	draw_circle(center, radius + RIM_WIDTH, RIM_DARK)
	draw_circle(center, radius + RIM_WIDTH - 1.5, RIM_COLOR)
	draw_arc(center, radius + RIM_WIDTH * 0.55, 0.0, TAU, 160, Color(RIM_LIGHT, 0.55), RIM_WIDTH * 0.3)
	draw_arc(center, radius + RIM_WIDTH - 3.0, PI * 1.08, PI * 1.42, 40, Color(1, 1, 0.92, 0.75), 2.0)


func _draw_slice(center: Vector2, radius: float, start: float, width: float, color: Color) -> void:
	if width <= 0.001:
		return
	var points := PackedVector2Array([center])
	var tints := PackedColorArray([color.darkened(SLICE_CENTER_DARKEN)])
	var steps := maxi(int(width / 0.06), 3)
	for s in steps + 1:
		points.append(center + Vector2.from_angle(start + width * s / steps) * radius)
		tints.append(color.lightened(SLICE_EDGE_LIGHTEN))
	draw_polygon(points, tints)


func _draw_pattern(center: Vector2, radius: float, start: float, width: float, pattern: String, now: float) -> void:
	match pattern:
		STRIPES:
			# Marge pour que les rayures ne touchent pas les separateurs
			var margin := 0.012
			for share: float in STRIPE_RADII:
				draw_arc(center, radius * share, start + margin, start + width - margin, 12, PATTERN_COLOR, STRIPE_WIDTH)
		STARS:
			for spot: Vector2 in SPOTS:
				_draw_star(_spot_position(center, radius, start, width, spot), 6.0, Color(1, 1, 1, 0.38))
		SPARKLES:
			for k in SPOTS.size():
				var level := sparkle_level(k, now)
				if level > 0.05:
					_draw_sparkle(_spot_position(center, radius, start, width, SPOTS[k]), 4.0 + 5.0 * level,
						Color(1, 1, 0.9, 0.85 * level))


func _spot_position(center: Vector2, radius: float, start: float, width: float, spot: Vector2) -> Vector2:
	return center + Vector2.from_angle(start + width * spot.x) * radius * spot.y


func _draw_star(at: Vector2, size_px: float, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 10:
		var reach := size_px if k % 2 == 0 else size_px * 0.45
		points.append(at + Vector2.from_angle(-PI / 2.0 + PI * k / 5.0) * reach)
	draw_colored_polygon(points, color)


# Eclat a quatre branches
func _draw_sparkle(at: Vector2, size_px: float, color: Color) -> void:
	var thin := size_px * 0.22
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -size_px), at + Vector2(thin, 0), at + Vector2(0, size_px),
		at + Vector2(-thin, 0)]), color)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-size_px, 0), at + Vector2(0, -thin), at + Vector2(size_px, 0),
		at + Vector2(0, thin)]), color)


# Angle a l'ecran du reflet commun : il tourne avec la roue, a SHINE_SPEED de plus
func shine_angle() -> float:
	return -PI / 2.0 + angle + fposmod(_now() * SHINE_SPEED, TAU)


# Le reflet balaie toute la roue : un secteur clair, plus vif au milieu et vers le bord
func _draw_shine(center: Vector2, radius: float) -> void:
	var sweep := shine_angle()
	var steps := 8
	for s in steps:
		var a := sweep - SHINE_WIDTH / 2.0 + SHINE_WIDTH * s / steps
		var b := sweep - SHINE_WIDTH / 2.0 + SHINE_WIDTH * (s + 1) / steps
		var points := PackedVector2Array([
			center + Vector2.from_angle(a) * radius * 0.25, center + Vector2.from_angle(a) * radius,
			center + Vector2.from_angle(b) * radius, center + Vector2.from_angle(b) * radius * 0.25])
		var colors := PackedColorArray([
			Color(1, 1, 1, _shine_alpha(a, sweep) * 0.1), Color(1, 1, 1, _shine_alpha(a, sweep)),
			Color(1, 1, 1, _shine_alpha(b, sweep)), Color(1, 1, 1, _shine_alpha(b, sweep) * 0.1)])
		draw_polygon(points, colors)


func _shine_alpha(at: float, sweep: float) -> float:
	return SHINE_ALPHA * clampf(1.0 - absf(at - sweep) / (SHINE_WIDTH / 2.0), 0.0, 1.0)


# Rond blanc sous l'icone, cercle a la couleur de la case, relief en bas ; une tenue gagnee a un rond
# gris et une coche verte
func _draw_icon_plate(at: Vector2, color: Color, owned: bool, alpha := 1.0) -> void:
	draw_circle(at + Vector2(1.5, 2.5), ICON_RADIUS + 2.0, Color(0, 0, 0, 0.18 * alpha))
	draw_circle(at, ICON_RADIUS + 2.0, Color(color.darkened(0.3), alpha))
	draw_circle(at, ICON_RADIUS, Color(Color(0.92, 0.92, 0.9) if owned else Color.WHITE, alpha))
	draw_arc(at, ICON_RADIUS - 1.5, PI * 0.15, PI * 0.85, 16, Color(0, 0, 0, 0.08 * alpha), 3.0)
	if owned:
		var badge := at + Vector2(ICON_RADIUS - 2.0, -ICON_RADIUS * 0.45)
		draw_circle(badge, 9.0, Color(CHECK_COLOR, alpha))
		draw_polyline(PackedVector2Array([badge + Vector2(-4.5, 0), badge + Vector2(-1.5, 3.5), badge + Vector2(4.5, -3.5)]),
			Color(1, 1, 1, alpha), 2.0)


# Ampoules fixes sur le bord : vagues au repos, chenillard pendant la rotation
func _draw_bulbs(center: Vector2, radius: float, now: float) -> void:
	for i in BULBS:
		var at := center + Vector2.from_angle(-PI / 2.0 + TAU * i / BULBS) * (radius + RIM_WIDTH / 2.0)
		var level := bulb_level(i, now, spinning)
		draw_circle(at, 4.0 + 3.0 * level, Color(BULB_ON, 0.4 * level))
		draw_circle(at, 3.4, BULB_OFF.lerp(BULB_ON, level))
		draw_circle(at + Vector2(-1, -1), 1.2, Color(1, 1, 1, 0.8 * level))


# Eclat qui court sur la moitie haute du bord dore, au repos
func _draw_glint(center: Vector2, radius: float, now: float) -> void:
	if spinning:
		return
	var progress := rim_glint(now)
	if progress < 0.0:
		return
	var head := PI + PI * progress
	var ring := radius + RIM_WIDTH * 0.55
	var steps := 8
	for s in steps:
		var a := head - GLINT_LENGTH * float(s) / steps
		var b := head - GLINT_LENGTH * float(s + 1) / steps
		var alpha := 0.9 * (1.0 - float(s) / steps) * sin(PI * progress)
		draw_arc(center, ring, b, a, 4, Color(1, 1, 0.95, alpha), RIM_WIDTH * 0.5)


# Moyeu en dome (dans le plan de la roue) : plus clair en haut a gauche, un reflet
func _draw_hub(center: Vector2, radius: float) -> void:
	var hub := radius * HUB_SHARE
	draw_circle(center + Vector2(0, 5), hub + 3.0, Color(0, 0, 0, 0.25))
	draw_circle(center, hub + 3.0, RIM_DARK)
	var points := PackedVector2Array()
	var tints := PackedColorArray()
	points.append(center + Vector2(-hub * 0.3, -hub * 0.35))
	tints.append(RIM_LIGHT)
	for s in 48:
		points.append(center + Vector2.from_angle(TAU * s / 48.0) * hub)
		tints.append(RIM_COLOR.darkened(0.15))
	draw_polygon(points, tints)
	draw_arc(center, hub * 0.75, 0.0, TAU, 48, Color(RIM_DARK, 0.7), 2.0)
	draw_circle(center + Vector2(-hub * 0.62, -hub * 0.5), hub * 0.1, Color(1, 1, 0.95, 0.5))


# « HR » droit sur le moyeu ; roue coupee par le bas : le texte remonte dans la moitie visible
func _draw_hub_text(center: Vector2, radius: float) -> void:
	var hub := radius * HUB_SHARE
	var font := get_theme_font("font", "Label")
	var size_px := int(hub * (0.5 if top_only else 0.8))
	# Assez haut pour passer au-dessus de l'estrade qui cache le bas de la roue
	var baseline := -hub * TILT * 0.42 if top_only else font.get_ascent(size_px) / 2.0 - 2.0
	var text_width := font.get_string_size("HR", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	draw_string(font, center + Vector2(-text_width / 2.0, baseline), "HR",
		HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, RIM_DARK)


# Aiguille au-dessus de la roue, pointe vers le bas, pivot en haut ; elle bascule a gauche quand une case passe
func _draw_pointer(center: Vector2, radius: float) -> void:
	var pivot := Vector2(center.x, top_y() - 6.0)
	# La pointe passe la tranche et le bord, et touche les cases
	var length := center.y - radius * TILT + 10.0 - pivot.y
	draw_set_transform(pivot, -_flap * FLAP_ANGLE, Vector2.ONE)
	var left := Vector2(-12, 0)
	var right := Vector2(12, 0)
	var tip := Vector2(0, length)
	draw_colored_polygon(PackedVector2Array([left + Vector2(2, 3), right + Vector2(2, 3), tip + Vector2(2, 3)]), Color(0, 0, 0, 0.3))
	draw_colored_polygon(PackedVector2Array([left, right, tip]), POINTER_COLOR)
	# Moitie gauche plus claire : l'aiguille a deux faces
	draw_colored_polygon(PackedVector2Array([left, Vector2.ZERO, tip]), POINTER_COLOR.lightened(0.25))
	draw_polyline(PackedVector2Array([left, right, tip, left]), POINTER_COLOR.darkened(0.45), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(pivot, 8.0, RIM_DARK)
	draw_circle(pivot, 6.0, RIM_COLOR)
	draw_circle(pivot + Vector2(-2, -2), 2.2, Color(1, 1, 0.9, 0.9))
