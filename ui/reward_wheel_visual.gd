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
# Dessinee par calques (un noeud interne chacun, voir _build_layers) pour rester fluide dans un
# navigateur : la tranche, les cases ou le moyeu ne sont dessines qu'une fois et tournent par leur
# transformation ; a chaque image, seuls les ampoules et les scintillements se redessinent.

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
# Largeur dessinee des disques de la tranche, du bord et de l'ombre : plus que DEPTH et que RIM_WIDTH
const RING_WIDTH := 44.0
# Place laissee au-dessus de la roue pour l'aiguille et son pivot
const POINTER_ROOM := 16.0
# Relief des cases : plus sombres au centre, plus claires au bord
const SLICE_CENTER_DARKEN := 0.22
const SLICE_EDGE_LIGHTEN := 0.1
# Ampoules du bord : nombre, pas du chenillard pendant la rotation (par seconde), et au repos des
# vagues de lumiere (vitesse, decalage d'une ampoule a la suivante, eclat minimal)
const BULBS := 36
const CHASE_RATE := 12.0
# Cotes du disque d'une ampoule (6 pixels de large) : recalcule a chaque image, donc peu
const BULB_SEGMENTS := 16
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
		_redraw_all()
@export var segments: Array = []:
	set(value):
		segments = value
		_rebuild_icons()
		_redraw_all()
@export var angle := 0.0:
	set(value):
		if value == angle:
			return
		angle = value
		_place_icons()
		_turn_layers()
# Pendant la rotation, les ampoules font un chenillard
var spinning := false

var _flap := 0.0
var _icons: Array[Control] = []


# Calques, de l'arriere vers l'avant
var _base: Node2D
var _slices: Node2D
var _sparkles: Node2D
var _shine: Node2D
var _lines: Node2D
var _plates: Node2D
var _lights: Node2D
var _glint: Node2D
var _hub: Node2D
var _pointer: Node2D
var _pivot: Node2D
# Lots gardes d'une image a l'autre
var _sparkle_batch := PolygonBatch.new()
var _light_batch := PolygonBatch.new()


func _ready() -> void:
	_build_layers()
	resized.connect(_place_icons)
	resized.connect(_redraw_all)
	_rebuild_icons()
	_redraw_all()


func _build_layers() -> void:
	_base = _add_layer(_draw_base)
	_slices = _add_layer(_draw_slices)
	_sparkles = _add_layer(_draw_sparkles)
	_shine = _add_layer(_draw_shine)
	_lines = _add_layer(_draw_lines)
	_plates = _add_layer(_draw_plates)
	_lights = _add_layer(_draw_bulbs)
	_glint = _add_layer(_draw_glint)
	_hub = _add_layer(_draw_hub)
	_pointer = _add_layer(_draw_pointer)
	_pivot = _add_layer(_draw_pivot)


# Noeud interne : absent de get_children(), sous les icones
func _add_layer(draw_layer: Callable) -> Node2D:
	var layer := Node2D.new()
	layer.draw.connect(draw_layer)
	add_child(layer, false, Node.INTERNAL_MODE_FRONT)
	return layer


# Taille ou cases changees
func _redraw_all() -> void:
	if _base == null:
		return
	for layer: Node2D in [_base, _slices, _sparkles, _shine, _lines, _plates, _lights, _glint, _hub, _pointer, _pivot]:
		layer.queue_redraw()
	for layer: Node2D in [_plates, _lights]:
		layer.transform = _face(0.0)
	_pointer.position = pointer_pivot()
	_pivot.position = pointer_pivot()
	_turn_layers()
	_animate()


# Plan de la roue (centre a l'origine) tourne de turn puis couche sur la face inclinee
func _face(turn: float) -> Transform2D:
	return Transform2D(Vector2(1, 0), Vector2(0, TILT), wheel_center()) * Transform2D(turn, Vector2.ZERO)


# La roue a tourne : les cases suivent sans etre redessinees ; les ronds des icones restent droits
func _turn_layers() -> void:
	if _base == null:
		return
	_slices.transform = _face(angle)
	_lines.transform = _face(angle)
	_sparkles.transform = _face(angle)
	_shine.transform = _face(shine_angle())
	_plates.queue_redraw()


# Ce qui bouge tout le temps : le reflet et l'eclat du bord tournent, les lumieres se redessinent
func _animate() -> void:
	var now := _now()
	_shine.transform = _face(shine_angle())
	var progress := -1.0 if spinning else rim_glint(now)
	_glint.visible = progress >= 0.0
	if _glint.visible:
		_glint.transform = _face(PI + PI * progress)
		_glint.modulate.a = sin(PI * progress)
	_pointer.rotation = -_flap * FLAP_ANGLE
	_sparkles.queue_redraw()
	_lights.queue_redraw()


# Une case passe sous l'aiguille ; strength (0 a 1) regle la bascule
func kick(strength := 1.0) -> void:
	_flap = maxf(_flap, strength)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _flap > 0.0:
		_flap = maxf(_flap - delta * FLAP_DECAY, 0.0)
	_animate()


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


# Pivot de l'aiguille, au-dessus de la tranche
func pointer_pivot() -> Vector2:
	return Vector2(wheel_center().x, top_y() - 6.0)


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


# Ombre sur le mur derriere, tranche doree et bord metallique
func _draw_base() -> void:
	if wheel_radius() > 0.0:
		base_shapes().flush(_base)


# Des anneaux et non des disques : le milieu est couvert par les cases, et 16 disques pleins l'un sur
# l'autre faisaient peindre six fois l'ecran a la carte graphique
func base_shapes() -> PolygonBatch:
	var radius := wheel_radius()
	var outer := radius + RIM_WIDTH
	var face := Transform2D(Vector2(1, 0), Vector2(0, TILT), Vector2.ZERO)
	var batch := PolygonBatch.new()
	batch.transform = face.translated(back_center() + SHADOW_OFFSET)
	_add_ring(batch, outer + 2.0, SHADOW_COLOR)
	_add_side(batch, outer, face)
	batch.transform = _face(0.0)
	_add_rim(batch, radius)
	if segments.is_empty():
		batch.add_disc(Vector2.ZERO, radius, JOKE_COLOR)
	return batch


# Bord d'un disque de rayon outer, assez large pour que son trou reste cache sous la face
func _add_ring(batch: PolygonBatch, outer: float, color: Color) -> void:
	var width := minf(RING_WIDTH, outer)
	batch.add_arc(Vector2.ZERO, outer - width / 2.0, 0.0, TAU, 64, color, width)


# Tranche doree : des ellipses empilees du dos vers la face (claire en haut, plus sombre contre la
# face), des nervures, et un liseré clair sur l'arete du dos
func _add_side(batch: PolygonBatch, outer: float, face: Transform2D) -> void:
	var steps := int(DEPTH / 1.5)
	for s in steps + 1:
		var k := float(s) / steps
		batch.transform = face.translated(back_center() + Vector2(0, DEPTH * k))
		_add_ring(batch, outer, SIDE_LIGHT.lerp(SIDE_DARK, k))
	# Nervures sur la moitie haute, entre l'arete du dos et celle de la face
	batch.transform = Transform2D.IDENTITY
	for r in SIDE_RIBS:
		var a := PI + PI * (r + 0.5) / SIDE_RIBS
		var top := back_center() + Vector2(cos(a), sin(a) * TILT) * outer
		batch.add_line(top, top + Vector2(0, DEPTH), Color(RIM_DARK, 0.28), 1.0)
	batch.transform = face.translated(back_center())
	batch.add_arc(Vector2.ZERO, outer - 0.5, PI, TAU, 95, Color(1, 0.97, 0.8, 0.9), 2.0)
	batch.add_arc(Vector2.ZERO, outer, 0.0, TAU, 127, RIM_DARK, 1.5)


# Bord dore metallique : sombre dehors, une bande claire au milieu, un reflet en haut a gauche
func _add_rim(batch: PolygonBatch, radius: float) -> void:
	_add_ring(batch, radius + RIM_WIDTH, RIM_DARK)
	_add_ring(batch, radius + RIM_WIDTH - 1.5, RIM_COLOR)
	batch.add_arc(Vector2.ZERO, radius + RIM_WIDTH * 0.55, 0.0, TAU, 159, Color(RIM_LIGHT, 0.55), RIM_WIDTH * 0.3)
	batch.add_arc(Vector2.ZERO, radius + RIM_WIDTH - 3.0, PI * 1.08, PI * 1.42, 39, Color(1, 1, 0.92, 0.75), 2.0)


func _slice_width() -> float:
	return TAU / maxi(segments.size(), 1)


# Debut de la case i quand la roue n'est pas tournee : son calque porte la rotation
func _still_start(i: int) -> float:
	return -PI / 2.0 + i * _slice_width()


# Cases en degrade et motifs fixes (rayures, etoiles)
func _draw_slices() -> void:
	var radius := wheel_radius()
	if radius <= 0.0:
		return
	var batch := PolygonBatch.new()
	var colors := colors_for(segments)
	for i in segments.size():
		_add_slice(batch, radius, _still_start(i), _slice_width(), colors[i])
		_add_pattern(batch, radius, _still_start(i), _slice_width(), pattern_for(segments[i]))
	batch.flush(_slices)


func _add_slice(batch: PolygonBatch, radius: float, start: float, width: float, color: Color) -> void:
	var points := PackedVector2Array([Vector2.ZERO])
	var tints := PackedColorArray([color.darkened(SLICE_CENTER_DARKEN)])
	var steps := maxi(int(width / 0.06), 3)
	for s in steps + 1:
		points.append(Vector2.from_angle(start + width * s / steps) * radius)
		tints.append(color.lightened(SLICE_EDGE_LIGHTEN))
	batch.add_tinted(points, tints)


func _add_pattern(batch: PolygonBatch, radius: float, start: float, width: float, pattern: String) -> void:
	match pattern:
		STRIPES:
			# Marge pour que les rayures ne touchent pas les separateurs
			var margin := 0.012
			for share: float in STRIPE_RADII:
				batch.add_arc(Vector2.ZERO, radius * share, start + margin, start + width - margin, 11, PATTERN_COLOR, STRIPE_WIDTH)
		STARS:
			for spot: Vector2 in SPOTS:
				_add_star(batch, _spot_position(radius, start, width, spot), 6.0, Color(1, 1, 1, 0.38))


func _spot_position(radius: float, start: float, width: float, spot: Vector2) -> Vector2:
	return Vector2.from_angle(start + width * spot.x) * radius * spot.y


# Cinq branches autour d'un pentagone (une etoile n'est pas convexe)
func _add_star(batch: PolygonBatch, at: Vector2, size_px: float, color: Color) -> void:
	var core := PackedVector2Array()
	for k in 5:
		var before := at + Vector2.from_angle(-PI / 2.0 + PI * (2 * k - 1) / 5.0) * size_px * 0.45
		var after := at + Vector2.from_angle(-PI / 2.0 + PI * (2 * k + 1) / 5.0) * size_px * 0.45
		batch.add(PackedVector2Array([before, at + Vector2.from_angle(-PI / 2.0 + TAU * k / 5.0) * size_px, after]), color)
		core.append(before)
	batch.add(core, color)


# Scintillements des cases Legendary : chaque eclat a quatre branches grandit et palit
func _draw_sparkles() -> void:
	var radius := wheel_radius()
	if radius <= 0.0:
		return
	var now := _now()
	for i in segments.size():
		if pattern_for(segments[i]) != SPARKLES:
			continue
		for k in SPOTS.size():
			var level := sparkle_level(k, now)
			if level > 0.05:
				_add_sparkle(_spot_position(radius, _still_start(i), _slice_width(), SPOTS[k]), 4.0 + 5.0 * level,
					Color(1, 1, 0.9, 0.85 * level))
	_sparkle_batch.flush(_sparkles)


# Attache a sa case (son calque tourne avec la roue), mais toujours droit
func _add_sparkle(at: Vector2, size_px: float, color: Color) -> void:
	var thin := size_px * 0.22
	_sparkle_batch.transform = Transform2D(-angle, at)
	_sparkle_batch.add(PackedVector2Array([Vector2(0, -size_px), Vector2(thin, 0), Vector2(0, size_px), Vector2(-thin, 0)]), color)
	_sparkle_batch.add(PackedVector2Array([Vector2(-size_px, 0), Vector2(0, -thin), Vector2(size_px, 0), Vector2(0, thin)]), color)


# Angle a l'ecran du reflet commun : il tourne avec la roue, a SHINE_SPEED de plus
func shine_angle() -> float:
	return -PI / 2.0 + angle + fposmod(_now() * SHINE_SPEED, TAU)


# Le reflet balaie toute la roue : un secteur clair, plus vif au milieu et vers le bord. Dessine
# autour de l'angle 0, son calque le fait tourner
func _draw_shine() -> void:
	var radius := wheel_radius()
	if radius <= 0.0:
		return
	var batch := PolygonBatch.new()
	var steps := 8
	for s in steps:
		var a := -SHINE_WIDTH / 2.0 + SHINE_WIDTH * s / steps
		var b := -SHINE_WIDTH / 2.0 + SHINE_WIDTH * (s + 1) / steps
		batch.add_tinted(PackedVector2Array([
			Vector2.from_angle(a) * radius * 0.25, Vector2.from_angle(a) * radius,
			Vector2.from_angle(b) * radius, Vector2.from_angle(b) * radius * 0.25]),
			PackedColorArray([
			Color(1, 1, 1, _shine_alpha(a) * 0.1), Color(1, 1, 1, _shine_alpha(a)),
			Color(1, 1, 1, _shine_alpha(b)), Color(1, 1, 1, _shine_alpha(b) * 0.1)]))
	batch.flush(_shine)


func _shine_alpha(from_middle: float) -> float:
	return SHINE_ALPHA * clampf(1.0 - absf(from_middle) / (SHINE_WIDTH / 2.0), 0.0, 1.0)


# Biseau (un liseré clair sous le bord, une ombre autour du moyeu) et separateurs ombres
func _draw_lines() -> void:
	var radius := wheel_radius()
	if radius <= 0.0:
		return
	var batch := PolygonBatch.new()
	batch.add_arc(Vector2.ZERO, radius - 3.0, 0.0, TAU, 159, Color(1, 1, 1, 0.22), 4.0)
	batch.add_arc(Vector2.ZERO, radius * HUB_SHARE + 8.0, 0.0, TAU, 63, Color(0, 0, 0, 0.14), 10.0)
	for i in segments.size():
		var direction := Vector2.from_angle(_still_start(i))
		var normal := direction.orthogonal() * 1.5
		batch.add_line(normal, normal + direction * radius, SEPARATOR_SHADOW, 3.0)
		batch.add_line(Vector2.ZERO, direction * radius, SEPARATOR_COLOR, 2.0)
	batch.add_arc(Vector2.ZERO, radius, 0.0, TAU, 159, RIM_DARK, 2.5)
	batch.flush(_lines)


# Ronds blancs sous les icones
func _draw_plates() -> void:
	var radius := wheel_radius()
	if radius <= 0.0:
		return
	var batch := PolygonBatch.new()
	var colors := colors_for(segments)
	for i in segments.size():
		var fade := slice_fade(i)
		if fade > 0.0:
			var at := Vector2.from_angle(slice_start(i) + _slice_width() / 2.0) * radius * ICON_AT
			_add_icon_plate(batch, at, colors[i], segments[i].get("owned", false), fade)
	batch.flush(_plates)


# Rond blanc sous l'icone, cercle a la couleur de la case, relief en bas ; une tenue gagnee a un rond
# gris et une coche verte
func _add_icon_plate(batch: PolygonBatch, at: Vector2, color: Color, owned: bool, alpha := 1.0) -> void:
	batch.add_disc(at + Vector2(1.5, 2.5), ICON_RADIUS + 2.0, Color(0, 0, 0, 0.18 * alpha))
	batch.add_disc(at, ICON_RADIUS + 2.0, Color(color.darkened(0.3), alpha))
	batch.add_disc(at, ICON_RADIUS, Color(Color(0.92, 0.92, 0.9) if owned else Color.WHITE, alpha))
	batch.add_arc(at, ICON_RADIUS - 1.5, PI * 0.15, PI * 0.85, 15, Color(0, 0, 0, 0.08 * alpha), 3.0)
	if owned:
		var badge := at + Vector2(ICON_RADIUS - 2.0, -ICON_RADIUS * 0.45)
		batch.add_disc(badge, 9.0, Color(CHECK_COLOR, alpha))
		batch.add_line(badge + Vector2(-4.5, 0), badge + Vector2(-1.5, 3.5), Color(1, 1, 1, alpha), 2.0)
		batch.add_line(badge + Vector2(-1.5, 3.5), badge + Vector2(4.5, -3.5), Color(1, 1, 1, alpha), 2.0)


# Ampoules fixes sur le bord : vagues au repos, chenillard pendant la rotation
func _draw_bulbs() -> void:
	var radius := wheel_radius()
	if radius <= 0.0:
		return
	var now := _now()
	for i in BULBS:
		var at := Vector2.from_angle(-PI / 2.0 + TAU * i / BULBS) * (radius + RIM_WIDTH / 2.0)
		var level := bulb_level(i, now, spinning)
		_light_batch.add_disc(at, 4.0 + 3.0 * level, Color(BULB_ON, 0.4 * level), BULB_SEGMENTS)
		_light_batch.add_disc(at, 3.4, BULB_OFF.lerp(BULB_ON, level), BULB_SEGMENTS)
		_light_batch.add_disc(at + Vector2(-1, -1), 1.2, Color(1, 1, 1, 0.8 * level), BULB_SEGMENTS)
	_light_batch.flush(_lights)


# Eclat qui court sur la moitie haute du bord dore, au repos : une trainee derriere l'angle 0, que son
# calque fait tourner et palir
func _draw_glint() -> void:
	var radius := wheel_radius()
	if radius <= 0.0:
		return
	var batch := PolygonBatch.new()
	var steps := 8
	for s in steps:
		batch.add_arc(Vector2.ZERO, radius + RIM_WIDTH * 0.55, -GLINT_LENGTH * float(s + 1) / steps, -GLINT_LENGTH * float(s) / steps,
			3, Color(1, 1, 0.95, 0.9 * (1.0 - float(s) / steps)), RIM_WIDTH * 0.5)
	batch.flush(_glint)


# Moyeu en dome (dans le plan de la roue) : plus clair en haut a gauche, un reflet, et « HR » droit
func _draw_hub() -> void:
	var radius := wheel_radius()
	if radius <= 0.0:
		return
	var batch := PolygonBatch.new()
	batch.transform = _face(0.0)
	var hub := radius * HUB_SHARE
	batch.add_disc(Vector2(0, 5), hub + 3.0, Color(0, 0, 0, 0.25))
	batch.add_disc(Vector2.ZERO, hub + 3.0, RIM_DARK)
	var points := PackedVector2Array([Vector2(-hub * 0.3, -hub * 0.35)])
	var tints := PackedColorArray([RIM_LIGHT])
	for s in 49:
		points.append(Vector2.from_angle(TAU * s / 48.0) * hub)
		tints.append(RIM_COLOR.darkened(0.15))
	batch.add_tinted(points, tints)
	batch.add_arc(Vector2.ZERO, hub * 0.75, 0.0, TAU, 47, Color(RIM_DARK, 0.7), 2.0)
	batch.add_disc(Vector2(-hub * 0.62, -hub * 0.5), hub * 0.1, Color(1, 1, 0.95, 0.5))
	batch.flush(_hub)
	_draw_hub_text(wheel_center(), radius)


# « HR » droit sur le moyeu ; roue coupee par le bas : le texte remonte dans la moitie visible
func _draw_hub_text(center: Vector2, radius: float) -> void:
	var hub := radius * HUB_SHARE
	var font := get_theme_font("font", "Label")
	var size_px := int(hub * (0.5 if top_only else 0.8))
	# Assez haut pour passer au-dessus de l'estrade qui cache le bas de la roue
	var baseline := -hub * TILT * 0.42 if top_only else font.get_ascent(size_px) / 2.0 - 2.0
	var text_width := font.get_string_size("HR", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	_hub.draw_string(font, center + Vector2(-text_width / 2.0, baseline), "HR",
		HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, RIM_DARK)


# Aiguille au-dessus de la roue, pointe vers le bas, pivot en haut (a l'origine de son calque, qui la
# fait basculer a gauche quand une case passe)
func _draw_pointer() -> void:
	var radius := wheel_radius()
	if radius <= 0.0:
		return
	# La pointe passe la tranche et le bord, et touche les cases
	var length := wheel_center().y - radius * TILT + 10.0 - pointer_pivot().y
	var left := Vector2(-12, 0)
	var right := Vector2(12, 0)
	var tip := Vector2(0, length)
	var batch := PolygonBatch.new()
	batch.add(PackedVector2Array([left + Vector2(2, 3), right + Vector2(2, 3), tip + Vector2(2, 3)]), Color(0, 0, 0, 0.3))
	batch.add(PackedVector2Array([left, right, tip]), POINTER_COLOR)
	# Moitie gauche plus claire : l'aiguille a deux faces
	batch.add(PackedVector2Array([left, Vector2.ZERO, tip]), POINTER_COLOR.lightened(0.25))
	batch.flush(_pointer)
	_pointer.draw_polyline(PackedVector2Array([left, right, tip, left]), POINTER_COLOR.darkened(0.45), 2.0, true)


func _draw_pivot() -> void:
	if wheel_radius() <= 0.0:
		return
	var batch := PolygonBatch.new()
	batch.add_disc(Vector2.ZERO, 8.0, RIM_DARK)
	batch.add_disc(Vector2.ZERO, 6.0, RIM_COLOR)
	batch.add_disc(Vector2(-2, -2), 2.2, Color(1, 1, 0.9, 0.9))
	batch.flush(_pivot)
