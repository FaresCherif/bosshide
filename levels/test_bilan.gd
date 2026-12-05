extends Node

# Scene de test manuel du bilan annuel (F6), hors de Game.LEVELS : lance le jeu et enchaine
# les 10 niveaux avec des scores au hasard, sans l'intro ni la fin, pour arriver directement sur le diplome.
# La sauvegarde va dans son propre fichier, garde d'un lancement a l'autre : le meilleur total
# est donc parfois battu (New record!), parfois non.

const SAVE_PATH := "user://test_bilan.cfg"
const MIN_SCORE := 300
const MAX_SCORE := 950

var _previous_save_path := ""


# Avant que le jeu (enfant) ne lise la sauvegarde dans son _ready
func _init() -> void:
	_previous_save_path = SaveData.path
	SaveData.path = SAVE_PATH


func _ready() -> void:
	var game: Game = $Jeu
	game.clock_in_delay = 0.0
	game.story_enabled = false
	game._start_first_level()
	for i in Game.LEVELS.size():
		var level: Node = game.get_node(Game.LEVEL_NODE_NAME)
		level.succeeded.emit(randi_range(MIN_SCORE, MAX_SCORE))
		level.next_requested.emit()


func _exit_tree() -> void:
	SaveData.path = _previous_save_path
