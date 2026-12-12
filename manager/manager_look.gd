class_name ManagerLook
extends RefCounted

# Apparence des managers et du collegue : images generees par la Fabrique a collegues
# (../fabrique-collegues, node export-bosshide.js), a la meme echelle que le joueur (PlayerLook).
# Le boss surveille de face, les yeux sur le tiers regarde, ou de dos ; le manager qui patrouille
# marche de profil ; la collegue attend de face et salue pendant sa question.

const BOSS_ROOT := "res://assets/characters/boss/"
const PATROL_ROOT := "res://assets/characters/manager/"
# La RH postee : de face a son poste, de profil (immobile et marche) quand elle va voir un bruit
const HR_ROOT := "res://assets/characters/hr/"
const FRONT := "front"
const COLLEAGUE_IDLE := "res://assets/characters/colleague/idle.svg"
const COLLEAGUE_ASK := "res://assets/characters/colleague/ask.svg"
const COLLEAGUE_ROOT := "res://assets/characters/colleague/"
# Poses de la collegue : celles des niveaux (idle, ask), puis ses expressions et gestes de la scene de fin
# (proud : la main sur la hanche ; point : le doigt pointe vers le joueur)
const COLLEAGUE_POSES := {
	"idle": COLLEAGUE_IDLE,
	"ask": COLLEAGUE_ASK,
	"happy": COLLEAGUE_ROOT + "happy.svg",
	"dreamy": COLLEAGUE_ROOT + "dreamy.svg",
	"sneaky": COLLEAGUE_ROOT + "sneaky.svg",
	"embarrassed": COLLEAGUE_ROOT + "embarrassed.svg",
	"proud": COLLEAGUE_ROOT + "proud.svg",
	"point": COLLEAGUE_ROOT + "point.svg",
}
# Une image de face par tiers (ManagerWatch.current_sector : -1 gauche, 0 centre, 1 droite)
const FRONT_FRAMES := ["front_left", "front_center", "front_right"]
const BACK := "back"
# Sourire satisfait, seulement dans l'intro (il cite le joueur en exemple)
const SMILE := "front_smile"
const IDLE := "idle"
const WALK := "walk"
const WALK_FRAMES := 8
# Cadence de la marche a la vitesse ManagerPatrol.SPEED (le joueur fait 14 images/s a 300 px/s)
const WALK_FPS := 7.0
# Haut du crane dans les images (pixel 40 du cadre de la Fabrique, a l'echelle des images)
const HEAD_TOP := 40.0 * PlayerLook.TEXTURE_SCALE


static func watch_frame(facing: bool, sector: int) -> String:
	if not facing:
		return BACK
	return FRONT_FRAMES[clampi(sector, -1, 1) + 1]


static func watch_path(frame: String) -> String:
	return BOSS_ROOT + frame + ".svg"


static func patrol_paths() -> Dictionary:
	var walk: Array[String] = []
	for i in WALK_FRAMES:
		walk.append(PATROL_ROOT + "walk_%d.svg" % i)
	return {IDLE: [PATROL_ROOT + "idle.svg"], WALK: walk}


static func hr_paths() -> Dictionary:
	var paths := patrol_paths()
	for animation in paths:
		paths[animation] = paths[animation].map(func(path: String) -> String: return path.replace(PATROL_ROOT, HR_ROOT))
	paths[FRONT] = [HR_ROOT + FRONT + ".svg"]
	return paths


# De face a son poste ; de profil, immobile en cherchant ou en marche
static func hr_animation(front: bool, speed: float) -> String:
	return FRONT if front else patrol_animation(speed)


static func patrol_animation(speed: float) -> String:
	return WALK if speed > 0.0 else IDLE


# Le manager attire fait entendre ses pas presses, meme depuis la piece noire ;
# en patrouille normale, il marche sans bruit
static func is_rush_step(attracted: bool, animation_name: String, frame: int) -> bool:
	return attracted and PlayerLook.is_step_frame(animation_name, frame)


# Plus le manager va vite, plus ses pas sont rapides
static func walk_speed_scale(speed: float) -> float:
	return speed / ManagerPatrol.SPEED if speed > 0.0 else 1.0
