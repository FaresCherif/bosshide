class_name LevelBounds
extends RefCounted

# Les murs de gauche et de droite sont les bords du batiment : la camera ne montre
# rien au-dela (calculs sans l'arbre)


# Zoom de la camera du joueur : l'ecran montre 1152x648 / 1.5 du niveau
const CAMERA_ZOOM := 1.5

# Bande visible sous le sol : aucune, le sol est le bas de l'ecran
const CARPET_MARGIN := 0


# Montee de la camera quand le joueur est dans le couloir 2 : on voit son sol, et le haut du
# couloir 1 au premier plan
const CAMERA_LANE_2_RISE := 56


# Limite basse de la camera : juste sous le sol, pour ne pas montrer de grand vide ; plus haut
# dans le couloir 2
static func camera_bottom(floor_rect: Rect2, lane := LaneRules.Lane.LANE_1) -> int:
	var bottom := int(floor_rect.end.y) + CARPET_MARGIN
	return bottom - CAMERA_LANE_2_RISE if lane == LaneRules.Lane.LANE_2 else bottom


static func wall_rect(center: Vector2, size: Vector2) -> Rect2:
	return Rect2(center - size / 2.0, size)


# Largeur de la piece cachee derriere une porte : du bord droit de l'encadrement
# (cover_left, relatif a la porte) jusqu'au mur droit, jamais negative
static func door_cover_width(door_x: float, cover_left: float, right_wall_left: float) -> float:
	return maxf(0.0, right_wall_left - (door_x + cover_left))


# Limites horizontales de la camera : bord exterieur de chaque mur
static func camera_limits(left_wall: Rect2, right_wall: Rect2) -> Vector2i:
	return Vector2i(int(left_wall.position.x), int(right_wall.end.x))
