class_name Corridor2
extends Node2D

# Couloir 2, derriere une cloison basse de bureau, de x = 0 a length (local) : il va d'un mur du
# batiment a l'autre, comme le couloir 1, et les portes le coupent (leurs murs bloquent les deux
# couloirs). On y passe (Haut) et on en revient (Bas) seulement devant une ouverture (passages, en x
# local). Des murs du couloir 2 (walls, x local) ne bloquent que lui (le niveau 10, derriere la
# collegue). Le niveau trouve les couloirs par le groupe corridors_2.

const GROUP := "corridors_2"
# Mur du couloir 2 : epaisseur, et hauteur de son corps (il ne bloque que le joueur du couloir 2)
const WALL_WIDTH := 24.0
const WALL_BODY_HEIGHT := 120.0
# Distance a un mur ou s'arrete un manager du couloir 2
const END_MARGIN := 40.0

@export var length := 600.0
@export var passages := PackedFloat32Array([60.0])
@export var walls := PackedFloat32Array()

# Murs des portes (de x a x, x du niveau), donnes par le niveau : ils traversent toute la profondeur,
# donc ils coupent le couloir 2 meme porte ouverte (seul le couloir 1 passe par la porte)
var _door_walls: Array[Vector2] = []

@onready var _floor: Corridor2Visual = $Fond
@onready var _partition: Corridor2Visual = $Cloison
@onready var _prompt: Label = $Touche


func _ready() -> void:
	add_to_group(GROUP)
	for visual: Corridor2Visual in [_floor, _partition]:
		visual.length = length
		visual.passages = passages
		visual.size = Vector2(length, 120)
	for i in walls.size():
		_add_wall("Mur%d" % (i + 1), walls[i])


# Un mur du couloir 2 ne bloque que le joueur qui y est (calque des bouts de couloir)
func _add_wall(wall_name: String, x: float, width := WALL_WIDTH) -> void:
	var body := StaticBody2D.new()
	body.name = wall_name
	body.collision_layer = LaneRules.bit(LaneRules.CORRIDOR_END_LAYER)
	body.collision_mask = 0
	body.position = Vector2(x, LaneRules.LANE_2_Y - 13.0)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, WALL_BODY_HEIGHT)
	shape.shape = rect
	body.add_child(shape)
	add_child(body)


# Murs du couloir 2, en x du niveau
func walls_x() -> Array:
	var result := []
	for x: float in walls:
		result.append(global_position.x + x)
	return result


# Donnes par le niveau : les murs de ses portes (de x a x, x du niveau) bloquent aussi le couloir 2,
# ouverts ou non
func set_door_walls(spans: Array) -> void:
	_door_walls.clear()
	for i in spans.size():
		var wall: Vector2 = spans[i]
		_door_walls.append(wall)
		_add_wall("MurPorte%d" % (i + 1), (wall.x + wall.y) / 2.0 - global_position.x, wall.y - wall.x)


# Murs qui coupent le couloir 2 (les siens et ceux des portes), de x a x en x du niveau
func blocks() -> Array[Vector2]:
	var result: Array[Vector2] = _door_walls.duplicate()
	for wall_x: float in walls_x():
		result.append(Vector2(wall_x - WALL_WIDTH / 2.0, wall_x + WALL_WIDTH / 2.0))
	return result


# Portion du couloir (entre ses bouts, ses murs et ceux des portes) qui contient x, en x du niveau
func segment_span(x: float) -> Vector2:
	var segment := span()
	for block: Vector2 in blocks():
		if block.y <= x:
			segment.x = maxf(segment.x, block.y)
		elif block.x >= x:
			segment.y = minf(segment.y, block.x)
	return segment


# Donne par le niveau : la cloison basse s'arrete aux portes (debut et fin en x du niveau), pour
# qu'une porte ouverte reste un vrai passage
func set_cuts(cuts: Array) -> void:
	var local: Array[Vector2] = []
	for cut: Vector2 in cuts:
		local.append(cut - Vector2.ONE * global_position.x)
	_partition.cuts = local


# Milieux des ouvertures, en x du niveau
func passages_x() -> Array:
	var result := []
	for middle: float in passages:
		result.append(global_position.x + middle)
	return result


# Debut et fin du couloir, en x du niveau
func span() -> Vector2:
	return Vector2(global_position.x, global_position.x + length)


# Touche dessinee au-dessus de l'ouverture la plus proche de x, a la hauteur y (au-dessus de la tete
# du joueur dans son couloir), ou cachee
func show_prompt(x: float, text: String, y := LaneRules.PROMPT_Y) -> void:
	var nearest := _nearest_passage(x)
	var was_hidden := not _prompt.visible or _prompt.text != text
	_prompt.text = text
	_prompt.size = Vector2(maxf(_prompt.custom_minimum_size.x, _prompt.get_minimum_size().x), _prompt.size.y)
	_prompt.position = Vector2(nearest - global_position.x - _prompt.size.x / 2.0, y)
	_prompt.pivot_offset = _prompt.size / 2.0
	_prompt.visible = true
	if was_hidden:
		UiFx.pop_in(_prompt)


# Appele par le niveau a chaque image avec le x du joueur : la moquette fuit vers lui, la cloison
# montre ses chants du bon cote
func set_view_x(ref_x: float) -> void:
	for visual: Corridor2Visual in [_floor, _partition]:
		visual.view_x = ref_x - global_position.x


func hide_prompt() -> void:
	_prompt.visible = false


func is_prompt_visible() -> bool:
	return _prompt.visible


func _nearest_passage(x: float) -> float:
	var best: float = passages_x()[0]
	for middle: float in passages_x():
		if absf(middle - x) < absf(best - x):
			best = middle
	return best
