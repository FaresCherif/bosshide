class_name LaneRules
extends RefCounted

# Les deux couloirs du niveau : le couloir 1, le plus proche de l'ecran (la ligne de toujours), et le
# couloir 2, derriere les cloisons basses. Le Boss statique est encore derriere, a l'arriere-plan.
# Chaque couloir a son sol, ses armoires, sa patrouille et ses objets. Changer de couloir monte ou
# descend vraiment le corps du joueur (LANE_2_Y) et change ses calques de collision (ce qui le voit,
# ce qui le bloque) ; la camera le suit. Dans le couloir 2, tout le couloir 1 (cloison, armoires,
# bureau, cle, post-it, collegue, patrouille) devient transparent.

enum Lane { LANE_1, LANE_2 }

# Calques de collision (numeros de bits, a partir de 1)
const LANE_1_LAYER := 1
const LANE_2_LAYER := 2
# Bouts des couloirs 2 : ils ne bloquent que le joueur qui y est
const CORRIDOR_END_LAYER := 3

# Distance maximale entre le joueur et le milieu d'une ouverture de la cloison
const PASSAGE_REACH := 24.0
# Largeur d'une ouverture dans la cloison
const PASSAGE_WIDTH := 56.0
# Hauteur du corps dans le couloir 2 (0 dans le couloir 1) : ses pieds depassent la cloison basse
const LANE_2_Y := -104.0
# Haut de la moquette du couloir 2 (elle descend jusqu'au sol du couloir 1, derriere la cloison)
const LANE_2_FLOOR_TOP := -88.0
# Pieds du Boss statique, contre le mur du fond, derriere le couloir 2
const BOSS_FEET_Y := -88.0
# Touche d'une ouverture : au-dessus de la tete dans le couloir 1 ; depuis le couloir 2, dans
# l'ouverture de la cloison, en dessous (la ou l'on va, et loin des affiches au-dessus des tetes)
const PROMPT_Y := -150.0
const LANE_2_PROMPT_Y := -40.0
# Dessin du couloir 2 (joueur, armoires, patrouille, et le Boss au fond) : plus petit, moins eclaire
const LANE_2_SCALE := 0.75
const LANE_2_TINT := Color(0.7, 0.73, 0.82, 1)
# Profondeurs : couloir 1 (z 0), cloison basse (z -1), couloir 2 (z -2), fond du couloir 2
# (moquette, cartons, placard, trousseau : z -3), Boss statique a l'arriere-plan (BACKGROUND_Z_INDEX)
const LANE_2_Z_INDEX := -2
const BACKGROUND_Z_INDEX := -4
# Le temps de s'enfoncer dans une ouverture (ou d'en revenir) en quelques pas
const SWITCH_DURATION := 0.45
# Opacite du couloir 1 quand le joueur est dans le couloir 2 : on le voit a travers
const LANE_1_FADE := 0.4


static func bit(layer: int) -> int:
	return 1 << (layer - 1)


# Calque du corps du joueur : les zones du couloir 1 ne voient que LANE_1_LAYER
static func layers(lane: Lane) -> int:
	return bit(LANE_2_LAYER) if lane == Lane.LANE_2 else bit(LANE_1_LAYER)


# Ce qui bloque le joueur : murs et portes dans les deux couloirs, bouts du couloir 2 quand il y est
static func mask(lane: Lane) -> int:
	if lane == Lane.LANE_2:
		return bit(LANE_1_LAYER) | bit(CORRIDOR_END_LAYER)
	return bit(LANE_1_LAYER)


static func lane_y(lane: Lane) -> float:
	return LANE_2_Y if lane == Lane.LANE_2 else 0.0


# Hauteur de la touche d'une ouverture selon le couloir du joueur
static func prompt_y(lane: Lane) -> float:
	return LANE_2_PROMPT_Y if lane == Lane.LANE_2 else PROMPT_Y


# Une patrouille du couloir 2 ne quitte pas son couloir (span : debut et fin en x)
static func clamp_to_span(x: float, span: Vector2, margin: float) -> float:
	return clampf(x, span.x + margin, span.y - margin)


# Deux zones surveillees peuvent se croiser en x si elles ne voient aucun couloir commun
static func watched_lanes_overlap(a_lanes: Array, b_lanes: Array) -> bool:
	return a_lanes.any(func(lane: Lane) -> bool: return lane in b_lanes)


static func passage_in_reach(x: float, passages_x: Array) -> bool:
	for passage: float in passages_x:
		if absf(x - passage) <= PASSAGE_REACH:
			return true
	return false


# Haut va au couloir 2, Bas revient au couloir 1, seulement devant une ouverture et les mains libres
static func can_switch(lane: Lane, wanted: Lane, in_reach: bool, working: bool, busy: bool) -> bool:
	return lane != wanted and in_reach and not working and not busy


# Opacite de tout le couloir 1 selon le couloir du joueur
static func lane_1_alpha(player_lane: Lane) -> float:
	return LANE_1_FADE if player_lane == Lane.LANE_2 else 1.0


# Portions du couloir 2 (span, en x du niveau) entre ses murs (blocks : de x a x, murs des portes et
# du couloir 2) qui n'ont aucune ouverture : on n'y entre jamais. Triees de gauche a droite.
static func closed_portions(span: Vector2, blocks: Array, passages_x: Array) -> Array[Vector2]:
	var sorted := blocks.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var closed: Array[Vector2] = []
	var start := span.x
	for block: Vector2 in sorted + [Vector2(span.y, span.y)]:
		var end := minf(block.x, span.y)
		var open := passages_x.any(func(x: float) -> bool: return x > start and x < end)
		if end > start and not open:
			closed.append(Vector2(start, end))
		start = maxf(start, block.y)
	return closed
