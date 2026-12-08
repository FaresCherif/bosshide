class_name Corridor2
extends Node2D

# Couloir 2, derriere une cloison basse de bureau, de x = 0 a length (local).
# On y passe (Haut) et on en revient (Bas) seulement devant une ouverture (passages, en x local) ;
# des cartons ferment les deux bouts. Le niveau trouve les couloirs par le groupe corridors_2.

const GROUP := "corridors_2"
const END_SIZE := Vector2(20, 120)
# Distance aux bouts du couloir ou s'arrete un manager du couloir 2 (les cartons et un peu d'air)
const END_MARGIN := Corridor2Visual.BOX_SIZE.x + 20.0

@export var length := 600.0
@export var passages := PackedFloat32Array([60.0])

@onready var _floor: Corridor2Visual = $Fond
@onready var _partition: Corridor2Visual = $Cloison
@onready var _prompt: Label = $Touche


func _ready() -> void:
	add_to_group(GROUP)
	for visual: Corridor2Visual in [_floor, _partition]:
		visual.length = length
		visual.passages = passages
		visual.size = Vector2(length, 120)
	_add_end("BoutGauche", -END_SIZE.x / 2.0)
	_add_end("BoutDroit", length + END_SIZE.x / 2.0)


# Les cartons des bouts ne bloquent que le joueur du couloir 2 (calque des bouts de couloir)
func _add_end(end_name: String, x: float) -> void:
	var body := StaticBody2D.new()
	body.name = end_name
	body.collision_layer = LaneRules.bit(LaneRules.CORRIDOR_END_LAYER)
	body.collision_mask = 0
	body.position = Vector2(x, LaneRules.LANE_2_Y - 13.0)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = END_SIZE
	shape.shape = rect
	body.add_child(shape)
	add_child(body)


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
