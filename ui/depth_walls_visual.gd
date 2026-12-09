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
# Mur plein des portions du couloir 2 sans ouverture : beton, plinthe et joints de banches
const SOLID := Color(0.5, 0.5, 0.52, 1)
const SOLID_SEAM := Color(0.44, 0.44, 0.47, 1)
const SKIRTING := Color(0.28, 0.28, 0.31, 1)
# Fond d'une porte ouverte : le mur de la porte vu dans son epaisseur, plus sombre
const DOORWAY := Color(0.4, 0.4, 0.43, 1)
const DOORWAY_SHADE := Color(0, 0, 0, 0.25)
const SKIRTING_HEIGHT := 10.0
const SEAM_SPACING := 160.0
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
# Portions du couloir 2 sans ouverture (de x a x, x du niveau) : un mur plein jusqu'au plafond, a la
# place de la cloison basse et du couloir (LaneRules.closed_portions)
var solid_spans: Array[Vector2] = []:
	set(value):
		solid_spans = value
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


# Une porte qui s'ouvre montre le fond de son ouverture
func _process(_delta: float) -> void:
	var open_doors := doors.filter(func(door: Node) -> bool: return door.is_open())
	if open_doors != _open_doors:
		_open_doors = open_doors
		queue_redraw()


func _draw() -> void:
	_draw_face(_face(building.x, true, DepthRules.LANE_1_PARALLAX))
	_draw_face(_face(building.y, false, DepthRules.LANE_1_PARALLAX))
	for door: Node2D in doors:
		# Le mur d'une porte traverse toute la profondeur : ses faces restent entieres, porte ouverte
		# comprise, et par l'ouverture on voit ce mur qui continue (seul le couloir 1 y passe)
		if part == Part.FRONT and door.is_open():
			_draw_doorway(door)
		for edge: float in [door.position.x - DOOR_HALF_WIDTH, door.position.x + DOOR_HALF_WIDTH]:
			_draw_face(_face(edge, edge > door.position.x, DepthRules.LANE_1_PARALLAX))
	for x: float in lane_2_walls:
		_draw_lane_2_wall(x)
	if part == Part.FRONT:
		for span: Vector2 in solid_spans:
			_draw_solid(span)


# Mur plein, juste derriere le couloir 1 (au plan de l'arriere de la cloison) : il cache le couloir 2
# et le fond, et garde les faces des murs voisins entre le couloir 1 et lui
func _draw_solid(span: Vector2) -> void:
	var front := DepthRules.PARTITION_BACK_PARALLAX
	var left := DepthRules.project(span.x, view_x, front)
	var right := DepthRules.project(span.y, view_x, front)
	var bottom := DepthRules.LANE_1_FEET_Y
	draw_rect(Rect2(left, TOP_Y, right - left, bottom - TOP_Y), SOLID)
	var y := bottom - SKIRTING_HEIGHT - SEAM_SPACING
	while y > TOP_Y:
		draw_line(Vector2(left, y), Vector2(right, y), SOLID_SEAM, 2.0)
		y -= SEAM_SPACING
	draw_rect(Rect2(left, bottom - SKIRTING_HEIGHT, right - left, SKIRTING_HEIGHT), SKIRTING)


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


# Fond d'une porte ouverte : le mur de la porte, juste derriere le couloir 1, du linteau au sol
func doorway_rect(door: Node2D) -> Rect2:
	var front := DepthRules.PARTITION_BACK_PARALLAX
	var left := DepthRules.project(door.position.x - DOOR_HALF_WIDTH, view_x, front)
	var right := DepthRules.project(door.position.x + DOOR_HALF_WIDTH, view_x, front)
	return Rect2(left, DOOR_TOP_Y, right - left, DepthRules.LANE_1_FEET_Y - DOOR_TOP_Y)


func _draw_doorway(door: Node2D) -> void:
	var rect := doorway_rect(door)
	draw_rect(rect, DOORWAY)
	# Ombre du linteau en haut et plinthe en bas : un passage dans l'epaisseur du mur
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 12)), DOORWAY_SHADE)
	draw_rect(Rect2(rect.position.x, rect.end.y - SKIRTING_HEIGHT, rect.size.x, SKIRTING_HEIGHT), SKIRTING)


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
