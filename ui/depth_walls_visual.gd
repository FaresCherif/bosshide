class_name DepthWalls
extends Node2D

# Murs en profondeur (affichage seulement), ajoutes par le niveau : la face interieure des murs du
# batiment et des murs des portes, qui fuit du couloir 1 jusqu'au mur du fond, et les murs du
# couloir 2 (face avant et face de cote). Ils ferment les deux couloirs et cachent ce qui est au
# fond derriere un mur (un manager dans une piece sombre ne depasse pas a cote du cache).
# view_x : centre de l'ecran, d'ou l'on voit les faces (DepthRules.side_face).
# Deux noeuds se partagent chaque face, coupee au plan du couloir 2 : la partie avant (FRONT, z -1,
# devant le couloir 2, derriere le couloir 1) et celle du fond (BACK, z -3, sur la moquette du
# couloir 2, derriere ce qui y marche), pour qu'un joueur du couloir 2 le long d'un mur reste devant.

const TOP_Y := -900.0
const FACE := Color(0.42, 0.42, 0.45, 1)
const FACE_DARK := Color(0.36, 0.36, 0.39, 1)
const EDGE := Color(0.3, 0.3, 0.33, 1)
const LANE_2_WALL := Color(0.48, 0.48, 0.5, 1)
# Moitie de la largeur d'une porte (son mur) et haut de son encadrement
const DOOR_HALF_WIDTH := 26.0
const DOOR_TOP_Y := -100.0
const FRONT_Z := -1
const BACK_Z := -3

enum Part { FRONT, BACK }

var part := Part.FRONT:
	set(value):
		part = value
		z_index = FRONT_Z if part == Part.FRONT else BACK_Z
		queue_redraw()

# Bords interieurs des murs du batiment (x du niveau)
var building := Vector2(-600, 600):
	set(value):
		building = value
		queue_redraw()
# Portes du niveau (noeuds avec is_open()) : leur mur coupe les deux couloirs
var doors: Array = []
# Murs du couloir 2 (milieux, x du niveau)
var lane_2_walls: Array = []:
	set(value):
		lane_2_walls = value
		queue_redraw()
var view_x := 0.0:
	set(value):
		if is_equal_approx(view_x, value):
			return
		view_x = value
		queue_redraw()
var _open_doors := []


func _ready() -> void:
	z_index = FRONT_Z if part == Part.FRONT else BACK_Z


# Une porte qui s'ouvre ne garde que le mur au-dessus de son encadrement
func _process(_delta: float) -> void:
	var open_doors := doors.filter(func(door: Node) -> bool: return door.is_open())
	if open_doors != _open_doors:
		_open_doors = open_doors
		queue_redraw()


func _draw() -> void:
	_draw_face(_face(building.x, true, DepthRules.LANE_1_PARALLAX))
	_draw_face(_face(building.y, false, DepthRules.LANE_1_PARALLAX))
	for door: Node2D in doors:
		var open: bool = door.is_open()
		for edge: float in [door.position.x - DOOR_HALF_WIDTH, door.position.x + DOOR_HALF_WIDTH]:
			var faces_right := edge > door.position.x
			var face := _face(edge, faces_right, DepthRules.LANE_1_PARALLAX)
			_draw_face(_lintel(face) if open else face)
	for x: float in lane_2_walls:
		_draw_lane_2_wall(x)


# La part de la face que dessine ce noeud : de front au couloir 2, ou du couloir 2 au fond
func _face(edge: float, faces_right: bool, front: float) -> PackedVector2Array:
	if part == Part.FRONT:
		return DepthRules.side_face(edge, faces_right, view_x, TOP_Y, front, DepthRules.LANE_2_PARALLAX)
	return DepthRules.side_face(edge, faces_right, view_x, TOP_Y, DepthRules.LANE_2_PARALLAX, DepthRules.BACK_PARALLAX)


func _draw_face(points: PackedVector2Array) -> void:
	if points.size() < 3:
		return
	draw_colored_polygon(points, FACE)
	# Arete avant du mur, seulement sur la partie avant (pas de trait a la coupure du couloir 2)
	if part == Part.FRONT:
		draw_line(points[0], points[points.size() - 1], EDGE, 2.0)


# Porte ouverte : seule la partie au-dessus de l'encadrement reste
func _lintel(face: PackedVector2Array) -> PackedVector2Array:
	if face.size() < 2:
		return face
	return PackedVector2Array([face[0], face[1], Vector2(face[1].x, DOOR_TOP_Y), Vector2(face[0].x, DOOR_TOP_Y)])


# Mur du couloir 2 : du mur du fond jusque derriere la cloison basse, et jusqu'au plafond. La face
# avant est dans la partie avant, la face de cote tournee vers le centre de l'ecran dans les deux.
func _draw_lane_2_wall(x: float) -> void:
	var half := Corridor2.WALL_WIDTH / 2.0
	var front := DepthRules.PARTITION_BACK_PARALLAX
	var edge := x + half if view_x > x else x - half
	var side := _face(edge, view_x > x, front)
	if side.size() >= 3:
		draw_colored_polygon(side, FACE_DARK)
	if part == Part.BACK:
		return
	var left := DepthRules.project(x - half, view_x, front)
	var right := DepthRules.project(x + half, view_x, front)
	draw_rect(Rect2(left, TOP_Y, right - left, DepthRules.LANE_1_FEET_Y - TOP_Y), LANE_2_WALL)
	draw_line(Vector2(left, TOP_Y), Vector2(left, DepthRules.LANE_1_FEET_Y), EDGE, 2.0)
	draw_line(Vector2(right, TOP_Y), Vector2(right, DepthRules.LANE_1_FEET_Y), EDGE, 2.0)
