class_name CutsceneActor
extends Node2D

# Personnage d'une scene animee (affichage seulement) : les memes images que dans les niveaux
# (PlayerLook, ManagerLook), une pose a la fois, et une marche d'un x a un autre.
# Un employe (PLAYER) prend l'apparence d'une photo de badge (look) : le joueur, ou un collegue.
# Tete marque le haut du crane, ou la scene accroche les bulles. Le joueur a aussi ses reactions
# (PlayerLook.REACTIONS) et la collegue ses expressions (ManagerLook.COLLEAGUE_POSES).

enum Kind { PLAYER, BOSS, MANAGER, COLLEAGUE }

const IDLE := "idle"
const WALK := "walk"
const STEP_PITCH_JITTER := 0.08
# Vitesse a laquelle l'animation de marche a sa cadence normale
const NATURAL_SPEEDS := {Kind.PLAYER: PlayerMovement.DEFAULT_SPEED, Kind.MANAGER: ManagerPatrol.SPEED}

@export var kind := Kind.PLAYER
# Photo de badge d'un employe (PLAYER) ; celle du joueur est remplacee par set_icon
@export var look := EmployeeProfile.DEFAULT_ICON
@export var start_pose := IDLE
@export var start_facing_left := false

var _pose := ""
var _icon_id := EmployeeProfile.DEFAULT_ICON

@onready var _visual: AnimatedSprite2D = $Visuel


func _ready() -> void:
	_icon_id = look
	_build()
	_visual.frame_changed.connect(_on_visual_frame_changed)
	set_pose(start_pose, start_facing_left)


# Seul le joueur change d'apparence avec la photo du badge
func set_icon(icon_id: String) -> void:
	if kind != Kind.PLAYER:
		return
	look = icon_id
	_icon_id = icon_id
	# Avant _ready, la photo est gardee pour la construction des images
	if not is_node_ready():
		return
	_build()
	set_pose(_pose, _visual.flip_h)


func pose() -> String:
	return _pose


func has_pose(pose_name: String) -> bool:
	return _visual.sprite_frames.has_animation(pose_name)


func facing_left() -> bool:
	return _visual.flip_h


func texture_path() -> String:
	return _visual.sprite_frames.get_frame_texture(_visual.animation, _visual.frame).resource_path


func set_pose(pose_name: String, facing_left_now := false) -> void:
	if not _visual.sprite_frames.has_animation(pose_name):
		return
	_pose = pose_name
	_visual.flip_h = facing_left_now
	_visual.speed_scale = 1.0
	_visual.play(pose_name)


# Marche jusqu'a x en duration secondes, le pas cale sur la vitesse
func walk_to(x: float, duration: float) -> Tween:
	var distance := absf(x - position.x)
	set_pose(WALK, x < position.x)
	if duration > 0.0 and NATURAL_SPEEDS.has(kind):
		_visual.speed_scale = distance / duration / NATURAL_SPEEDS[kind]
	var tween := create_tween()
	tween.tween_property(self, "position:x", x, maxf(duration, 0.01))
	return tween


# Pose l'acteur a l'arrivee de sa marche, a l'arret dans le sens de la marche
func finish_walk(x: float) -> void:
	position.x = x
	set_pose(IDLE, _visual.flip_h)


func _build() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var paths := {}
	var fps := {}
	match kind:
		Kind.PLAYER:
			paths = PlayerLook.frame_paths(_icon_id)
			paths.merge(PlayerLook.reaction_paths(_icon_id))
			fps = PlayerLook.FPS
		Kind.BOSS:
			for frame: String in ManagerLook.FRONT_FRAMES + [ManagerLook.SMILE, ManagerLook.BACK]:
				paths[frame] = [ManagerLook.watch_path(frame)]
		Kind.MANAGER:
			paths = ManagerLook.patrol_paths()
			fps = {ManagerLook.WALK: ManagerLook.WALK_FPS}
		Kind.COLLEAGUE:
			for pose_name: String in ManagerLook.COLLEAGUE_POSES:
				paths[pose_name] = [ManagerLook.COLLEAGUE_POSES[pose_name]]
	for animation: String in paths:
		frames.add_animation(animation)
		frames.set_animation_speed(animation, fps.get(animation, 1.0))
		for path: String in paths[animation]:
			frames.add_frame(animation, load(path))
	_visual.sprite_frames = frames


# Un pas sur la moquette a chaque image ou un pied touche le sol
func _on_visual_frame_changed() -> void:
	if is_visible_in_tree() and PlayerLook.is_step_frame(_visual.animation, _visual.frame):
		Sfx.play(SoundBank.STEP, STEP_PITCH_JITTER)
