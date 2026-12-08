class_name PlayerLook
extends RefCounted

# Apparence du joueur : images generees par la Fabrique a collegues (../fabrique-collegues,
# node export-bosshide.js), un dossier par photo de badge, et l'animation selon son etat.

const ROOT := "res://assets/characters/player/"
const IDLE := "idle"
const WALK := "walk"
const WORK := "work"
const SEARCH := "search"
# Marche de dos (vers le couloir 2) et de face (retour au couloir 1), le temps de passer l'ouverture
const WALK_BACK := "walk_back"
const WALK_FRONT := "walk_front"
const WALK_FRAMES := 8
const WORK_FRAMES := 4
const SEARCH_FRAMES := 4
const DEPTH_WALK_FRAMES := 4
const FPS := {IDLE: 1.0, WALK: 14.0, WORK: 10.0, SEARCH: 5.0, WALK_BACK: 9.0, WALK_FRONT: 9.0}
# Reactions du joueur dans les scenes animees (react_<nom>.svg) : de profil, sauf camera (de face)
const REACTIONS := ["suspicious", "shocked", "embarrassed", "happy", "panicked", "camera"]
# Images de la marche ou un pied touche le sol : un bruit de pas chacune
const STEP_FRAMES := [0, 4]
# Marche de dos ou de face : les deux pieds au sol aux images 0 et 2
const DEPTH_STEP_FRAMES := [0, 2]
# Les images sont exportees a l'echelle 0.84 du cadre 180x220 de la Fabrique et affichees a 0.56 :
# avec le zoom de la camera (LevelBounds.CAMERA_ZOOM = 1.5), un pixel d'image = un pixel d'ecran
const TEXTURE_SCALE := 0.84
const WORLD_SCALE := 0.56
# Taille du joueur (collision) : un adulte, le plateau d'un bureau lui arrive au ventre
const HEIGHT := 90.0
# Les pieds sont sur le sol (haut du Sol des niveaux)
const FEET_Y := 32.0
# Les pieds sont a (90, 212) dans le cadre de la Fabrique
const FEET := Vector2(90.0, 212.0) * TEXTURE_SCALE

var _facing_left := false


# Dossier des images d'une photo de badge ; une photo inconnue donne l'apparence par defaut
static func folder(icon_id: String) -> String:
	if EmployeeProfile.icon_name(icon_id) == "":
		icon_id = EmployeeProfile.DEFAULT_ICON
	return ROOT + icon_id + "/"


static func frame_paths(icon_id: String) -> Dictionary:
	var dir := folder(icon_id)
	return {IDLE: [dir + "idle.svg"], WALK: _numbered(dir + "walk", WALK_FRAMES), WORK: _numbered(dir + "work", WORK_FRAMES), SEARCH: _numbered(dir + "search", SEARCH_FRAMES),
		WALK_BACK: _numbered(dir + WALK_BACK, DEPTH_WALK_FRAMES), WALK_FRONT: _numbered(dir + WALK_FRONT, DEPTH_WALK_FRAMES)}


# Une image par reaction, dans le dossier de la photo
static func reaction_paths(icon_id: String) -> Dictionary:
	var dir := folder(icon_id)
	var paths := {}
	for reaction: String in REACTIONS:
		paths[reaction] = [dir + "react_%s.svg" % reaction]
	return paths


static func _numbered(prefix: String, count: int) -> Array[String]:
	var paths: Array[String] = []
	for i in count:
		paths.append(prefix + "_%d.svg" % i)
	return paths


# Au travail, le joueur tape a son bureau ou fouille une armoire
static func animation(direction: float, working: bool, searching := false) -> String:
	if working:
		return SEARCH if searching else WORK
	return WALK if direction != 0.0 else IDLE


# En passant d'un couloir a l'autre : de dos vers le couloir 2, de face en revenant
static func switch_animation(going_back: bool) -> String:
	return WALK_BACK if going_back else WALK_FRONT


# Vrai si cette image de l'animation pose un pied (bruit de pas)
static func is_step_frame(animation_name: String, frame: int) -> bool:
	if animation_name == WALK_BACK or animation_name == WALK_FRONT:
		return frame in DEPTH_STEP_FRAMES
	return animation_name == WALK and frame in STEP_FRAMES


# A l'arret, le joueur garde le sens de son dernier pas
func face(direction: float) -> void:
	if direction != 0.0:
		_facing_left = direction < 0.0


func facing_left() -> bool:
	return _facing_left
