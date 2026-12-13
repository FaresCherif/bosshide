class_name InteractionHint
extends RefCounted

# Ce que fait la touche E selon la position du joueur, sans dependre de l'arbre.
# La cle se prend avec une autre touche (F par defaut, action grab_key) : can_grab_key.

enum Action { NONE, TYPE_CODE, READ_CODE, OPEN_DOOR, LOCKED_DOOR, WORK, STOP_WORK, ENTER_CLOSET, LOCKED_CLOSET }

# {work} devient la touche choisie par le joueur (KeyBindings.format)
const LABELS := {
	Action.NONE: "",
	Action.TYPE_CODE: "{work}: type the code",
	Action.READ_CODE: "{work}: read the post-it",
	Action.OPEN_DOOR: "{work}: open the door",
	Action.LOCKED_DOOR: "Locked - find the key",
	Action.WORK: "{work}: pretend to work",
	Action.STOP_WORK: "{work}: stop pretending",
	Action.ENTER_CLOSET: "{work}: hide in the closet",
	Action.LOCKED_CLOSET: "Locked - janitors only",
}


# Cles de state : can_act, at_keypad (porte du digicode fermee et a portee), on_post_it,
# at_door, door_open, has_key, on_key (cle encore sur le bureau et a portee), working, on_desk ;
# et, dans les niveaux qui ont un placard de menage, at_closet, has_janitor_keys, on_janitor_keys.
# L'ordre suit les priorites de la touche E : digicode, post-it, porte, placard, bureau.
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
	if state.get("at_closet", false):
		return Action.ENTER_CLOSET if state.get("has_janitor_keys", false) else Action.LOCKED_CLOSET
	if state["working"]:
		return Action.STOP_WORK
	if state["on_desk"]:
		return Action.WORK
	return Action.NONE


# F prend la cle a portee, meme en fouillant l'armoire ou elle est posee, ou le trousseau du concierge
static func can_grab_key(state: Dictionary) -> bool:
	return state["can_act"] and (state["on_key"] or state.get("on_janitor_keys", false))


static func label(action: Action) -> String:
	return KeyBindings.format(LABELS[action])


# Texte de la touche dessinee au-dessus de la cle
static func grab_key_label() -> String:
	return KeyBindings.label("grab_key")


# Touche E dessinee au-dessus d'une porte : seulement quand E agit sur elle (ouvrir la porte a cle
# avec la cle, taper le code au digicode)
static func door_prompt(state: Dictionary) -> Action:
	var action := resolve(state)
	return action if action in [Action.OPEN_DOOR, Action.TYPE_CODE] else Action.NONE
