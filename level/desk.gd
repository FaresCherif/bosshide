extends Area2D

# Bureau ou le joueur se cache en travaillant (groupe "desks"). Sur une armoire a tiroirs,
# il fait semblant de chercher et le tiroir s'ouvre ; a son bureau perso, il tape au clavier.

@export var searching := true


# Appele par le niveau : le joueur travaille ici ou non
func set_in_use(in_use: bool) -> void:
	var visual := get_node_or_null("Visuel")
	if visual is FilingCabinetVisual:
		visual.open = in_use
