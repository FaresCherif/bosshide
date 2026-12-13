extends GutTest

# Le mur d'une porte traverse toute la profondeur : ouverte, la porte laisse passer le couloir 1
# seulement. Au niveau 5, la salle de depart n'a pas de couloir 2 (mur plein).
const LEVEL_PATH := "res://levels/level_05.tscn"


func after_each() -> void:
	Input.action_release("move_left")


func _pressed(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _add_level() -> Node:
	var level: Node = add_child_autofree(load(LEVEL_PATH).instantiate())
	await wait_physics_frames(2)
	for manager: Node in get_tree().get_nodes_in_group("managers"):
		manager.process_mode = Node.PROCESS_MODE_DISABLED
	return level


func test_porte_ouverte_le_couloir_2_reste_ferme_par_son_mur() -> void:
	var level: Node = await _add_level()
	var door: Node2D = level.get_node("PorteDigicode")
	door.open()
	var player: Node2D = level.get_node("Player")
	var corridor: Corridor2 = level.get_node("Couloir2")
	var passage: float = corridor.passages_x().filter(func(x: float) -> bool: return x > door.position.x)[0]
	player.position.x = passage
	await wait_physics_frames(3)
	level._unhandled_input(_pressed("move_up"))
	await wait_seconds(LaneRules.SWITCH_DURATION + 0.1)
	assert_eq(player.lane(), LaneRules.Lane.LANE_2, "Le joueur est au couloir 2")
	Input.action_press("move_left")
	await wait_physics_frames(150)
	Input.action_release("move_left")
	assert_gt(player.position.x, door.position.x + DepthWalls.DOOR_HALF_WIDTH, "Au couloir 2, le mur de la porte ouverte arrete le joueur")


func test_le_couloir_2_est_coupe_aux_portes() -> void:
	var level: Node = await _add_level()
	var door: Node2D = level.get_node("PorteDigicode")
	var corridor: Corridor2 = level.get_node("Couloir2")
	var segment := corridor.segment_span(door.position.x + 100.0)
	assert_eq(segment.x, door.position.x + DepthWalls.DOOR_HALF_WIDTH, "La portion du couloir 2 commence au mur de la porte")
	# Elle s'arrete au mur des toilettes, ou est prise la porte des toilettes
	var goal: Node2D = level.get_node("Arrivee")
	assert_eq(segment.y, goal.position.x + (goal.get_node("Visuel") as Control).offset_left, "La portion s'arrete au mur des toilettes")


# Dans l'encadrement de la porte ouverte, on voit le mur, du linteau au sol (pas de trou)
func test_porte_ouverte_on_voit_le_mur_derriere() -> void:
	var level: Node = await _add_level()
	var door: Node2D = level.get_node("PorteDigicode")
	var walls: DepthWalls = level.get_node("MursProfondeur")
	assert_true(walls.doors.has(door))
	door.open()
	await wait_process_frames(2)
	# Vue centree sur la porte (le fond de l'ouverture est en perspective autour du centre de l'ecran)
	walls.view_x = door.position.x
	var behind: Rect2 = walls.doorway_rect(door)
	assert_lt(behind.position.x, door.position.x, "Le fond de l'ouverture couvre la porte")
	assert_gt(behind.end.x, door.position.x)
	assert_almost_eq(behind.position.y, DepthWalls.DOOR_TOP_Y, 0.01, "Du linteau...")
	assert_almost_eq(behind.end.y, DepthRules.LANE_1_FEET_Y, 0.01, "...jusqu'au sol du couloir 1")


# Ouverte, l'encadrement montre le mur, et le battant tourne vers nous a droite, vu de biais
func test_le_battant_ouvert_depasse_vers_nous() -> void:
	var level: Node = await _add_level()
	var door: Node2D = level.get_node("PorteDigicode")
	door.open()
	var visual: DoorVisual = door.get_node("Visuel")
	var frame := visual.frame_rect()
	var leaf := DoorVisual.open_leaf(frame)
	assert_eq(leaf.size(), 4)
	assert_eq(leaf[0].x, frame.end.x, "Les gonds sont au montant droit")
	assert_gt(leaf[1].x, frame.end.x, "Le battant depasse a droite de l'encadrement")
	assert_lte(leaf[1].x - frame.end.x, DoorVisual.LEAF_SWING, "Vu de biais : etroit")
	assert_lt(leaf[1].y, leaf[0].y, "Plus pres de nous, son bord libre est plus grand en haut")
	assert_gt(leaf[2].y, leaf[3].y, "Et en bas")


# Vue de cote : ouverte, plus d'encadrement ni de contour, juste un trait gris la ou le battant est fixe
func test_la_porte_ouverte_n_a_plus_qu_un_trait() -> void:
	var level: Node = await _add_level()
	var door: Node2D = level.get_node("PorteDigicode")
	door.open()
	var visual: DoorVisual = door.get_node("Visuel")
	var frame := visual.frame_rect()
	assert_eq(DoorVisual.frame_rects(frame, true).size(), 0, "Plus d'encadrement peint")
	var line := DoorVisual.hinge_line(frame)
	assert_eq(line.size(), 2, "Un seul trait, pas de contour")
	assert_eq(line[0], Vector2(frame.end.x, frame.position.y), "Du haut de la porte...")
	assert_eq(line[1], frame.end, "...au sol, la ou le battant est fixe")
	assert_eq(DoorVisual.open_leaf(frame)[0].x, line[0].x, "Le battant part de ce trait")
	assert_gt(DoorVisual.HINGE_LINE_COLOR.get_luminance(), 0.25, "Gris beton, pas noir")
	assert_lt(DoorVisual.OUTLINE_WIDTH, DoorVisual.JAMB, "Un trait fin")
