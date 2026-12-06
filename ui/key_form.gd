class_name KeyForm
extends Control

# Formulaire RH « Keyboard Accommodation Request » : une ligne par action, deux touches dessinees.
# Cliquer une case la met en ecoute, la touche pressee ensuite y est rangee (Echap annule, Suppr vide
# la case secondaire). Les regles (echange, touches reservees) sont dans KeyBindings ; chaque
# changement s'applique et se sauvegarde aussitot, comme le volume.

signal bindings_changed
signal closed

const LISTEN_TEXT := "Press a key..."
const EMPTY_TEXT := "-"
const NOTE_SWAPPED := "Swapped with %s. HR is aware."
const NOTE_SWAPPED_SPARE := "Main and spare keys swapped. Bold move."
const NOTE_RESERVED := "Reserved by management."
const NOTE_DENIED := "%s needs a key. Request denied."
const NOTE_CLEARED := "Spare key removed. Fewer keys, fewer problems."
const NOTE_RESET := "Back to factory settings. Nobody noticed."
const SLOT_SIZE := Vector2(150, 30)
const NAME_WIDTH := 290.0
const CAP_COLOR := Color(0.97, 0.97, 0.95, 1)
const LISTEN_COLOR := Color(1, 0.9, 0.35, 1)
const INK := Color(0.17, 0.17, 0.2, 1)
const FOCUS_COLOR := Color(0.84, 0.15, 0.24, 1)

var _bindings: KeyBindings
# Case en ecoute : {"action", "slot"}, vide sinon
var _listening := {}
var _idle_styles := _cap_styles(CAP_COLOR)
var _listen_styles := _cap_styles(LISTEN_COLOR)

@onready var _rows: VBoxContainer = $Lignes
@onready var _note: Label = $Note
@onready var _reset_button: Button = $Boutons/Reset
@onready var _submit_button: Button = $Boutons/Envoyer


func _ready() -> void:
	for action: String in KeyBindings.ACTIONS:
		_rows.add_child(_new_row(action))
	_reset_button.pressed.connect(_on_reset_pressed)
	_submit_button.pressed.connect(closed.emit)


func setup(bindings: KeyBindings) -> void:
	_bindings = bindings
	_refresh()


func open() -> void:
	_listening = {}
	_note.text = ""
	_refresh()
	visible = true
	_submit_button.call_deferred("grab_focus")


func is_listening() -> bool:
	return not _listening.is_empty()


func slot_button(action: String, slot: int) -> Button:
	return _rows.get_node_or_null("%s/Touche%d" % [action, slot])


# Nom de l'action et ses deux touches
func _new_row(action: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = action
	row.add_theme_constant_override("separation", 20)
	var label := Label.new()
	label.name = "Nom"
	label.text = KeyBindings.NAMES[action]
	label.custom_minimum_size = Vector2(NAME_WIDTH, 0)
	label.add_theme_font_size_override("font_size", 20)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	for slot in KeyBindings.SLOTS:
		var button := Button.new()
		button.name = "Touche%d" % slot
		button.custom_minimum_size = SLOT_SIZE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_font_size_override("font_size", 18)
		for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			button.add_theme_color_override(state, INK)
		button.pressed.connect(_on_slot_pressed.bind(action, slot))
		row.add_child(button)
	return row


func _on_slot_pressed(action: String, slot: int) -> void:
	_listening = {"action": action, "slot": slot}
	_note.text = ""
	_refresh()


# La touche pressee pendant l'ecoute va dans la case, avant que l'interface ou le jeu ne la lisent
func _input(event: InputEvent) -> void:
	if not visible or not is_listening():
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	get_viewport().set_input_as_handled()
	var action: String = _listening["action"]
	var slot: int = _listening["slot"]
	var key := event as InputEventKey
	match key.keycode:
		KEY_ESCAPE:
			_stop_listening()
		KEY_DELETE:
			if _bindings.clear(action, slot):
				_note.text = NOTE_CLEARED
				_changed()
			else:
				_refuse(NOTE_DENIED % KeyBindings.NAMES[action])
			_stop_listening()
		_:
			_assign(action, slot, key)


func _assign(action: String, slot: int, key: InputEventKey) -> void:
	var other := _bindings.holder(key.keycode)
	match _bindings.assign(action, slot, key.keycode, key.physical_keycode):
		KeyBindings.Result.RESERVED:
			# La case reste en ecoute : le joueur essaie une autre touche
			_refuse(NOTE_RESERVED)
			return
		KeyBindings.Result.DENIED:
			_refuse(NOTE_DENIED % KeyBindings.NAMES[other["action"]])
		KeyBindings.Result.SWAPPED:
			_note.text = NOTE_SWAPPED_SPARE if other["action"] == action else NOTE_SWAPPED % KeyBindings.NAMES[other["action"]]
			_changed()
		KeyBindings.Result.OK:
			_note.text = ""
			_changed()
	_stop_listening()


func _refuse(note: String) -> void:
	_note.text = note
	Sfx.play(SoundBank.CODE_WRONG)


func _stop_listening() -> void:
	var focused := slot_button(_listening["action"], _listening["slot"])
	_listening = {}
	_refresh()
	focused.grab_focus()


func _on_reset_pressed() -> void:
	_listening = {}
	_bindings.reset()
	_note.text = NOTE_RESET
	_changed()
	_refresh()


func _changed() -> void:
	_bindings.apply()
	_bindings.save()
	bindings_changed.emit()


func _refresh() -> void:
	if _bindings == null or not is_node_ready():
		return
	for action: String in KeyBindings.ACTIONS:
		var keys := _bindings.keys(action)
		for slot in KeyBindings.SLOTS:
			var button := slot_button(action, slot)
			var listening: bool = is_listening() and _listening["action"] == action and _listening["slot"] == slot
			button.text = LISTEN_TEXT if listening else _key_text(keys[slot])
			var styles := _listen_styles if listening else _idle_styles
			for state: String in styles:
				button.add_theme_stylebox_override(state, styles[state])


func _key_text(keycode: int) -> String:
	return EMPTY_TEXT if keycode == KEY_NONE else OS.get_keycode_string(keycode)


# Touche de clavier dessinee : fond clair, bord sombre plus epais en bas, jaune quand elle ecoute
static func _cap_styles(color: Color) -> Dictionary:
	var styles := {}
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(6)
		style.content_margin_left = 8
		style.content_margin_right = 8
		if state == "focus":
			# Contour au marqueur rouge, comme les post-its du theme
			style.draw_center = false
			style.border_color = FOCUS_COLOR
			style.set_border_width_all(3)
		else:
			style.bg_color = color.darkened(0.06) if state == "hover" else color
			style.border_color = INK
			style.set_border_width_all(2)
			style.border_width_bottom = 2 if state == "pressed" else 5
		styles[state] = style
	return styles
