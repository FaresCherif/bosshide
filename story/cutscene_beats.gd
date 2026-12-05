class_name CutsceneBeats
extends RefCounted

# Etapes des scenes animees (intro avant le niveau 1, fin avant le bilan annuel), en donnees.
# Chaque etape est un dictionnaire avec une action ; Cutscene la joue avec les acteurs de sa scene.
#   caption : legende en haut de l'ecran (text)
#   say / think : bulle de dialogue / nuage de pensee au-dessus d'un acteur (actor, text, frame facultatif :
#     l'image de celui qui parle)
#   look / pose : change l'image d'un acteur (actor, frame, facing_left facultatif)
#   walk : un acteur marche de from_x a to_x (camera_x facultatif : la camera suit), duree selon WALK_SPEEDS
#   camera : panoramique jusqu'a to_x
#   door : voyant de la porte des toilettes (occupied)
#   show / hide : fait apparaitre (x facultatif) ou disparaitre un acteur
#   title : carton titre (text, subtitle facultatif), garde jusqu'a la fin de la scene
#   wait : un temps
# Toute etape peut avoir faces (facultatif) : {acteur: image}, le visage de ceux qui ecoutent pendant l'etape.

const INTRO := "intro"
const ENDING := "ending"

# Nom des noeuds sous Acteurs dans les scenes
const ACTOR_NODES := {
	"player": "Joueur", "boss": "Boss", "manager": "Manager", "colleague": "Collegue", "door": "Porte",
}
# Vitesse de marche dans les scenes (px/s)
const WALK_SPEEDS := {"player": 260.0, "manager": 160.0}

# Cles obligatoires de chaque action (duration est demandee a part, sauf pour walk)
const REQUIRED := {
	"caption": ["text"],
	"say": ["actor", "text"],
	"think": ["actor", "text"],
	"look": ["actor", "frame"],
	"pose": ["actor", "frame"],
	"walk": ["actor", "from_x", "to_x"],
	"camera": ["to_x"],
	"door": ["occupied"],
	"show": ["actor"],
	"hide": ["actor"],
	"title": ["text"],
	"wait": [],
}
const TEXT_ACTIONS := ["caption", "say", "think", "title"]

# Lundi matin : le patron fait son discours de "grande famille" toxique ; le joueur, qui ne veut
# rien faire, a trouve la seule piece qu'il ne voit pas
const INTRO_BEATS := [
	{"action": "caption", "text": "Monday, 9:00 a.m.", "duration": 2.0},
	{"action": "say", "actor": "boss", "frame": "front_center", "text": "Good morning, family.", "duration": 1.6},
	{"action": "say", "actor": "boss", "text": "Because that's what we are. A big family.", "duration": 2.4},
	{"action": "say", "actor": "boss", "frame": "front_right", "text": "And in this family, I expect exceptional productivity. Weekends included.", "duration": 3.6},
	{"action": "think", "actor": "player", "text": "Mine didn't make me work weekends.", "duration": 2.2},
	{"action": "say", "actor": "boss", "frame": "front_center", "text": "I trust each and every one of my children.", "duration": 2.6},
	{"action": "say", "actor": "boss", "frame": "front_left", "text": "But the first one I catch slacking...", "duration": 2.2},
	{"action": "say", "actor": "boss", "frame": "front_right", "text": "...gets disowned. Effective immediately. No severance.", "duration": 3.0},
	{"action": "say", "actor": "boss", "frame": "front_center", "text": "And I see everything.", "duration": 1.6},
	{"action": "think", "actor": "player", "text": "Not every room.", "duration": 1.6},
	{"action": "say", "actor": "boss", "frame": "front_left", "text": "Did you say something?", "duration": 1.6},
	{"action": "think", "actor": "player", "text": "...", "duration": 1.6},
	{"action": "say", "actor": "player", "text": "Uh... synergy?", "duration": 1.6},
	{"action": "say", "actor": "boss", "frame": "front_smile", "text": "This one gets it. Be more like this one!", "duration": 2.4},
	{"action": "look", "actor": "boss", "frame": "back", "duration": 0.6},
	{"action": "pose", "actor": "player", "frame": "idle", "facing_left": false, "duration": 0.3},
	{"action": "think", "actor": "player", "text": "One door. One lock. Zero emails.", "duration": 1.8},
	{"action": "walk", "actor": "player", "from_x": -200.0, "to_x": 692.0, "camera_x": 500.0},
	{"action": "hide", "actor": "player", "duration": 0.3},
	{"action": "door", "occupied": true, "duration": 0.5},
	{"action": "title", "text": "BossHide", "subtitle": "Do nothing. Don't get caught.", "duration": 2.6},
]

# Dernier jour, des le matin : les toilettes sont deja prises. A force de voir le joueur ressortir
# detendu chaque soir, les collegues ont mis en place un systeme de reservation.
const ENDING_BEATS := [
	{"action": "caption", "text": "Friday, 9:00 a.m.", "duration": 2.0},
	{"action": "walk", "actor": "player", "from_x": -460.0, "to_x": -20.0},
	{"action": "say", "actor": "player", "text": "Hello?", "duration": 1.2},
	{"action": "say", "actor": "door", "text": "Occupied. Do you have a reservation?", "duration": 2.4,
		"faces": {"player": "suspicious"}},
	{"action": "say", "actor": "player", "frame": "shocked", "text": "A what?", "duration": 1.2,
		"faces": {"colleague": "happy"}},
	{"action": "say", "actor": "colleague", "frame": "point", "text": "It's all thanks to you.", "duration": 1.8,
		"faces": {"player": "embarrassed"}},
	{"action": "say", "actor": "colleague", "frame": "dreamy", "text": "Every day, you walked in at nine... and walked out at five. Glowing.", "duration": 3.4,
		"faces": {"player": "happy"}},
	{"action": "say", "actor": "colleague", "frame": "sneaky", "text": "So we held a meeting.", "duration": 1.8},
	{"action": "say", "actor": "door", "text": "Best meeting this company ever had.", "duration": 2.2,
		"faces": {"player": "suspicious", "colleague": "dreamy"}},
	{"action": "say", "actor": "colleague", "frame": "proud", "text": "The only one that didn't end with planning another meeting.", "duration": 3.0},
	{"action": "say", "actor": "colleague", "frame": "idle", "text": "Now it's fifteen-minute slots. Bring your own paper.", "duration": 3.0,
		"faces": {"player": "shocked"}},
	{"action": "say", "actor": "player", "frame": "embarrassed", "text": "When's the next free one?", "duration": 1.8,
		"faces": {"colleague": "happy"}},
	{"action": "say", "actor": "door", "text": "March. Tuesday, 10:15.", "duration": 2.2,
		"faces": {"player": "panicked", "colleague": "sneaky"}},
	{"action": "say", "actor": "colleague", "frame": "embarrassed", "text": "The Boss booked every Monday.", "duration": 2.2,
		"faces": {"player": "shocked"}},
	# Le joueur se tourne vers la camera, la collegue savoure son mug
	{"action": "think", "actor": "player", "frame": "camera", "text": "What have I done.", "duration": 2.0,
		"faces": {"colleague": "dreamy"}},
	{"action": "walk", "actor": "player", "from_x": -20.0, "to_x": -460.0},
	{"action": "caption", "text": "Your annual review is ready.", "duration": 2.4},
]


static func beats(scene_name: String) -> Array:
	match scene_name:
		INTRO:
			return INTRO_BEATS
		ENDING:
			return ENDING_BEATS
	return []


# Duree d'une etape en secondes ; une marche dure le temps de faire le trajet
static func duration(beat: Dictionary) -> float:
	if beat.get("action") == "walk":
		var speed: float = WALK_SPEEDS.get(beat.get("actor"), 0.0)
		if speed <= 0.0:
			return 0.0
		return absf(float(beat["to_x"]) - float(beat["from_x"])) / speed
	return float(beat.get("duration", 0.0))


static func total_duration(scene_beats: Array) -> float:
	var total := 0.0
	for beat: Dictionary in scene_beats:
		total += duration(beat)
	return total


# Vrai si l'action est connue, que ses cles sont la, que l'acteur existe, que le texte
# n'est pas vide et que l'etape dure
static func is_valid(beat: Dictionary) -> bool:
	var action: Variant = beat.get("action")
	if not REQUIRED.has(action):
		return false
	for key: String in REQUIRED[action]:
		if not beat.has(key):
			return false
	if beat.has("actor") and not ACTOR_NODES.has(beat["actor"]):
		return false
	if action == "walk" and not WALK_SPEEDS.has(beat["actor"]):
		return false
	if action in TEXT_ACTIONS and str(beat["text"]).strip_edges() == "":
		return false
	if beat.has("faces"):
		if not beat["faces"] is Dictionary:
			return false
		for actor: Variant in beat["faces"]:
			if not ACTOR_NODES.has(actor):
				return false
	return duration(beat) > 0.0


# Etape suivante, ou -1 apres la derniere
static func next_index(index: int, count: int) -> int:
	var next := index + 1
	return next if next < count else -1
