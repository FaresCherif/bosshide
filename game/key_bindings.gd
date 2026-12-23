class_name KeyBindings
extends RefCounted

# Touches du jeu que le joueur peut changer : deux cases par action (principale, secondaire).
# Range dans le fichier des reglages, avec le volume : broyer son dossier ne les remet pas a zero.
# apply() ecrit les touches dans l'InputMap ; label() et format() relisent l'InputMap pour les textes.

enum Result { OK, SWAPPED, RESERVED, DENIED, UNCHANGED }

const ACTIONS := ["move_left", "move_right", "move_up", "move_down", "work", "grab_key", "whistle", "restart", "next_level"]
const NAMES := {
	"move_left": "Walk left",
	"move_right": "Walk right",
	"move_up": "Step back",
	"move_down": "Step forward",
	"work": "Work / interact",
	"grab_key": "Grab the key",
	"whistle": "Whistle innocently",
	"restart": "Redo the mission",
	"next_level": "Next mission",
}
# KEY_NONE : case vide (seulement la secondaire)
const DEFAULTS := {
	"move_left": [KEY_LEFT, KEY_Q],
	"move_right": [KEY_RIGHT, KEY_D],
	# Haut : vers le couloir du fond, Bas : retour devant (seulement a une ouverture de la cloison)
	"move_up": [KEY_UP, KEY_Z],
	"move_down": [KEY_DOWN, KEY_S],
	"work": [KEY_E, KEY_NONE],
	"grab_key": [KEY_F, KEY_NONE],
	# Siffloter attire la RH (Whistle)
	"whistle": [KEY_A, KEY_NONE],
	"restart": [KEY_R, KEY_NONE],
	"next_level": [KEY_ENTER, KEY_KP_ENTER],
}
const SLOTS := 2
const SECTION := "keys"
# Echap (pause, menus), Retour arriere et chiffres (digicode, quiz) gardent leur role ; Suppr vide une case
const RESERVED := [KEY_ESCAPE, KEY_BACKSPACE, KEY_DELETE]

# Le meme fichier que le volume ; les tests le redirigent (tests/pre_run_hook.gd)
static var path := "user://settings.cfg"

var _keys := {}


func _init() -> void:
	reset()


func keys(action: String) -> Array:
	return _keys[action].duplicate()


func reset() -> void:
	for action: String in ACTIONS:
		_keys[action] = DEFAULTS[action].duplicate()


# L'action et la case qui ont deja cette touche, ou un dictionnaire vide
func holder(keycode: int) -> Dictionary:
	for action: String in ACTIONS:
		var slot: int = _keys[action].find(keycode)
		if keycode != KEY_NONE and slot != -1:
			return {"action": action, "slot": slot}
	return {}


# Une touche deja prise ailleurs est echangee avec celle de la case, sauf si une case principale
# se retrouvait vide
func assign(action: String, slot: int, keycode: int, physical: int = KEY_NONE) -> Result:
	if is_reserved(keycode, physical):
		return Result.RESERVED
	var current: int = _keys[action][slot]
	if keycode == current:
		return Result.UNCHANGED
	var other := holder(keycode)
	if other.is_empty():
		_keys[action][slot] = keycode
		return Result.OK
	if current == KEY_NONE and other["slot"] == 0:
		return Result.DENIED
	_keys[other["action"]][other["slot"]] = current
	_keys[action][slot] = keycode
	return Result.SWAPPED


func clear(action: String, slot: int) -> bool:
	if slot == 0:
		return false
	_keys[action][slot] = KEY_NONE
	return true


static func is_reserved(keycode: int, physical: int = KEY_NONE) -> bool:
	if keycode == KEY_NONE or keycode in RESERVED:
		return true
	# Le digicode lit les chiffres par leur position : sur un AZERTY, la touche du 1 donne &, et sans
	# Verr Num le 7 du pave donne Debut
	return _is_digit(keycode) or _is_digit(physical)


static func _is_digit(keycode: int) -> bool:
	return (keycode >= KEY_0 and keycode <= KEY_9) or (keycode >= KEY_KP_0 and keycode <= KEY_KP_9)


func apply() -> void:
	for action: String in ACTIONS:
		InputMap.action_erase_events(action)
		for keycode: int in _keys[action]:
			if keycode != KEY_NONE:
				var event := InputEventKey.new()
				event.device = -1
				event.keycode = keycode
				InputMap.action_add_event(action, event)


# Nom de la touche principale de l'action, tel que le jeu la lit
static func label(action: String) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and event.keycode != KEY_NONE:
			return OS.get_keycode_string(event.keycode)
	return "?"


# {work}, {grab_key}... deviennent le nom de la touche de l'action
static func format(text: String) -> String:
	for action: String in ACTIONS:
		text = text.replace("{%s}" % action, label(action))
	return text


# Une valeur fausse laisse les touches par defaut de son action ; si deux actions finissent
# avec la meme touche, tout revient aux touches par defaut
func load_from(file_path := "") -> void:
	var config := ConfigFile.new()
	if config.load(_resolve(file_path)) != OK:
		return
	for action: String in ACTIONS:
		if not config.has_section_key(SECTION, action):
			continue
		var value: Variant = config.get_value(SECTION, action)
		if _is_valid(value):
			_keys[action] = [int(value[0]), int(value[1])]
	if _has_duplicates():
		reset()


func _is_valid(value: Variant) -> bool:
	if typeof(value) != TYPE_ARRAY or value.size() != SLOTS:
		return false
	for i in SLOTS:
		if typeof(value[i]) != TYPE_INT:
			return false
		if value[i] == KEY_NONE and i > 0:
			continue
		if is_reserved(value[i]):
			return false
	return value[0] != value[1]


func _has_duplicates() -> bool:
	var seen := {}
	for action: String in ACTIONS:
		for keycode: int in _keys[action]:
			if keycode == KEY_NONE:
				continue
			if seen.has(keycode):
				return true
			seen[keycode] = true
	return false


# Relit le fichier pour garder le volume qui y est range
func save(file_path := "") -> void:
	var config := ConfigFile.new()
	config.load(_resolve(file_path))
	for action: String in ACTIONS:
		config.set_value(SECTION, action, _keys[action])
	config.save(_resolve(file_path))


static func erase(file_path := "") -> void:
	var target := _resolve(file_path)
	if FileAccess.file_exists(target):
		DirAccess.remove_absolute(target)


static func _resolve(file_path: String) -> String:
	return file_path if file_path != "" else path
