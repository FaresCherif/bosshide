extends SceneTree

# Capture d'ecran d'une scene du jeu, a lancer AVEC rendu (pas --headless, qui ne dessine rien) :
#   godot --path . -s <ce fichier> -- <scene.tscn> <dossier de sortie> [etapes...]
# La scene est chargee apres la premiere image, une fois les autoloads (Sfx) crees.
# Etapes, jouees dans l'ordre (par defaut : wait:30 shot:capture) :
#   wait:N                 attend N images (60 par seconde)
#   hold:action:N          maintient une action d'entree N images (move_right, work, grab_key...)
#   tap:action             appuie puis relache une action
#   key:NOM                appuie puis relache une touche (Enter, Escape, E, 1, Kp4...)
#   click:x,y              clic gauche a cette position de la fenetre
#   set:chemin:prop=valeur change une propriete d'un noeud (chemin relatif a la scene, "." pour
#                          elle ; valeur lue par str_to_var : false, 0, Vector2(1, 2), "texte")
#   call:chemin:methode    appelle une methode sans argument
#   shot:nom               enregistre <dossier>/<nom>.png
# Chaque etape affiche "CAPTURE: ..." ; les erreurs du jeu restent dans la sortie.
# La sauvegarde et le volume du joueur sont copies dans des fichiers a part avant la capture :
# la scene part du meme etat (photo du badge, niveaux debloques) sans jamais l'ecrire.

const CAPTURE_SAVE_PATH := "user://capture_save.cfg"
const CAPTURE_SETTINGS_PATH := "user://capture_settings.cfg"

var _scene: Node
var _out_dir := ""


func _initialize() -> void:
	process_frame.connect(_start, CONNECT_ONE_SHOT)


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		print("CAPTURE: usage -- <scene.tscn> <dossier> [etapes...]")
		quit(1)
		return
	_out_dir = args[1]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_isolate(SaveData.path, CAPTURE_SAVE_PATH)
	SaveData.path = CAPTURE_SAVE_PATH
	_isolate(SoundSettings.path, CAPTURE_SETTINGS_PATH)
	SoundSettings.path = CAPTURE_SETTINGS_PATH
	# Les touches (KeyBindings) sont rangees dans le meme fichier que le volume
	KeyBindings.path = CAPTURE_SETTINGS_PATH
	var packed: PackedScene = load(args[0])
	if packed == null:
		print("CAPTURE: scene introuvable %s" % args[0])
		quit(1)
		return
	_scene = packed.instantiate()
	root.add_child(_scene)
	current_scene = _scene
	var steps := args.slice(2)
	if steps.is_empty():
		steps = PackedStringArray(["wait:30", "shot:capture"])
	_run(steps)


func _run(steps: PackedStringArray) -> void:
	for step in steps:
		var parts := step.split(":", true, 2)
		print("CAPTURE: %s" % step)
		match parts[0]:
			"wait":
				await _frames(int(parts[1]))
			"hold":
				Input.action_press(parts[1])
				await _frames(int(parts[2]) if parts.size() > 2 else 1)
				Input.action_release(parts[1])
				await _frames(1)
			"tap":
				Input.action_press(parts[1])
				await _frames(2)
				Input.action_release(parts[1])
				await _frames(1)
			"key":
				await _key(parts[1])
			"click":
				await _click(parts[1])
			"set":
				_set_property(parts[1] + ":" + parts[2] if parts.size() > 2 else parts[1])
			"call":
				var target := _scene.get_node_or_null(parts[1])
				if target == null:
					print("CAPTURE: noeud introuvable %s" % parts[1])
				else:
					target.call(parts[2])
				await _frames(1)
			"shot":
				await RenderingServer.frame_post_draw
				var image := root.get_texture().get_image()
				var path := _out_dir.path_join(parts[1] + ".png")
				image.save_png(path)
				print("CAPTURE: %s (%dx%d)" % [path, image.get_width(), image.get_height()])
			_:
				print("CAPTURE: etape inconnue %s" % step)
	quit()


# Copie le fichier du joueur (s'il existe) a la place de celui de la capture
func _isolate(real_path: String, capture_path: String) -> void:
	var capture_file := ProjectSettings.globalize_path(capture_path)
	if FileAccess.file_exists(capture_path):
		DirAccess.remove_absolute(capture_file)
	if FileAccess.file_exists(real_path):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(real_path), capture_file)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _key(key_name: String) -> void:
	var code := OS.find_keycode_from_string(key_name)
	if code == KEY_NONE:
		print("CAPTURE: touche inconnue %s" % key_name)
		return
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await _frames(2)


func _click(position_text: String) -> void:
	var xy := position_text.split(",")
	var at := Vector2(float(xy[0]), float(xy[1]))
	var motion := InputEventMouseMotion.new()
	motion.position = at
	Input.parse_input_event(motion)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await _frames(2)


func _set_property(spec: String) -> void:
	# spec = "chemin:prop=valeur"
	var colon := spec.find(":")
	var target := _scene.get_node_or_null(spec.substr(0, colon))
	var assignment := spec.substr(colon + 1)
	var equal := assignment.find("=")
	if target == null or equal < 0:
		print("CAPTURE: set invalide %s" % spec)
		return
	target.set(assignment.substr(0, equal), str_to_var(assignment.substr(equal + 1)))
