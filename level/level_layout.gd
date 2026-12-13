class_name LevelLayout
extends RefCounted

# Lit dans une scene de niveau ce que DifficultyEstimate compte : depart, arrivee, limite de temps,
# Boss, patrouilles et RH du chemin obligatoire (couloir 1), obstacles optionnels.
# Fonctionne aussi sur une scene instanciee hors de l'arbre.


static func read(level: Node) -> Dictionary:
	var layout := {
		"start_x": _x_in(level, level.get_node("Player")),
		"goal_x": _x_in(level, level.get_node("Arrivee")),
		"time_limit": level.time_limit,
		"bosses": [],
		"patrols": [],
		"hr": 0,
		"key": level.has_node("Cle"),
		"keypad": level.has_node("PostIt"),
		"colleague": level.has_node("Collegue"),
	}
	for node in level.find_children("*", "", true, false):
		if not node.is_in_group("managers"):
			continue
		if node.is_in_group("hr_managers"):
			if node.lane == LaneRules.Lane.LANE_1:
				layout["hr"] += 1
		elif node.is_in_group("patrolling_managers"):
			if node.lane == LaneRules.Lane.LANE_1:
				layout["patrols"].append({"left": node.left_limit, "right": node.right_limit, "speed": node.speed})
		else:
			layout["bosses"].append({
				"sector_duration": node.sector_duration,
				"facing_duration": node.facing_duration,
				"back_duration": node.back_duration,
			})
	return layout


# Abscisse d'un noeud dans le repere du niveau, sans passer par l'arbre de scene
static func _x_in(level: Node, node: Node) -> float:
	var x := 0.0
	while node != level and node != null:
		if node is Node2D:
			x += (node as Node2D).position.x
		node = node.get_parent()
	return x
