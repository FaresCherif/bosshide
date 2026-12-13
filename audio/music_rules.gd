class_name MusicRules
extends RefCounted

# Regles de la musique, sans arbre de scene : la piste de chaque ecran du jeu, quand la couche
# tension des niveaux monte, et son fondu. Les ecrans sont nommes comme Game.Screen.
# Les boucles sont generees par tools/make_music.py.

const NONE := ""
# Musique d'ascenseur : menu, choix de mission, formulaire des touches, pause, scenes, bilan
const MENU := "menu"
# Open space feutre : pendant un niveau, avec sa couche tension a part
const LEVEL := "level"
# Musique funky de la roue des recompenses
const WHEEL := "wheel"
# Ecrans de fin de niveau : ticket de reussite, avertissement RH (BUSTED! et TOO LATE!)
const SUCCESS := "success"
const FAILURE := "failure"

const PATHS := {
	MENU: "res://assets/music/menu_elevator.wav",
	LEVEL: "res://assets/music/level_open_space.wav",
	WHEEL: "res://assets/music/rewards_wheel.wav",
	SUCCESS: "res://assets/music/level_success.wav",
	FAILURE: "res://assets/music/level_failure.wav",
}
# Couche tension des niveaux, de la meme longueur que la boucle calme
const TENSION_PATH := "res://assets/music/level_open_space_tension.wav"

const SCREEN_TRACKS := {
	"MENU": MENU,
	"PHOTO": MENU,
	"SHRED": MENU,
	"SELECTOR": MENU,
	"PAUSE": MENU,
	"STORY": MENU,
	"END": MENU,
	"WHEEL": WHEEL,
	"LEVEL": LEVEL,
}
# Sous les scenes d'histoire, l'ascenseur joue plus doucement
const STORY_DB := -8.0
# Pendant le tirage de la roue, sa musique laisse la place au tambour et aux fanfares
const WHEEL_BUSY_DB := -18.0

# La musique de fin attend la fin du jingle : la fanfare (0,87 s) ou le dun dun DUN (1,34 s)
const END_DELAY_SUCCESS := 0.9
const END_DELAY_FAILURE := 1.4
# Une patrouille ou une RH a moins de cette distance, dans le meme couloir, fait monter la tension
const NEAR_DISTANCE := 250.0
# Fondus de la couche tension : elle monte vite, redescend lentement
const RISE_TIME := 0.8
const FALL_TIME := 2.0
# Volume d'une couche muette
const SILENT_DB := -80.0


static func path(track: String) -> String:
	return PATHS.get(track, "")


# Le formulaire des touches garde la musique de l'ecran d'ou il a ete ouvert
static func track_for(screen: String, keys_return := "") -> String:
	if screen == "KEYS":
		return track_for(keys_return)
	return SCREEN_TRACKS.get(screen, NONE)


static func end_track(succeeded: bool) -> String:
	return SUCCESS if succeeded else FAILURE


static func end_delay(succeeded: bool) -> float:
	return END_DELAY_SUCCESS if succeeded else END_DELAY_FAILURE


static func gain_db_for(screen: String) -> float:
	return STORY_DB if screen == "STORY" else 0.0


static func tension_wanted(in_boss_zone: bool, manager_near: bool, manager_attracted: bool, time_warning: bool) -> bool:
	return in_boss_zone or manager_near or manager_attracted or time_warning


# Le joueur dans la zone de detection d'un Boss (dx depuis le Boss), meme hors du tiers regarde
static func in_zone(dx: float, zone_width: float) -> bool:
	return absf(dx) <= zone_width / 2.0


static func manager_near(dx: float, same_lane: bool) -> bool:
	return same_lane and absf(dx) <= NEAR_DISTANCE


# Niveau de la couche tension (0 a 1) apres delta secondes vers sa cible
static func step(current: float, wanted: bool, delta: float) -> float:
	if wanted:
		return minf(1.0, current + delta / RISE_TIME)
	return maxf(0.0, current - delta / FALL_TIME)


static func tension_db(level: float) -> float:
	return SILENT_DB if level <= 0.0 else maxf(SILENT_DB, linear_to_db(level))
