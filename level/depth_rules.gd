class_name DepthRules
extends RefCounted

# Profondeur du decor (calculs sans l'arbre) : chaque plan defile a sa vitesse (parallaxe), les sols
# fuient vers le joueur, le premier plan passe vite et flou, le couloir 1 devient flou depuis le
# couloir 2. Le point de reference est le x du joueur : la ou il se tient, tout est aligne (rien ne
# change pour les collisions, seuls les dessins sont decales).

# Vitesse de defilement de chaque plan, par rapport au couloir 1 (1.0)
const BACK_PARALLAX := 0.80
const LANE_2_PARALLAX := 0.86
const LANE_1_PARALLAX := 1.0
const FLOOR_FRONT_PARALLAX := 1.12
const FOREGROUND_PARALLAX := 1.25
# Hauteur (y) de chaque plan sur le sol, du fond vers l'ecran : mur du fond, pieds du couloir 2,
# pieds du couloir 1, bas du sol du couloir 1
const BACK_Y := LaneRules.LANE_2_FLOOR_TOP
const LANE_2_FEET_Y := LaneRules.LANE_2_Y + PlayerLook.FEET_Y
const LANE_1_FEET_Y := PlayerLook.FEET_Y
const FLOOR_FRONT_Y := 72.0
const PLANES := [
	Vector2(BACK_Y, BACK_PARALLAX),
	Vector2(LANE_2_FEET_Y, LANE_2_PARALLAX),
	Vector2(LANE_1_FEET_Y, LANE_1_PARALLAX),
	Vector2(FLOOR_FRONT_Y, FLOOR_FRONT_PARALLAX),
]

# Cloison basse : face avant au couloir 1, face arriere un peu plus loin (son epaisseur)
const PARTITION_BACK_PARALLAX := 0.96
const PARTITION_TOP_THICKNESS := 6.0

# Premier plan : silhouettes qui depassent du bas de l'ecran, jamais au-dessus des pieds du couloir 1
const FOREGROUND_KINDS := ["chair", "plant", "bin", "cooler"]
# Mobilier du fond des niveaux sans couloir 2 (back_decor)
const BACK_CABINET := "cabinet"
const BACK_DESK := "desk"
const BACK_DECOR_KINDS := [BACK_CABINET, BACK_DESK, BACK_DESK]
const BACK_DECOR_MIN_GAP := 220.0
const BACK_DECOR_MAX_GAP := 320.0
# Distance libre autour d'un Boss (hors son armoire) et d'un mur
const BACK_DECOR_BOSS_CLEAR := 150.0
const BACK_DECOR_WALL_CLEAR := 60.0
const FOREGROUND_MIN_GAP := 380.0
const FOREGROUND_MAX_GAP := 520.0
const FOREGROUND_MAX_RISE := 34.0
# Demi-largeur de monde visible (1152 px au zoom de la camera), avec une marge pour les traits
const VIEW_HALF_WIDTH := 1152.0 / LevelBounds.CAMERA_ZOOM / 2.0 + 16.0
const FOREGROUND_MIN_RISE := 22.0

# Ombre au sol : largeur par rapport au corps, ellipse aplatie
const SHADOW_FLATNESS := 0.22

# Flou du couloir 1 vu depuis le couloir 2, et du premier plan (toujours), en pixels d'ecran
const BLUR_RADIUS := 3.0
const FOREGROUND_BLUR_RADIUS := 6.0
# Calques de rendu (visibility_layer) : la vue principale, la vue floue du couloir 1 et celle du
# premier plan, posees par-dessus
const MAIN_LAYER := 1
const BLUR_LAYER := 2
const FOREGROUND_LAYER := 4
const ALL_LAYERS := 0xFFFFFFFF


# x dessine d'un point du monde au plan de vitesse factor
static func project(x: float, ref_x: float, factor: float) -> float:
	return ref_x + (x - ref_x) * factor


# Une forme dessinee de left a right se voit-elle, l'ecran etant centre sur ref_x ? Un sol ne dessine
# que ce qui est a l'ecran : ailleurs, ses les et ses halos coutent autant sans se voir.
static func on_screen(left: float, right: float, ref_x: float) -> bool:
	return right >= ref_x - VIEW_HALF_WIDTH and left <= ref_x + VIEW_HALF_WIDTH


# Decalage du dessin d'un point par rapport a sa position dans le monde : nul sous le joueur
static func offset(x: float, ref_x: float, factor: float) -> float:
	return project(x, ref_x, factor) - x


# Vitesse du plan du sol a la hauteur y (interpolee entre les plans, bornee aux extremes)
static func parallax_at_y(y: float) -> float:
	if y <= PLANES[0].x:
		return PLANES[0].y
	for i in range(1, PLANES.size()):
		var a: Vector2 = PLANES[i - 1]
		var b: Vector2 = PLANES[i]
		if y <= b.x:
			return lerpf(a.y, b.y, (y - a.x) / (b.x - a.x))
	return PLANES[PLANES.size() - 1].y


# Ligne d'un le de moquette au x du monde, de top_y (loin) a bottom_y (pres) : elle fuit vers le joueur
static func seam(x: float, ref_x: float, top_y: float, bottom_y: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(project(x, ref_x, parallax_at_y(top_y)), top_y),
		Vector2(project(x, ref_x, parallax_at_y(bottom_y)), bottom_y),
	])


# Tranche du haut d'un morceau de cloison (de x0 a x1) : face avant en top_y, arriere plus haut
static func partition_top_face(x0: float, x1: float, ref_x: float, top_y: float) -> PackedVector2Array:
	var back_y := top_y - PARTITION_TOP_THICKNESS
	return PackedVector2Array([
		Vector2(x0, top_y), Vector2(x1, top_y),
		Vector2(project(x1, ref_x, PARTITION_BACK_PARALLAX), back_y),
		Vector2(project(x0, ref_x, PARTITION_BACK_PARALLAX), back_y),
	])


# Chant d'un bord d'ouverture, vu dans l'ouverture : faces_right pour le bord du morceau de gauche
# (sa face regarde a droite). Vide quand le joueur est du cote ou la face est cachee.
static func opening_reveal(edge_x: float, faces_right: bool, ref_x: float, top_y: float, bottom_y: float) -> PackedVector2Array:
	var back_x := project(edge_x, ref_x, PARTITION_BACK_PARALLAX)
	var visible := back_x > edge_x if faces_right else back_x < edge_x
	if not visible:
		return PackedVector2Array()
	return PackedVector2Array([
		Vector2(edge_x, top_y), Vector2(back_x, top_y - PARTITION_TOP_THICKNESS),
		Vector2(back_x, bottom_y), Vector2(edge_x, bottom_y),
	])


# Face interieure d'un mur (du batiment, d'une porte, du couloir 2) vue en perspective : de son bord
# edge_x pris au plan near jusqu'au plan far (par defaut du couloir 1 au mur du fond). faces_right
# pour la face qui regarde a droite (le mur est a gauche de la camera). Vide quand la face est
# tournee de l'autre cote. Du haut top_y, le pied suit le sol du plan far jusqu'au plan near.
static func side_face(edge_x: float, faces_right: bool, ref_x: float, top_y: float,
		near := LANE_1_PARALLAX, far := BACK_PARALLAX) -> PackedVector2Array:
	var back_x := project(edge_x, ref_x, BACK_PARALLAX)
	var visible := back_x > edge_x if faces_right else back_x < edge_x
	if not visible:
		return PackedVector2Array()
	var points := PackedVector2Array([
		Vector2(project(edge_x, ref_x, near), top_y), Vector2(project(edge_x, ref_x, far), top_y),
		Vector2(project(edge_x, ref_x, far), y_at_parallax(far))])
	for plane: Vector2 in PLANES:
		# Tolerance : PLANES garde ses vitesses en float32
		if plane.y > far + 0.001 and plane.y < near - 0.001:
			points.append(Vector2(project(edge_x, ref_x, plane.y), plane.x))
	points.append(Vector2(project(edge_x, ref_x, near), y_at_parallax(near)))
	return points


# y du sol au plan de vitesse f (inverse de parallax_at_y, entre le mur du fond et l'avant)
static func y_at_parallax(f: float) -> float:
	if f <= PLANES[0].y:
		return PLANES[0].x
	for i in range(1, PLANES.size()):
		var a: Vector2 = PLANES[i - 1]
		var b: Vector2 = PLANES[i]
		if f <= b.y:
			return lerpf(a.x, b.x, (f - a.y) / (b.y - a.y))
	return PLANES[PLANES.size() - 1].x


# Objets du premier plan entre deux x (murs), toujours les memes pour une graine : x, sorte, hauteur
static func foreground_props(left: float, right: float, seed_value: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var props: Array[Dictionary] = []
	var x := left + rng.randf_range(FOREGROUND_MIN_GAP, FOREGROUND_MAX_GAP) / 2.0
	while x < right:
		var kind: String = FOREGROUND_KINDS[rng.randi_range(0, FOREGROUND_KINDS.size() - 1)]
		props.append({"x": x, "kind": kind, "rise": rng.randf_range(FOREGROUND_MIN_RISE, FOREGROUND_MAX_RISE)})
		x += rng.randf_range(FOREGROUND_MIN_GAP, FOREGROUND_MAX_GAP)
	return props


# Mobilier decoratif du fond, dans les niveaux sans couloir 2 (BackOfficeDecor) : une armoire sous
# chaque Boss (il depasse au-dessus), et ailleurs une armoire ou un bureau de collegue tous les
# BACK_DECOR_MIN_GAP a MAX_GAP px, loin des Boss et des murs (portes, toilettes, batiment) ;
# toujours le meme pour une graine, trie par x
static func back_decor(building: Vector2, bosses_x: Array, walls: Array[Vector2], seed_value: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var items: Array[Dictionary] = []
	for boss_x: float in bosses_x:
		items.append({"x": boss_x, "kind": BACK_CABINET})
	var x := building.x + BACK_DECOR_WALL_CLEAR + rng.randf_range(0.0, BACK_DECOR_MIN_GAP / 2.0)
	while x <= building.y - BACK_DECOR_WALL_CLEAR:
		var kind: String = BACK_DECOR_KINDS[rng.randi_range(0, BACK_DECOR_KINDS.size() - 1)]
		var near_boss := bosses_x.any(func(boss_x: float) -> bool: return absf(x - boss_x) < BACK_DECOR_BOSS_CLEAR)
		var in_wall := walls.any(func(wall: Vector2) -> bool:
			return x > wall.x - BACK_DECOR_WALL_CLEAR and x < wall.y + BACK_DECOR_WALL_CLEAR)
		if not near_boss and not in_wall:
			items.append({"x": x, "kind": kind})
		x += rng.randf_range(BACK_DECOR_MIN_GAP, BACK_DECOR_MAX_GAP)
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["x"] < b["x"])
	return items


# Taille de l'ombre au sol d'un corps de cette largeur, a cette echelle
static func shadow_size(width: float, scale: float) -> Vector2:
	return Vector2(width, width * SHADOW_FLATNESS) * scale


static func blur_radius(player_lane: LaneRules.Lane) -> float:
	return BLUR_RADIUS if player_lane == LaneRules.Lane.LANE_2 else 0.0


# Calque de rendu d'un objet : net (vue principale), flou (blur_layer), ou les deux (le cache d'une porte)
static func layer(blurred: bool, also_sharp := false, blur_layer := BLUR_LAYER) -> int:
	if not blurred:
		return MAIN_LAYER
	return blur_layer | MAIN_LAYER if also_sharp else blur_layer


# Ce que dessine la vue principale : tout sauf ce qui n'est que flou
static func main_cull_mask() -> int:
	return ALL_LAYERS & ~BLUR_LAYER & ~FOREGROUND_LAYER


# Tranche a la hauteur y d'un cone de vision qui part des yeux (apex) et couvre left..right au sol
# floor_y : la ou il est dessine a cette hauteur (plus etroit et vers les yeux en remontant)
static func cone_span_at(apex: Vector2, left: float, right: float, floor_y: float, y: float) -> Vector2:
	var t := (y - apex.y) / (floor_y - apex.y)
	return Vector2(lerpf(apex.x, left, t), lerpf(apex.x, right, t))
