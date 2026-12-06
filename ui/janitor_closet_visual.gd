@tool
class_name JanitorClosetVisual
extends Control

# Placard de menage dans le mur du fond (affichage seulement) : porte etroite grise, petite plaque
# "JANITOR", seau et serpillere a cote. Discret : il ne ressemble pas a une sortie.
# occupied : une affichette "CLOSED FOR CLEANING" pend a la poignee (le joueur s'y est enferme).
# Coordonnees locales : milieu de la porte a x = 0, le placard est a la hauteur du corps du joueur
# du couloir 2 ; sa porte s'ouvre dans le mur du fond, au pied duquel FLOOR_Y.

const FLOOR_Y := LaneRules.BOSS_FEET_Y - LaneRules.LANE_2_Y
const DOOR_SIZE := Vector2(40, 110)
const DOOR := Color(0.42, 0.44, 0.46, 1)
const FRAME := Color(0.3, 0.31, 0.33, 1)
const PLATE := Color(0.85, 0.85, 0.8, 1)
const BUCKET := Color(0.85, 0.7, 0.15, 1)
const MOP := Color(0.8, 0.78, 0.7, 1)
const HANGER := Color(0.95, 0.9, 0.75, 1)
const INK := Color(0.12, 0.12, 0.14, 1)
const RED := Color(0.75, 0.15, 0.15, 1)

@export var occupied := false:
	set(value):
		occupied = value
		queue_redraw()


func door_rect() -> Rect2:
	return Rect2(-DOOR_SIZE.x / 2.0, FLOOR_Y - DOOR_SIZE.y, DOOR_SIZE.x, DOOR_SIZE.y)


func _draw() -> void:
	var door := door_rect()
	draw_rect(door.grow(3), FRAME)
	draw_rect(door, DOOR)
	draw_rect(Rect2(door.position + Vector2(5, 8), Vector2(door.size.x - 10, 36)), DOOR.lightened(0.06))
	# Poignee
	var knob := Vector2(door.end.x - 7, door.get_center().y + 6)
	draw_circle(knob, 2.5, INK)
	# Plaque discrete
	var plate := Rect2(door.position + Vector2(5, 52), Vector2(door.size.x - 10, 10))
	draw_rect(plate, PLATE)
	draw_string(get_theme_default_font(), Vector2(plate.position.x, plate.end.y - 2.5), "JANITOR", HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 7, INK)
	# Seau jaune et serpillere contre le mur
	var bucket := Rect2(door.end.x + 6, FLOOR_Y - 16, 18, 16)
	draw_line(Vector2(bucket.position.x + 12, FLOOR_Y - 4), Vector2(bucket.position.x + 20, FLOOR_Y - 62), MOP.darkened(0.4), 2.0)
	draw_rect(bucket, BUCKET)
	draw_rect(bucket, INK, false, 1.0)
	draw_arc(Vector2(bucket.get_center().x, bucket.position.y), 8.0, PI, TAU, 10, INK, 1.0)
	if occupied:
		var hanger := Rect2(knob + Vector2(-26, 4), Vector2(30, 20))
		draw_line(knob, hanger.position + Vector2(hanger.size.x, 0), INK, 1.0)
		draw_rect(hanger, HANGER)
		draw_rect(hanger, RED, false, 1.0)
		var font := get_theme_default_font()
		draw_string(font, Vector2(hanger.position.x, hanger.position.y + 9), "CLOSED FOR", HORIZONTAL_ALIGNMENT_CENTER, hanger.size.x, 5, RED)
		draw_string(font, Vector2(hanger.position.x, hanger.position.y + 16), "CLEANING", HORIZONTAL_ALIGNMENT_CENTER, hanger.size.x, 5, RED)
