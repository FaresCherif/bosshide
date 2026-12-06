class_name TutorialSign
extends Node2D

# Affiche de tutoriel scotchee au mur : purement decorative, le texte est regle par niveau.
# {work}, {grab_key}... y deviennent les touches choisies par le joueur (KeyBindings.format).

@export_multiline var text := "":
	set(value):
		text = value
		if is_node_ready():
			refresh_keys()

@onready var _label: Label = $Feuille/Texte


func _ready() -> void:
	add_to_group(KeyHintLabel.GROUP)
	refresh_keys()


func refresh_keys() -> void:
	_label.text = displayed_text()


func displayed_text() -> String:
	return KeyBindings.format(text)
