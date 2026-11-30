class_name LineOfSight
extends RefCounted

# Un manager ne voit pas a travers une porte fermee : seule la position horizontale compte,
# puisque tout le monde est sur le meme sol.


# Vrai si une porte fermee se trouve strictement entre celui qui regarde et sa cible
# (un manager venu jusqu'a la porte voit devant lui)
static func blocked(viewer_x: float, target_x: float, closed_doors_x: Array) -> bool:
	var left := minf(viewer_x, target_x)
	var right := maxf(viewer_x, target_x)
	return closed_doors_x.any(func(x: float) -> bool: return x > left and x < right)


# Positions des portes encore fermees ; une porte n'a besoin que de is_open()
static func closed_doors_x(doors: Array) -> Array:
	return doors.filter(func(door: Node2D) -> bool: return not door.is_open()).map(
		func(door: Node2D) -> float: return door.global_position.x)


static func can_see(viewer: Node2D, target: Node2D, doors: Array) -> bool:
	return not blocked(viewer.global_position.x, target.global_position.x, closed_doors_x(doors))
