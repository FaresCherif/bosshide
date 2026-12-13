class_name DifficultyEstimate
extends RefCounted

# Estimation theorique d'un niveau, a partir de sa description (LevelLayout.read) :
# temps d'un joueur expert, temps de reference du score, limite de temps et indice de difficulte.
# Seul le chemin obligatoire compte (couloir 1) : le couloir 2 mene au placard, facultatif.

# Temps des interactions d'un joueur qui connait le niveau, en secondes
const KEY_TIME := 0.5
const DOOR_TIME := 0.5
const POST_IT_TIME := 1.5
const KEYPAD_TIME := 3.0
const QUIZ_TIME := 3.0
# Les temps de reference et limites sont arrondis a ce pas, au-dessus
const ROUNDING := 5.0

# Poids de l'indice de difficulte
const BOSS_WEIGHT := 2.0
const PATROL_WEIGHT := 2.0
const HR_WEIGHT := 3.0
const KEY_WEIGHT := 1.0
const CODE_WEIGHT := 1.5
const COLLEAGUE_WEIGHT := 1.0
# Un point d'indice par LENGTH_UNIT px a parcourir
const LENGTH_UNIT := 1000.0
# Pression du chrono : ce poids x (temps expert / limite)
const TIME_PRESSURE_WEIGHT := 2.0


static func distance(layout: Dictionary) -> float:
	return layout["goal_x"] - layout["start_x"]


# Attente moyenne devant un Boss : la moitie de son cycle
static func boss_wait(boss: Dictionary) -> float:
	var cycle: float
	if boss["back_duration"] <= 0.0:
		cycle = ManagerWatch.SWEEP_ORDER.size() * boss["sector_duration"] + 2.0 * ManagerWatch.SIDE_PAUSE
	else:
		cycle = boss["facing_duration"] + boss["back_duration"]
	return cycle / 2.0


# Attente moyenne devant une patrouille : la moitie de son aller-retour
static func patrol_wait(patrol: Dictionary) -> float:
	return (patrol["right"] - patrol["left"]) / patrol["speed"]


# Attirer une RH : siffler depuis le couloir 2, attendre qu'elle cherche, redescendre derriere elle
static func hr_wait() -> float:
	return Whistle.FREEZE + 2.0 * LaneRules.SWITCH_DURATION + HrDuty.SEARCH_TIME


static func expert_time(layout: Dictionary) -> float:
	var time := distance(layout) / PlayerMovement.DEFAULT_SPEED
	if layout["key"]:
		time += KEY_TIME + DOOR_TIME
	if layout["keypad"]:
		time += POST_IT_TIME + KEYPAD_TIME
	if layout["colleague"]:
		time += QUIZ_TIME
	for boss: Dictionary in layout["bosses"]:
		time += boss_wait(boss)
	for patrol: Dictionary in layout["patrols"]:
		time += patrol_wait(patrol)
	time += layout["hr"] * hr_wait()
	return time


static func round_up(seconds: float) -> float:
	return ceilf(seconds / ROUNDING - 0.0001) * ROUNDING


# Temps de reference : sous lui, le score ne baisse pas
static func par_time(layout: Dictionary) -> float:
	return round_up(expert_time(layout))


static func time_limit_for(layout: Dictionary, factor: float) -> float:
	return round_up(expert_time(layout) * factor)


static func index(layout: Dictionary) -> float:
	var value := distance(layout) / LENGTH_UNIT
	for boss: Dictionary in layout["bosses"]:
		value += BOSS_WEIGHT * ManagerWatch.SECTOR_DURATION / boss["sector_duration"]
	for patrol: Dictionary in layout["patrols"]:
		value += PATROL_WEIGHT * patrol["speed"] / ManagerPatrol.SPEED
	value += layout["hr"] * HR_WEIGHT
	if layout["key"]:
		value += KEY_WEIGHT
	if layout["keypad"]:
		value += CODE_WEIGHT
	if layout["colleague"]:
		value += COLLEAGUE_WEIGHT
	if layout["time_limit"] > 0.0:
		value += TIME_PRESSURE_WEIGHT * expert_time(layout) / layout["time_limit"]
	return value


# Niveaux (numerotes a partir de 1) qui sortent d'une courbe en dents de scie :
# chacun depasse celui d'il y a deux niveaux, un niveau qui n'introduit rien depasse le precedent,
# et le dernier est le plus dur
static func saw_tooth_faults(indices: Array, intro_levels: Array) -> Array:
	var faults := []
	var last := indices.size() - 1
	for i in indices.size():
		var level := i + 1
		var wrong := false
		if i >= 2 and indices[i] <= indices[i - 2]:
			wrong = true
		if i >= 1 and not level in intro_levels and indices[i] <= indices[i - 1]:
			wrong = true
		if i == last:
			for j in last:
				if indices[j] >= indices[i]:
					wrong = true
		if wrong:
			faults.append(level)
	return faults
