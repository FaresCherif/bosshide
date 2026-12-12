extends Node

# Scene de test manuel de la roue des recompenses (F6), hors de Game.LEVELS : lance le jeu sur
# le menu avec 1000 pieces de plus a chaque lancement, sans l'intro. La sauvegarde va dans son
# propre fichier, garde d'un lancement a l'autre (les tenues gagnees restent ; la broyeuse l'efface).

const SAVE_PATH := "user://test_roue.cfg"
const GIFT := 1000

var _previous_save_path := ""


# Avant que le jeu (enfant) ne lise la sauvegarde dans son _ready
func _init() -> void:
	_previous_save_path = SaveData.path
	SaveData.path = SAVE_PATH


func _ready() -> void:
	var game: Game = $Jeu
	game.clock_in_delay = 0.0
	game.story_enabled = false
	game._profile.earn(GIFT)
	game._save()
	game._show_coins()


func _exit_tree() -> void:
	SaveData.path = _previous_save_path
