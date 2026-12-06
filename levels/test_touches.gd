extends "res://level/level.gd"

# Scene de test manuel des touches (F6), hors de Game.LEVELS : F6 ne passe pas par le jeu,
# donc elle applique elle-meme les touches sauvegardees, avant que le niveau ne les lise.


func _init() -> void:
	var bindings := KeyBindings.new()
	bindings.load_from()
	bindings.apply()
