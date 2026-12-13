class_name LineOfSight
extends RefCounted

# Un manager ne voit pas a travers une porte fermee : seule la position horizontale compte,
# puisque tout le monde est sur le meme sol.


# Vrai si une porte fermee se trouve entre celui qui regarde et sa cible. Un manager arrete
# sur la porte (attire au digicode) est encore derriere elle : sa position compte comme cachee.
static func blocked(viewer_x: float, target_x: float, closed_doors_x: Array) -> bool:
	return closed_doors_x.any(func(x: float) -> bool:
		return x != target_x and (x - viewer_x) * (x - target_x) <= 0.0)


# Positions des portes encore fermees ; une porte n'a besoin que de is_open()
static func closed_doors_x(doors: Array) -> Array:
	return doors.filter(func(door: Node2D) -> bool: return not door.is_open()).map(
		func(door: Node2D) -> float: return door.global_position.x)


# Ou s'arrete un manager attire de from_x vers target_x : il ne traverse pas une porte fermee
# et reste a margin de la premiere sur son chemin, de son cote (dans la piece noire)
static func attraction_stop(from_x: float, target_x: float, closed_doors_x: Array, margin: float) -> float:
	var stop := target_x
	var nearest := INF
	for x: float in closed_doors_x:
		var on_the_way := x != from_x and (x - from_x) * (x - target_x) <= 0.0
		if on_the_way and absf(x - from_x) < nearest:
			nearest = absf(x - from_x)
			stop = x + signf(from_x - x) * margin
	return stop


# Vrai si un mur (de x a x) se trouve entre celui qui regarde et sa cible : dans le couloir 2, les murs
# des portes (ouvertes ou non), ceux du couloir 2 et celui des toilettes
static func walled(viewer_x: float, target_x: float, walls: Array) -> bool:
	var near := minf(viewer_x, target_x)
	var far := maxf(viewer_x, target_x)
	return walls.any(func(wall: Vector2) -> bool: return wall.y > near and wall.x < far)


# Portee de la vue depuis x, vers la gauche (direction -1) ou la droite (1) : elle s'arrete au premier mur
static func reach(x: float, direction: float, length: float, walls: Array) -> float:
	var result := length
	for wall: Vector2 in walls:
		var distance := (wall.x - x) if direction > 0.0 else (x - wall.y)
		if distance >= 0.0:
			result = minf(result, distance)
	return result


static func can_see(viewer: Node2D, target: Node2D, doors: Array) -> bool:
	return not blocked(viewer.global_position.x, target.global_position.x, closed_doors_x(doors))
