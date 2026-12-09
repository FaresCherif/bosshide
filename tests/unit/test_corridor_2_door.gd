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
	assert_eq(segment.y, corridor.span().y)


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
