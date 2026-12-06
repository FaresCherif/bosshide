class_name InteractionHint
extends RefCounted

# Ce que fait la touche E selon la position du joueur, sans dependre de l'arbre.
# La cle se prend avec une autre touche (F par defaut, action grab_key) : can_grab_key.

enum Action { NONE, TYPE_CODE, READ_CODE, OPEN_DOOR, LOCKED_DOOR, WORK, STOP_WORK }

# {work} devient la touche choisie par le joueur (KeyBindings.format)
const LABELS := {
	Action.NONE: "",
	Action.TYPE_CODE: "{work}: type the code",
	Action.READ_CODE: "{work}: read the post-it",
	Action.OPEN_DOOR: "{work}: open the door",
	Action.LOCKED_DOOR: "Locked - find the key",
	Action.WORK: "{work}: pretend to work",
	Action.STOP_WORK: "{work}: stop pretending",
}


# Cles de state : can_act, at_keypad (porte du digicode fermee et a portee), on_post_it,
# at_door, door_open, has_key, on_key (cle encore sur le bureau et a portee), working, on_desk.
# L'ordre suit les priorites de la touche E : digicode, post-it, porte, bureau.
static func resolve(state: Dictionary) -> Action:
	if not state["can_act"]:
		return Action.NONE
	if state["at_keypad"]:
		return Action.TYPE_CODE
	if state["on_post_it"]:
		return Action.READ_CODE
	var door_closed: bool = state["at_door"] and not state["door_open"]
	if door_closed and state["has_key"]:
		return Action.OPEN_DOOR
	if door_closed:
		return Action.LOCKED_DOOR
	if state["working"]:
		return Action.STOP_WORK
	if state["on_desk"]:
		return Action.WORK
	return Action.NONE


# F prend la cle a portee, meme en fouillant l'armoire ou elle est posee
static func can_grab_key(state: Dictionary) -> bool:
	return state["can_act"] and state["on_key"]


static func label(action: Action) -> String:
	return KeyBindings.format(LABELS[action])


# Texte de la touche dessinee au-dessus de la cle
static func grab_key_label() -> String:
	return KeyBindings.label("grab_key")
