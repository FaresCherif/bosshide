class_name KeyHintLabel
extends Label

# Ligne d'aide qui nomme des touches : son texte est un modele ({restart}, {work}...) mis en forme
# avec les touches choisies par le joueur (KeyBindings.format), et refait quand elles changent.

const GROUP := "key_labels"

var template := ""


func _ready() -> void:
	template = text
	add_to_group(GROUP)
	refresh_keys()


func refresh_keys() -> void:
	text = KeyBindings.format(template)
