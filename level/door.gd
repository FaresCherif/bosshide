extends StaticBody2D

# La porte est prise dans un mur (Cloison) ; fermee, la piece derriere est dans le noir (Cache)
# jusqu'au mur droit du niveau, et s'eclaire en fondu a l'ouverture.

const COVER_FADE := 0.4

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _zone: Area2D = $Zone
@onready var _cover: ColorRect = $Cache


func is_open() -> bool:
	return $Visuel.open


# Etend la piece cachee jusqu'a right_x, en coordonnees du niveau (le bord gauche du mur droit)
func cover_until(right_x: float) -> void:
	_cover.size.x = LevelBounds.door_cover_width(position.x, _cover.position.x, right_x)


# Le joueur est colle a la porte, d'un cote ou de l'autre
func is_body_near(body: Node2D) -> bool:
	return _zone.overlaps_body(body)


# Ouverte, la porte reste dessinee (battant ouvert) mais ne bloque plus, et la piece s'eclaire.
# Le niveau rappelle open() a chaque frame une fois la porte ouverte : le fondu ne part qu'une fois.
func open() -> void:
	if is_open():
		return
	$Visuel.open = true
	_shape.set_deferred("disabled", true)
	# La piece noire s'eclaire
	Sfx.play(SoundBank.LIGHTS_ON)
	var fade := create_tween()
	fade.tween_property(_cover, "modulate:a", 0.0, COVER_FADE)
	fade.tween_callback(_cover.hide)
