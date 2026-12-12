@tool
class_name OutfitPortrait
extends Control

# Portrait en couleur d'une tenue : l'image de face du joueur dans cette tenue (Fabrique a collegues).
# En rond (round), la tete et les epaules sont decoupees dans un disque, comme sur les cases de la roue ;
# sinon le personnage entier tient dans le noeud, devant un disque de couleur backdrop.

# Image de face utilisee pour le portrait
const FRONT_FRAME := "walk_front_0.svg"
# Partie de l'image (en pixels de la texture) gardee dans le rond : la tete et les epaules, coiffes
# et antennes comprises
const HEAD_CROP := Rect2(17, 4, 117, 117)
const SEGMENTS := 40
const RING_COLOR := Color(0, 0, 0, 0.25)

@export var icon_id := "classic":
	set(value):
		icon_id = value
		_texture = load(portrait_path(value))
		queue_redraw()
@export var round := true:
	set(value):
		round = value
		queue_redraw()
@export var backdrop := Color(0, 0, 0, 0):
	set(value):
		backdrop = value
		queue_redraw()

var _texture: Texture2D = load(portrait_path("classic"))


static func portrait_path(id: String) -> String:
	return PlayerLook.folder(id) + FRONT_FRAME


# Disque de rayon radius autour de center, et les coordonnees de texture (0 a 1) qui y placent crop
static func disc(center: Vector2, radius: float, crop: Rect2, texture_size: Vector2, segments := SEGMENTS) -> Array:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in segments:
		var direction := Vector2.from_angle(TAU * i / segments)
		points.append(center + direction * radius)
		var texel := crop.get_center() + direction * crop.size / 2.0
		uvs.append(texel / texture_size)
	return [points, uvs]


# Rectangle ou dessiner le personnage entier : il tient dans area, centre, sans deformation
static func fit(area: Vector2, texture_size: Vector2) -> Rect2:
	var scale := minf(area.x / texture_size.x, area.y / texture_size.y)
	var drawn := texture_size * scale
	return Rect2((area - drawn) / 2.0, drawn)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	if _texture == null:
		return
	var texture_size := _texture.get_size()
	if round:
		var radius := minf(size.x, size.y) / 2.0
		var shape := disc(size / 2.0, radius, HEAD_CROP, texture_size)
		draw_polygon(shape[0], PackedColorArray([Color.WHITE]), shape[1], _texture)
		draw_arc(size / 2.0, radius, 0.0, TAU, SEGMENTS, RING_COLOR, 1.5, true)
		return
	var rect := fit(size, texture_size)
	if backdrop.a > 0.0:
		draw_circle(size / 2.0, minf(size.x, size.y) * 0.46, backdrop)
	draw_texture_rect(_texture, rect, false)
