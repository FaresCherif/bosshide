class_name SoundBank
extends RefCounted

# Les bruitages du jeu : un fichier WAV par son, genere par tools/make_sounds.py
# (sons de synthese choisis sur la planche "Bruitages BossHide").

const ROOT := "res://assets/sounds/"

const STEP := "step"
const SEARCH_DRAWER := "search_drawer"
const TYPE_KEYS := "type_keys"
const BUSTED := "busted"
const HEARTBEAT := "heartbeat"
const KEY_GRAB := "key_grab"
const DOOR_UNLOCK := "door_unlock"
const LIGHTS_ON := "lights_on"
const CODE_WRONG := "code_wrong"
const CODE_RIGHT := "code_right"
const POSTIT_PEEL := "postit_peel"
const QUIZ_BUBBLE := "quiz_bubble"
const QUIZ_RIGHT := "quiz_right"
const QUIZ_WRONG := "quiz_wrong"
const RUSH_STEP := "rush_step"
const SUCCESS := "success"
const PAPER_UNROLL := "paper_unroll"
const STAMP := "stamp"
const CLOCK_IN := "clock_in"
const CLICK := "click"
const SHREDDER := "shredder"
const COFFEE := "coffee"
const COFFEE_DONE := "coffee_done"
const FOCUS := "focus"
const PHOTO_SNAP := "photo_snap"
# Le joueur sifflote, et la RH qui l'entend (« hm? »)
const WHISTLE := "whistle"
const HR_HEARS := "hr_hears"
# Roue des recompenses : un picot sous l'aiguille, une tenue gagnee (Common et Rare ; Epic et
# Legendary ont leur feu d'artifice), une case blague et le roulement pendant la rotation
const WHEEL_TICK := "wheel_tick"
const WHEEL_WIN := "wheel_win"
const WHEEL_JOKE := "wheel_joke"
const WHEEL_EPIC := "wheel_epic"
const WHEEL_LEGENDARY := "wheel_legendary"
const WHEEL_DRUMROLL := "wheel_drumroll"
const KEYPAD_PREFIX := "keypad_"
# Touches du digicode qui ont leur tonalite (la touche ok joue le bon ou le mauvais code)
const KEYPAD_KEYS := ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "back"]

const IDS := [
	STEP, SEARCH_DRAWER, TYPE_KEYS, BUSTED, HEARTBEAT, KEY_GRAB, DOOR_UNLOCK, LIGHTS_ON,
	CODE_WRONG, CODE_RIGHT, POSTIT_PEEL, QUIZ_BUBBLE, QUIZ_RIGHT, QUIZ_WRONG, RUSH_STEP,
	SUCCESS, PAPER_UNROLL, STAMP, CLOCK_IN, CLICK, SHREDDER, COFFEE, COFFEE_DONE, FOCUS, PHOTO_SNAP,
	WHISTLE, HR_HEARS, WHEEL_TICK, WHEEL_WIN, WHEEL_JOKE, WHEEL_EPIC, WHEEL_LEGENDARY, WHEEL_DRUMROLL,
	"keypad_0", "keypad_1", "keypad_2", "keypad_3", "keypad_4", "keypad_5", "keypad_6",
	"keypad_7", "keypad_8", "keypad_9", "keypad_back",
]


static func has(id: String) -> bool:
	return id in IDS


# Chemin du fichier d'un son, ou "" pour un son inconnu
static func path(id: String) -> String:
	return ROOT + id + ".wav" if has(id) else ""


# Tonalite d'une touche du digicode (KeypadKeys : "0".."9", "back"), "" pour les autres
static func keypad_sound(key: String) -> String:
	return KEYPAD_PREFIX + key if key in KEYPAD_KEYS else ""


# Au travail : le tiroir d'une armoire qu'on fouille, ou le clavier du bureau du joueur
static func work_sound(searching: bool) -> String:
	return SEARCH_DRAWER if searching else TYPE_KEYS
