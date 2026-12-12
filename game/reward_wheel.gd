class_name RewardWheel
extends RefCounted

# Regles de la roue des recompenses : pieces gagnees a chaque reussite, cases de la roue
# (une par tenue a gagner, gardee une fois gagnee mais plus jamais tiree, plus des cases blagues)
# et angles de la rotation.
# Les pieces et les tenues possedees sont gardees par EmployeeProfile.

const COST := 100
# Gain d'une reussite : score / SCORE_PER_COIN + COINS_PER_LEVEL x numero du niveau
const SCORE_PER_COIN := 20
const COINS_PER_LEVEL := 5
# Un niveau deja reussi ne rapporte que la moitie
const REPLAY_FACTOR := 0.5

const OUTFIT := "outfit"
const JOKE := "joke"
const JOKES := [
	{"id": "email", "name": "Thank-you email", "refund": 0, "text": "The Boss sent a thank-you email.\nNothing else."},
	{"id": "pizza", "name": "Pizza party", "refund": 50, "text": "Pizza party!\n50 coins back (no pizza)."},
]
# Ordre des cases sur la roue : les raretes alternent, deux voisines n'ont jamais la meme
const WHEEL_ORDER := [
	"tie", "mug", "email", "glasses", "safety", "shades", "hacker", "bun",
	"plant", "chef", "pizza", "cap", "stapler", "alien", "paper",
]
# Part de la largeur d'une case ou l'aiguille peut s'arreter, de part et d'autre du centre
const JITTER_SPREAD := 0.35

const TITLE := "Employee Rewards Program"
const SPIN_LABEL := "Spin (%d coins)" % COST
const NOT_ENOUGH := "Not enough coins. Work harder."
const ALL_CLAIMED := "All rewards claimed. Back to work."
const READY := "%d coins per spin. No refunds. Mostly." % COST


static func coins_for(score: int, level_number: int, replay: bool) -> int:
	var amount := maxi(score, 0) / SCORE_PER_COIN + COINS_PER_LEVEL * maxi(level_number, 0)
	if replay:
		amount = int(amount * REPLAY_FACTOR)
	return amount


# Cases de la roue dans l'ordre de WHEEL_ORDER : chaque tenue a gagner (une tenue deja possedee garde
# sa case, marquee owned, avec un poids nul : elle n'est plus tiree) et les blagues
static func segments(owned_ids: Array) -> Array:
	var list := []
	for id: String in WHEEL_ORDER:
		var joke := _joke(id)
		if not joke.is_empty():
			list.append({"kind": JOKE, "id": id, "name": joke["name"], "refund": joke["refund"], "rarity": "",
				"weight": Rarity.JOKE_WEIGHT, "owned": false})
			continue
		var owned := owned_ids.has(id)
		var tier := Rarity.of(id)
		list.append({"kind": OUTFIT, "id": id, "name": EmployeeProfile.icon_name(id), "refund": 0, "rarity": tier,
			"weight": 0 if owned else Rarity.weight(tier), "owned": owned})
	return list


static func _joke(id: String) -> Dictionary:
	for joke: Dictionary in JOKES:
		if joke["id"] == id:
			return joke
	return {}


static func has_outfits_left(owned_ids: Array) -> bool:
	for icon: Dictionary in EmployeeProfile.ICONS:
		if not owned_ids.has(icon["id"]):
			return true
	return false


static func can_spin(coins: int, owned_ids: Array) -> bool:
	return coins >= COST and has_outfits_left(owned_ids)


# Raison affichee sous le bouton quand on ne peut pas tourner
static func blocked_reason(coins: int, owned_ids: Array) -> String:
	if not has_outfits_left(owned_ids):
		return ALL_CLAIMED
	if coins < COST:
		return NOT_ENOUGH
	return READY


# Tirage selon les poids caches des cases (elles ont toutes la meme largeur sur la roue)
static func pick(list: Array, rng: RandomNumberGenerator) -> int:
	var weights := PackedFloat32Array()
	for segment: Dictionary in list:
		weights.append(segment.get("weight", 1))
	return rng.rand_weighted(weights)


# Chance de tomber sur la case index
static func chance(list: Array, index: int) -> float:
	var total := 0.0
	for segment: Dictionary in list:
		total += segment.get("weight", 1)
	if total <= 0.0 or index < 0 or index >= list.size():
		return 0.0
	return list[index].get("weight", 1) / total


# Case sous l'aiguille (en haut) quand la roue a tourne de angle radians dans le sens horaire.
# La case i couvre [i, i + 1) x largeur depuis l'aiguille, dans le sens horaire.
static func segment_at(angle: float, count: int) -> int:
	if count <= 0:
		return -1
	var width := TAU / count
	return int(fposmod(-angle, TAU) / width) % count


# Angle final, toujours plus loin que from_angle (rotation horaire) d'au moins turns tours,
# pour que la case index s'arrete sous l'aiguille ; jitter (-1 a 1) decale dans la case
static func target_angle(index: int, count: int, from_angle: float, turns: int, jitter: float) -> float:
	var width := TAU / count
	var inside := (float(index) + 0.5 + clampf(jitter, -1.0, 1.0) * JITTER_SPREAD) * width
	var rest := TAU - inside
	var base := ceilf(from_angle / TAU) * TAU
	return base + turns * TAU + rest


static func coins_line(amount: int, replay: bool) -> String:
	if replay:
		return "+%d coins (overtime, half pay)" % amount
	return "+%d coins" % amount


static func balance_line(coins: int) -> String:
	return "%d coins" % coins


static func result_line(segment: Dictionary) -> String:
	if segment.get("kind", "") == OUTFIT:
		return "New outfit: %s!" % segment["name"]
	for joke: Dictionary in JOKES:
		if joke["id"] == segment.get("id", ""):
			return joke["text"]
	return ""
