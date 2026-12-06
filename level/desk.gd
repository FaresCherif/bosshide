extends Area2D

# Bureau ou le joueur se cache en travaillant (groupe "desks"). Sur une armoire a tiroirs,
# il fait semblant de chercher et le tiroir s'ouvre ; a son bureau perso, il tape au clavier.

@export var searching := true
# Couloir de l'armoire : une armoire du couloir 2 est a LaneRules.LANE_2_Y, plus petite, et ne
# reagit qu'au joueur de ce couloir
@export var lane := LaneRules.Lane.LANE_1


func _ready() -> void:
	collision_mask = LaneRules.layers(lane)
	if lane == LaneRules.Lane.LANE_2:
		z_index = LaneRules.LANE_2_Z_INDEX
		var visual := get_node_or_null("Visuel") as Control
		if visual != null:
			# Retrecit autour du bas de l'armoire, posee sur le sol du couloir 2
			visual.pivot_offset = Vector2(visual.size.x / 2.0, visual.size.y)
			visual.scale = Vector2.ONE * LaneRules.LANE_2_SCALE
			visual.modulate = LaneRules.LANE_2_TINT


# Appele par le niveau : le joueur travaille ici ou non
func set_in_use(in_use: bool) -> void:
	var visual := get_node_or_null("Visuel")
	if visual is FilingCabinetVisual:
		visual.open = in_use
