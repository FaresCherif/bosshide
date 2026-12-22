class_name Game
extends Node

# Menu principal, selecteur de niveau, puis niveaux charges un par un avec leurs scores

enum Screen { MENU, PHOTO, SHRED, SELECTOR, LEVEL, PAUSE, STORY, END, KEYS, WHEEL }

const LEVELS := [
	"res://levels/level_01.tscn",
	"res://levels/level_02.tscn",
	"res://levels/level_03.tscn",
	"res://levels/level_04.tscn",
	"res://levels/level_05.tscn",
	"res://levels/level_06.tscn",
	"res://levels/level_07.tscn",
	"res://levels/level_08.tscn",
	"res://levels/level_09.tscn",
	"res://levels/level_10.tscn",
	"res://levels/level_11.tscn",
]
const LEVEL_NODE_NAME := "Niveau"
# Scenes animees : l'intro apres Clock in, avant le niveau 1, et la fin avant le bilan annuel
const INTRO_SCENE := "res://story/intro.tscn"
const ENDING_SCENE := "res://story/ending.tscn"
const STORY_NODE_NAME := "Cinematique"
# Angle de chaque post-it du selecteur : toujours le meme pour un niveau donne
const TILTS := [-0.05, 0.035, -0.02, 0.045, -0.03, 0.025, -0.04, 0.015, -0.025, 0.04, -0.035]

# Badge du menu : le niveau demarre apres le bip de la pointeuse
const CLOCK_IN_DELAY := 0.5
const BADGE_PIVOT := Vector2(220, -64)
const BADGE_SWING := 0.035
const LED_RED := Color(0.85, 0.15, 0.2, 1)
const LED_GREEN := Color(0.25, 0.85, 0.4, 1)
# Post-its du choix de photo ; une tenue pas encore gagnee a sa photo assombrie
const ICON_CHOICE_SIZE := Vector2(124, 140)
const LOCKED_PHOTO_TINT := Color(0.45, 0.45, 0.45, 1)
const LOCKED_TOOLTIP := "Win it at the Rewards wheel"
const LOCKED_STAMP_WIDTH := 96.0
# Post-it du choix de photo : bandeau de rarete en haut, photo, puis le nom
const ICON_CHOICE_BAND := Rect2(10, 3, 104, 17)
const ICON_CHOICE_PHOTO := Rect2(29, 21, 66, 82)
const ICON_CHOICE_NAME := Rect2(4, 103, 116, 37)
const PICKER_NOTE := "Locked outfits are won at the Rewards wheel. Ask HR. Or don't."
const PICKER_LOCKED_NOTE := "%s is locked. Win it at the Rewards wheel."
const PICKER_NOTE_COLOR := Color(0.45, 0.43, 0.4, 1)
const PICKER_LOCKED_COLOR := Color(0.84, 0.15, 0.22, 1)
const PICKER_LOCKED_NOTE_TIME := 2.5
const WHEEL_BUTTON_TITLE := "Rewards"
# Touches qui font passer d'une option a l'autre (petit bruit de focus)
const NAVIGATION_ACTIONS := ["ui_up", "ui_down", "ui_left", "ui_right", "ui_focus_next", "ui_focus_prev"]

# Reglable pour que les tests n'attendent pas le bip
var clock_in_delay := CLOCK_IN_DELAY
# Faux pour aller droit au niveau 1 et au bilan, sans l'intro ni la fin (tests, scene de test du bilan)
var story_enabled := true
var _clocking_in := false
var _sequence := LevelSequence.new(LEVELS)
var _profile := EmployeeProfile.new()
var _sound := SoundSettings.new()
var _bindings := KeyBindings.new()
# Ecran sous le formulaire des touches (menu ou pause), ou il revient a la fermeture
var _keys_return := Screen.MENU
# Image ou une touche de navigation a ete pressee : le focus qui change alors vient du joueur
var _navigation_frame := -1
var _level: Node = null
var _story: Cutscene = null
var _screen := Screen.MENU

@onready var _background: ColorRect = $Interface/Fond
@onready var _level_label: Label = $Interface/Niveau
@onready var _end_screen: AnnualReview = $Interface/FinDuJeu
@onready var _menu: Control = $Interface/MenuPrincipal
@onready var _play_button: Button = $Interface/MenuPrincipal/Boutons/Jouer
@onready var _select_button: Button = $Interface/MenuPrincipal/Boutons/Choisir
@onready var _quit_button: Button = $Interface/MenuPrincipal/Boutons/Quitter
@onready var _shred_button: Button = $Interface/MenuPrincipal/Boutons/Broyeuse
@onready var _shred_dialog: Control = $Interface/MenuPrincipal/ConfirmationBroyage
@onready var _shred_confirm_button: Button = $Interface/MenuPrincipal/ConfirmationBroyage/Broyer
@onready var _shred_cancel_button: Button = $Interface/MenuPrincipal/ConfirmationBroyage/Garder
@onready var _badge: Control = $Interface/MenuPrincipal/Badge
@onready var _badge_led: ColorRect = $Interface/MenuPrincipal/Badge/Voyant
@onready var _access_granted: Label = $Interface/MenuPrincipal/Badge/Acces
@onready var _badge_photo: IdPhoto = $Interface/MenuPrincipal/Badge/Photo
@onready var _photo_button: Button = $Interface/MenuPrincipal/Badge/BoutonPhoto
@onready var _picker: Control = $Interface/MenuPrincipal/ChoixPhoto
@onready var _picker_icons: GridContainer = $Interface/MenuPrincipal/ChoixPhoto/Icones
@onready var _keep_button: Button = $Interface/MenuPrincipal/ChoixPhoto/Garder
@onready var _selector: Control = $Interface/Selecteur
@onready var _level_buttons: GridContainer = $Interface/Selecteur/Niveaux
@onready var _back_button: Button = $Interface/Selecteur/Retour
@onready var _pause: Control = $Interface/Pause
@onready var _pause_title: Label = $Interface/Pause/Titre
@onready var _resume_button: Button = $Interface/Pause/Boutons/Reprendre
@onready var _pause_select_button: Button = $Interface/Pause/Boutons/Selection
@onready var _pause_menu_button: Button = $Interface/Pause/Boutons/Menu
@onready var _speaker: PaSpeaker = $Interface/MenuPrincipal/HautParleur
@onready var _menu_volume: HSlider = $Interface/MenuPrincipal/HautParleur/Volume
@onready var _pause_volume: HSlider = $Interface/Pause/Son/Volume
@onready var _menu_music: HSlider = $Interface/MenuPrincipal/HautParleur/Musique
@onready var _pause_music: HSlider = $Interface/Pause/Musique/Volume
@onready var _keyboard_button: Button = $Interface/MenuPrincipal/Clavier
@onready var _pause_keys_button: Button = $Interface/Pause/Boutons/Touches
@onready var _key_form: KeyForm = $Interface/Touches
@onready var _wheel_button: Button = $Interface/MenuPrincipal/Roue
@onready var _wheel_panel: RewardWheelPanel = $Interface/MenuPrincipal/RoueGrande
@onready var _wall_items: Array[Control] = [$Interface/MenuPrincipal/Decor, $Interface/MenuPrincipal/HautParleur, $Interface/MenuPrincipal/Clavier, $Interface/MenuPrincipal/Roue, $Interface/MenuPrincipal/Badge, $Interface/MenuPrincipal/Slogan, $Interface/MenuPrincipal/Boutons]


func _ready() -> void:
	SaveData.load_into(_sequence, _profile)
	_sound.load_from()
	_bindings.load_from()
	_bindings.apply()
	_key_form.setup(_bindings)
	_key_form.closed.connect(_close_key_form)
	_key_form.bindings_changed.connect(_on_bindings_changed)
	_keyboard_button.pressed.connect(_open_key_form)
	_wheel_panel.setup(_profile)
	_wheel_panel.closed.connect(_close_wheel)
	_wheel_panel.changed.connect(_on_rewards_changed)
	_wheel_panel.outfit_worn.connect(_wear_outfit)
	_wheel_panel.busy_changed.connect(_on_wheel_busy_changed)
	_wheel_button.pressed.connect(_open_wheel)
	_show_coins()
	_pause_keys_button.pressed.connect(_open_key_form)
	for slider in [_menu_volume, _pause_volume]:
		slider.value_changed.connect(_on_volume_changed)
	for slider in [_menu_music, _pause_music]:
		slider.value_changed.connect(_on_music_volume_changed)
	_show_volume()
	# Chaque bouton du jeu clique, y compris ceux crees ensuite (post-its, niveaux)
	get_tree().node_added.connect(_add_click)
	for button in find_children("*", "BaseButton", true, false):
		_add_click(button)
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	_badge_photo.icon_id = _profile.icon_id()
	_play_button.pressed.connect(_on_jouer_pressed)
	_select_button.pressed.connect(_on_choisir_pressed)
	_quit_button.pressed.connect(_on_quitter_pressed)
	_quit_button.visible = can_quit(OS.has_feature("web"))
	# Sans Resign (version Web), Bas depuis la roue mene a la broyeuse
	if not _quit_button.visible:
		_wheel_button.focus_neighbor_bottom = _wheel_button.get_path_to(_shred_button)
	_back_button.pressed.connect(_on_retour_pressed)
	_resume_button.pressed.connect(_on_reprendre_pressed)
	_pause_select_button.pressed.connect(_on_selection_pressed)
	_pause_menu_button.pressed.connect(_on_menu_pressed)
	_photo_button.pressed.connect(_open_photo_picker)
	_keep_button.pressed.connect(_close_photo_picker)
	_shred_button.pressed.connect(_open_shred_dialog)
	_shred_confirm_button.pressed.connect(_shred_file)
	_end_screen.replay_requested.connect(_replay_all)
	_end_screen.selector_requested.connect(_show_selector)
	_shred_cancel_button.pressed.connect(_close_shred_dialog)
	for icon in EmployeeProfile.ICONS:
		_picker_icons.add_child(_new_icon_choice(icon["id"], icon["name"]))
	for i in LEVELS.size():
		_level_buttons.add_child(_new_level_post_it(i + 1))
	# La grille remet la rotation a zero a chaque tri : on repenche les post-its ensuite
	_level_buttons.sort_children.connect(_tilt_level_post_its)
	_show_menu()
	UiFx.swing(_badge, BADGE_PIVOT, BADGE_SWING)


func _unhandled_input(event: InputEvent) -> void:
	match _screen:
		Screen.PHOTO:
			if event.is_action_pressed("ui_cancel"):
				get_viewport().set_input_as_handled()
				_close_photo_picker()
		Screen.SHRED:
			if event.is_action_pressed("ui_cancel"):
				get_viewport().set_input_as_handled()
				_close_shred_dialog()
		Screen.WHEEL:
			# Pendant la rotation, Echap ne fait rien : on attend le lot
			if event.is_action_pressed("ui_cancel"):
				get_viewport().set_input_as_handled()
				if not _wheel_panel.is_busy():
					_close_wheel()
		Screen.KEYS:
			if event.is_action_pressed("ui_cancel"):
				get_viewport().set_input_as_handled()
				_close_key_form()
		Screen.SELECTOR:
			if event.is_action_pressed("ui_cancel"):
				_show_menu()
		Screen.PAUSE:
			if event.is_action_pressed("ui_cancel"):
				get_viewport().set_input_as_handled()
				_resume()
			elif event.is_action_pressed("restart"):
				get_viewport().set_input_as_handled()
				_restart_from_pause()
		Screen.END:
			if event.is_action_pressed("restart"):
				_replay_all()
			elif event.is_action_pressed("ui_cancel"):
				_show_selector()


# Chaque bouton fait un petit bruit au survol et un clic quand on l'appuie ; les boutons de l'ecran
# de menu passent la carte dans la pointeuse, Shred it, Back to work et les photos du badge ont
# leur propre son a la place du clic
func _add_click(node: Node) -> void:
	if not (node is BaseButton) or not is_ancestor_of(node) or node.has_meta(&"sfx"):
		return
	var button := node as BaseButton
	button.set_meta(&"sfx", true)
	button.mouse_entered.connect(_on_button_hovered.bind(button))
	if button in _menu_buttons():
		button.pressed.connect(_play_clock_in)
	elif not (button in [_shred_confirm_button, _resume_button, _wheel_panel.wear_button] or button.get_parent() == _picker_icons):
		button.pressed.connect(_play_click)


func _play_click() -> void:
	Sfx.play(SoundBank.CLICK)


func _play_clock_in() -> void:
	Sfx.play(SoundBank.CLOCK_IN)


func _on_button_hovered(button: BaseButton) -> void:
	if not button.disabled:
		Sfx.play(SoundBank.FOCUS)


func _input(event: InputEvent) -> void:
	for action: String in NAVIGATION_ACTIONS:
		if event.is_action_pressed(action, true):
			_navigation_frame = Engine.get_process_frames()
			return


# Seul le focus deplace par le joueur sonne, pas celui que le jeu donne en ouvrant un ecran
func _on_focus_changed(_control: Control) -> void:
	if Engine.get_process_frames() == _navigation_frame:
		Sfx.play(SoundBank.FOCUS)


# Les deux curseurs (haut-parleur du menu, pause cafe) reglent le meme volume, sauvegarde a part
func _on_volume_changed(value: float) -> void:
	_sound.set_volume(value)
	_show_volume()
	_sound.save()
	Sfx.play(SoundBank.CLICK)


# Le curseur Music ne regle que la musique (bus Music), sous le volume general
func _on_music_volume_changed(value: float) -> void:
	_sound.set_music_volume(value)
	_show_volume()
	_sound.save()
	Sfx.play(SoundBank.CLICK)


func _show_volume() -> void:
	for slider in [_menu_volume, _pause_volume]:
		slider.set_value_no_signal(_sound.volume())
	for slider in [_menu_music, _pause_music]:
		slider.set_value_no_signal(_sound.music_volume())
	_speaker.level = _sound.volume()
	AudioServer.set_bus_volume_db(0, _sound.volume_db())
	AudioServer.set_bus_mute(0, _sound.is_muted())
	var music_bus := AudioServer.get_bus_index(Music.BUS)
	AudioServer.set_bus_volume_db(music_bus, _sound.music_volume_db())
	AudioServer.set_bus_mute(music_bus, _sound.is_music_muted())


# Choix d'icone : post-it avec la photo dessinee et son nom ; une tenue pas encore gagnee
# porte le tampon LOCKED (voir _refresh_picker)
func _new_icon_choice(id: String, icon_name: String) -> Button:
	var button := Button.new()
	button.name = id
	button.custom_minimum_size = ICON_CHOICE_SIZE
	button.pressed.connect(_choose_icon.bind(id))
	var photo := IdPhoto.new()
	photo.name = "Photo"
	photo.icon_id = id
	photo.position = ICON_CHOICE_PHOTO.position
	photo.size = ICON_CHOICE_PHOTO.size
	photo.clip_contents = true
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(photo)
	var label := Label.new()
	label.name = "Nom"
	# Coupe le texte avant de le donner, sinon le label s'elargit a sa taille
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size", 15)
	label.text = icon_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = ICON_CHOICE_NAME.position
	label.size = ICON_CHOICE_NAME.size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(label)
	var stamp := Label.new()
	stamp.name = "Tampon"
	stamp.text = "LOCKED"
	stamp.theme_type_variation = &"StampLabel"
	stamp.add_theme_font_size_override("font_size", 18)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Centre sur la photo, tourne autour de son centre : il ne deborde pas du post-it
	stamp.size = Vector2(LOCKED_STAMP_WIDTH, 34)
	stamp.position = Vector2((ICON_CHOICE_SIZE.x - LOCKED_STAMP_WIDTH) / 2.0, ICON_CHOICE_PHOTO.get_center().y - 17)
	stamp.pivot_offset = stamp.size / 2.0
	stamp.rotation = -0.2
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp.visible = false
	button.add_child(stamp)
	button.add_child(_new_rarity_band(Rarity.of(id)))
	return button


# Bandeau a la couleur de la rarete de la tenue, son nom en petit (rien sur la tenue gratuite)
func _new_rarity_band(tier: String) -> Label:
	var band := Label.new()
	band.name = "Rarete"
	band.set_meta(&"tier", tier)
	band.visible = tier != ""
	band.text = Rarity.label(tier)
	band.position = ICON_CHOICE_BAND.position
	band.size = ICON_CHOICE_BAND.size
	band.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	band.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	band.add_theme_font_size_override("font_size", 12)
	band.add_theme_color_override("font_color", Color(0.13, 0.12, 0.12, 1))
	var style := StyleBoxFlat.new()
	style.bg_color = Rarity.color(tier)
	style.set_corner_radius_all(3)
	band.add_theme_stylebox_override("normal", style)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return band


# Les tenues pas encore gagnees restent atteignables au clavier, mais palies avec le tampon LOCKED :
# les choisir fait le buzzer et explique ou les gagner
func _refresh_picker() -> void:
	_show_picker_note(PICKER_NOTE, PICKER_NOTE_COLOR)
	for button: Button in _picker_icons.get_children():
		var owned := _profile.owns(button.name)
		button.set_meta(&"locked", not owned)
		button.get_node("Tampon").visible = not owned
		button.get_node("Photo").modulate = Color.WHITE if owned else LOCKED_PHOTO_TINT
		button.tooltip_text = "" if owned else LOCKED_TOOLTIP
		for state in ["normal", "hover", "pressed"]:
			if owned:
				button.remove_theme_stylebox_override(state)
			else:
				button.add_theme_stylebox_override(state, _picker.get_theme_stylebox("disabled", "Button"))


# Remet la note normale, sauf si une autre tenue verrouillee a ete choisie entre-temps
func _reset_picker_note(shown: String) -> void:
	if _picker.get_node("Note").text == shown:
		_show_picker_note(PICKER_NOTE, PICKER_NOTE_COLOR)


func _show_picker_note(text: String, color: Color) -> void:
	var note: Label = _picker.get_node("Note")
	note.text = text
	note.add_theme_color_override("font_color", color)


# Le menu reste visible sous le choix, mais ses boutons sont inactifs
func _open_photo_picker() -> void:
	_refresh_picker()
	_set_screen(Screen.PHOTO)
	_set_menu_enabled(false)
	_picker_icons.get_node(_profile.icon_id()).call_deferred("grab_focus")


func _close_photo_picker() -> void:
	_set_screen(Screen.MENU)
	_set_menu_enabled(true)
	_photo_button.call_deferred("grab_focus")


func _choose_icon(id: String) -> void:
	if not _profile.owns(id):
		Sfx.play(SoundBank.CODE_WRONG)
		var locked_note := PICKER_LOCKED_NOTE % EmployeeProfile.icon_name(id)
		_show_picker_note(locked_note, PICKER_LOCKED_COLOR)
		get_tree().create_timer(PICKER_LOCKED_NOTE_TIME).timeout.connect(_reset_picker_note.bind(locked_note))
		UiFx.shake(_picker_icons.get_node(id).get_node("Tampon"))
		return
	Sfx.play(SoundBank.PHOTO_SNAP)
	if _profile.select(id):
		_badge_photo.icon_id = id
		_save()
	_close_photo_picker()


# Comme le choix de photo : le menu reste visible mais inactif, le focus sur Keep it
func _open_shred_dialog() -> void:
	_set_screen(Screen.SHRED)
	_set_menu_enabled(false)
	_shred_cancel_button.call_deferred("grab_focus")


func _close_shred_dialog() -> void:
	_set_screen(Screen.MENU)
	_set_menu_enabled(true)
	_shred_button.call_deferred("grab_focus")


# Efface la sauvegarde et toute la progression, photo comprise
func _shred_file() -> void:
	Sfx.play(SoundBank.SHREDDER)
	SaveData.erase()
	_sequence.reset_progress()
	_profile.reset()
	_badge_photo.icon_id = _profile.icon_id()
	_show_coins()
	_close_shred_dialog()


# Le formulaire s'ouvre par-dessus le menu (inactif dessous) ou la pause (le niveau reste fige)
func _open_key_form() -> void:
	_keys_return = _screen
	_set_screen(Screen.KEYS)
	if _keys_return == Screen.MENU:
		_set_menu_enabled(false)
	_key_form.open()


func _close_key_form() -> void:
	_set_screen(_keys_return)
	if _keys_return == Screen.MENU:
		_set_menu_enabled(true)
		_keyboard_button.call_deferred("grab_focus")
	else:
		_pause_keys_button.call_deferred("grab_focus")


# Les affiches et les aides du niveau en cours nomment la nouvelle touche
func _on_bindings_changed() -> void:
	get_tree().call_group(KeyHintLabel.GROUP, "refresh_keys")


func _save() -> void:
	SaveData.save(_sequence, _profile)


# La roue s'ouvre par-dessus le menu, inactif dessous, comme le choix de photo
func _open_wheel() -> void:
	_set_screen(Screen.WHEEL)
	_set_menu_enabled(false)
	_wheel_panel.open()


func _close_wheel() -> void:
	_set_screen(Screen.MENU)
	_set_menu_enabled(true)
	_wheel_button.call_deferred("grab_focus")


# Pendant le tirage, la musique de la roue laisse la place au tambour et aux fanfares
func _on_wheel_busy_changed(busy: bool) -> void:
	Music.set_gain(MusicRules.WHEEL_BUSY_DB if busy else 0.0)


# Un tour vient d'etre paye : solde et tenues sauvegardes tout de suite
func _on_rewards_changed() -> void:
	_save()
	_show_coins()


# « Wear it » sur une tenue gagnee : elle devient la photo du badge
func _wear_outfit(id: String) -> void:
	Sfx.play(SoundBank.PHOTO_SNAP)
	if _profile.select(id):
		_badge_photo.icon_id = id
		_save()


# Le solde s'affiche sous la petite roue du mur (sans le remboursement d'une blague pas encore revelee)
func _show_coins() -> void:
	_wheel_button.text = "%s\n%s" % [WHEEL_BUTTON_TITLE, RewardWheel.balance_line(_wheel_panel.displayed_coins())]


# Les choix de l'ecran de menu : objets du mur (clavier compris) et photo du badge
func _menu_buttons() -> Array[BaseButton]:
	return [_play_button, _select_button, _shred_button, _quit_button, _photo_button, _keyboard_button, _wheel_button]


func _set_menu_enabled(enabled: bool) -> void:
	for button in _menu_buttons():
		button.disabled = not enabled
	_menu_volume.editable = enabled
	_menu_music.editable = enabled


# Post-it de niveau : bouton ligne, punaise au coin, tampon LOCKED si verrouille
func _new_level_post_it(number: int) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"StickyButton"
	button.custom_minimum_size = Vector2(160, 130)
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(_on_level_button_pressed.bind(number))
	var pin := PushPin.new()
	pin.name = "Punaise"
	pin.position = Vector2(-10, -12)
	pin.size = Vector2(34, 34)
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(pin)
	var stamp := Label.new()
	stamp.name = "Tampon"
	stamp.text = "LOCKED"
	stamp.theme_type_variation = &"StampLabel"
	# Dans la marge du haut, pour laisser lisible le texte du niveau
	stamp.add_theme_font_size_override("font_size", 20)
	stamp.position = Vector2(42, -4)
	stamp.rotation = -0.12
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp.visible = false
	button.add_child(stamp)
	# Placard de menage trouve dans ce niveau : un petit balai dans le coin, rien sinon (c'est un secret)
	var broom := BroomBadge.new()
	broom.name = "Balai"
	broom.position = Vector2(12, 90)
	broom.size = Vector2(30, 30)
	broom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	broom.visible = false
	button.add_child(broom)
	return button


func _tilt_level_post_its() -> void:
	for i in _level_buttons.get_child_count():
		var button: Control = _level_buttons.get_child(i)
		button.pivot_offset = button.size / 2.0
		button.rotation = TILTS[i % TILTS.size()]


# Un seul ecran visible a la fois
func _set_screen(screen: Screen) -> void:
	_screen = screen
	# Sous le formulaire des touches, l'ecran d'ou il a ete ouvert reste affiche
	var shown := _keys_return if screen == Screen.KEYS else screen
	_background.visible = shown in [Screen.MENU, Screen.PHOTO, Screen.SHRED, Screen.WHEEL, Screen.SELECTOR, Screen.END]
	_menu.visible = shown in [Screen.MENU, Screen.PHOTO, Screen.SHRED, Screen.WHEEL]
	_wheel_panel.visible = shown == Screen.WHEEL
	# L'ecran de la roue couvre tout : les objets du mur, caches derriere, ne sont plus dessines
	for wall_item: Control in _wall_items:
		wall_item.visible = shown != Screen.WHEEL
	_picker.visible = shown == Screen.PHOTO
	_shred_dialog.visible = shown == Screen.SHRED
	_selector.visible = shown == Screen.SELECTOR
	_level_label.visible = shown == Screen.LEVEL or shown == Screen.PAUSE
	_pause.visible = shown == Screen.PAUSE
	_end_screen.visible = shown == Screen.END
	_key_form.visible = screen == Screen.KEYS
	_play_music()


# La musique suit l'ecran (MusicRules) ; quitter un niveau pour la pause le met en attente
func _play_music() -> void:
	var names := Screen.keys()
	var shown: String = names[_keys_return] if _screen == Screen.KEYS else names[_screen]
	Music.play(MusicRules.track_for(names[_screen], names[_keys_return]), MusicRules.gain_db_for(shown))


func _show_menu() -> void:
	_unload_level()
	_set_screen(Screen.MENU)
	_reset_badge()
	_play_button.call_deferred("grab_focus")


# Badge pret a etre passe : voyant rouge, boutons actifs
func _reset_badge() -> void:
	_clocking_in = false
	_badge_led.color = LED_RED
	_access_granted.visible = false
	_set_menu_enabled(true)


func _show_selector() -> void:
	_unload_level()
	_set_screen(Screen.SELECTOR)
	for i in _level_buttons.get_child_count():
		var button: Button = _level_buttons.get_child(i)
		var unlocked := _sequence.is_unlocked(i + 1)
		button.disabled = not unlocked
		button.text = _level_button_text(i + 1, unlocked)
		button.get_node("Tampon").visible = not unlocked
		button.get_node("Balai").visible = unlocked and _sequence.has_closet(i + 1)
	_level_buttons.get_child(0).call_deferred("grab_focus")


func _level_button_text(number: int, unlocked: bool) -> String:
	if not unlocked:
		return "Level %d\n(locked by HR)" % number
	if _sequence.has_best_score(number):
		return "Level %d\nBest: %d" % [number, _sequence.best_score(number)]
	return "Level %d" % number


func _load_current_level() -> void:
	_unload_level()
	if _sequence.is_finished():
		if story_enabled:
			_play_story(ENDING_SCENE, _show_annual_review)
		else:
			_show_annual_review()
		return
	# Chaque niveau (et chaque rejeu) repart du debut de sa musique ; l'ecran la trouve deja lancee
	Music.start_level()
	_set_screen(Screen.LEVEL)
	var scene: PackedScene = load(_sequence.current_path())
	_level = scene.instantiate()
	_level.name = LEVEL_NODE_NAME
	_level.closet_found.connect(_sequence.record_closet)
	_level.succeeded.connect(_on_level_succeeded)
	_level.restart_requested.connect(_on_level_restart_requested)
	_level.next_requested.connect(_on_level_next_requested)
	_level.menu_requested.connect(_on_level_menu_requested)
	_level.pause_requested.connect(_on_level_pause_requested)
	_level.wheel_requested.connect(_on_level_wheel_requested)
	add_child(_level)
	_level.configure(_sequence.level_number(), _sequence.is_last())
	_level.set_employee_icon(_profile.icon_id())
	_level_label.text = "Level %d/%d" % [_sequence.level_number(), _sequence.level_count()]


# Fin des niveaux : le total de la partie est compare au record, sauvegarde, puis affiche sur le diplome
func _show_annual_review() -> void:
	var is_new := _sequence.record_total()
	_save()
	_set_screen(Screen.END)
	_end_screen.show_review(_sequence.total_score(), _sequence.best_total(), is_new, _profile.icon_id())


# Rejoue toute l'annee depuis le niveau 1 (R ou Play again sur le diplome)
func _replay_all() -> void:
	_sequence.restart_all()
	_load_current_level()


# Joue une scene animee, puis then. Le signal est differe : la scene n'est pas retiree
# pendant qu'elle traite une touche.
func _play_story(path: String, then: Callable) -> void:
	_unload_level()
	_unload_story()
	_set_screen(Screen.STORY)
	var scene: PackedScene = load(path)
	_story = scene.instantiate()
	_story.name = STORY_NODE_NAME
	_story.finished.connect(_on_story_finished.bind(then), CONNECT_DEFERRED)
	add_child(_story)
	_story.set_employee_icon(_profile.icon_id())


func _on_story_finished(then: Callable) -> void:
	_unload_story()
	then.call()


func _unload_story() -> void:
	if _story == null:
		return
	remove_child(_story)
	_story.queue_free()
	_story = null


# Le niveau est retire tout de suite pour que le suivant puisse prendre son nom
func _unload_level() -> void:
	if _level == null:
		return
	remove_child(_level)
	_level.queue_free()
	_level = null


# Le badge est accepte (voyant vert, ACCESS GRANTED), puis le niveau 1 demarre
func _on_jouer_pressed() -> void:
	if _clocking_in:
		return
	_clocking_in = true
	_set_menu_enabled(false)
	_badge_led.color = LED_GREEN
	_access_granted.visible = true
	UiFx.stamp(_access_granted, _access_granted.rotation)
	if clock_in_delay <= 0.0:
		_start_first_level()
		return
	var tween := create_tween()
	tween.tween_interval(clock_in_delay)
	tween.tween_callback(_start_first_level)


# Clock in : l'intro, puis le niveau 1. Les autres chemins vers le niveau 1 (selecteur, R ou
# Play again sur le diplome) n'ont pas d'intro.
func _start_first_level() -> void:
	if story_enabled:
		_play_story(INTRO_SCENE, _start_level_one)
	else:
		_start_level_one()


func _start_level_one() -> void:
	_sequence.select(1)
	_load_current_level()


func _on_choisir_pressed() -> void:
	_show_selector()


func _on_quitter_pressed() -> void:
	get_tree().quit()


# Un navigateur ne laisse pas le jeu fermer son onglet : Resign est cache sur le web
static func can_quit(is_web: bool) -> bool:
	return not is_web


func _on_retour_pressed() -> void:
	_show_menu()


func _on_level_button_pressed(number: int) -> void:
	if _sequence.select(number):
		_load_current_level()


# Chaque reussite paie des pieces, la moitie pour un niveau deja reussi
func _on_level_succeeded(score: int) -> void:
	var number := _sequence.level_number()
	var replay := _sequence.has_best_score(number)
	var is_new := _sequence.record_score(score)
	var coins := RewardWheel.coins_for(score, number, replay)
	_profile.earn(coins)
	_save()
	_show_coins()
	_level.show_best(_sequence.best_score(number), is_new)
	_level.show_coins(coins, replay)
	_level.show_wheel_offer(_profile.coins(), RewardWheel.can_spin(_profile.coins(), _profile.owned()))


# La roue de l'ecran de reussite : retour au menu, la roue ouverte par-dessus
func _on_level_wheel_requested() -> void:
	_show_menu()
	_open_wheel()


func _on_level_restart_requested() -> void:
	_load_current_level()


func _on_level_next_requested() -> void:
	_sequence.advance()
	_load_current_level()


func _on_level_menu_requested() -> void:
	_show_selector()


# Le niveau reste charge mais fige : joueur, managers et chrono s'arretent
func _on_level_pause_requested() -> void:
	_level.process_mode = Node.PROCESS_MODE_DISABLED
	Sfx.play(SoundBank.COFFEE)
	_set_screen(Screen.PAUSE)
	UiFx.pop_in(_pause_title)
	_resume_button.call_deferred("grab_focus")


# Fin de la pause : la tasse est reposee
func _resume() -> void:
	Sfx.play(SoundBank.COFFEE_DONE)
	_level.process_mode = Node.PROCESS_MODE_INHERIT
	_set_screen(Screen.LEVEL)


# La touche rejouer en pause : la tasse est reposee et la mission repart de zero
func _restart_from_pause() -> void:
	Sfx.play(SoundBank.COFFEE_DONE)
	_load_current_level()


func _on_reprendre_pressed() -> void:
	_resume()


func _on_selection_pressed() -> void:
	_show_selector()


func _on_menu_pressed() -> void:
	_show_menu()
