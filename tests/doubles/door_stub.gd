extends Node2D

# Porte factice pour les tests des managers : seulement ouverte ou fermee, sans collision

var open := false


func is_open() -> bool:
	return open
