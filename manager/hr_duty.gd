class_name HrDuty
extends RefCounted

# La RH reste de face a son poste. Un sifflement l'attire : elle marche jusqu'a l'endroit du bruit,
# cherche SEARCH_TIME secondes en regardant a gauche et a droite tour a tour, puis rentre a son poste
# et se remet de face. Un nouveau sifflement la fait repartir, quel que soit son etat.

enum State { POSTED, ATTRACTED, SEARCHING, RETURNING }

const SPEED := 150.0
const SEARCH_TIME := 3.0
# Elle change de cote toutes les LOOK_PERIOD secondes pendant sa recherche
const LOOK_PERIOD := 0.75

var _post_x: float
var _x: float
var _speed: float
var _direction := 1
var _state := State.POSTED
var _target := 0.0
var _search_left := 0.0


func _init(post_x: float, speed := SPEED) -> void:
	_post_x = post_x
	_x = post_x
	_speed = speed


func get_x() -> float:
	return _x


func get_post_x() -> float:
	return _post_x


func get_state() -> State:
	return _state


# Le cote regarde (-1 gauche, 1 droite) quand elle n'est pas de face
func get_direction() -> int:
	return _direction


# Vitesse du moment : 0 a son poste et pendant la recherche
func get_speed() -> float:
	return _speed if _state == State.ATTRACTED or _state == State.RETURNING else 0.0


# De face seulement a son poste ; de profil en marche et pendant la recherche
func is_front() -> bool:
	return _state == State.POSTED


# Elle a entendu quelque chose : le « ? » reste tant qu'elle va voir ou cherche
func is_alerted() -> bool:
	return _state == State.ATTRACTED or _state == State.SEARCHING


func hear(target_x: float) -> void:
	_target = target_x
	_state = State.ATTRACTED
	if target_x != _x:
		_direction = 1 if target_x > _x else -1


func update(delta: float) -> void:
	match _state:
		State.ATTRACTED:
			if _move_toward(_target, _speed * delta):
				_state = State.SEARCHING
				_search_left = SEARCH_TIME
		State.SEARCHING:
			_search(delta)
		State.RETURNING:
			if _move_toward(_post_x, _speed * delta):
				_state = State.POSTED


# Regarde d'un cote puis de l'autre, en commencant par celui ou elle allait
func _search(delta: float) -> void:
	var before := _look_index()
	_search_left -= delta
	if _search_left <= 0.0:
		_state = State.POSTED if _x == _post_x else State.RETURNING
		if _state == State.RETURNING:
			_direction = 1 if _post_x > _x else -1
		return
	var flips := _look_index() - before
	if flips % 2 == 1:
		_direction = -_direction


func _look_index() -> int:
	return int(floor((SEARCH_TIME - _search_left) / LOOK_PERIOD))


# Marche vers la cible sans la depasser ; renvoie true une fois arrivee
func _move_toward(target: float, distance: float) -> bool:
	if target != _x:
		_direction = 1 if target > _x else -1
	_x = move_toward(_x, target, distance)
	return _x == target
