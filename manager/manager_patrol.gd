class_name ManagerPatrol
extends RefCounted

enum State { PATROL, ATTRACTED, WAITING, RETURNING }

const SPEED := 150.0
const ATTRACT_WAIT := 3.0
const RUSH_FACTOR := 2.0

var _left_limit: float
var _right_limit: float
var _x: float
var _direction := -1
var _state := State.PATROL
var _target := 0.0
var _wait := 0.0
var _speed: float
var _attract_speed: float


func _init(left_limit: float, right_limit: float, speed := SPEED) -> void:
	_speed = speed
	_attract_speed = speed
	_left_limit = left_limit
	_right_limit = right_limit
	_x = right_limit


func get_x() -> float:
	return _x


func get_direction() -> int:
	return _direction


# Vitesse du moment : 0 pendant l'attente, plus rapide quand il fonce
func get_speed() -> float:
	match _state:
		State.ATTRACTED:
			return _attract_speed
		State.WAITING:
			return 0.0
	return _speed


func is_attracted() -> bool:
	return _state != State.PATROL


# Le manager quitte sa ronde pour aller voir la cible, meme hors de ses limites ;
# speed_factor l'accelere a l'aller seulement
func attract(target_x: float, speed_factor := 1.0) -> void:
	_target = target_x
	_attract_speed = _speed * speed_factor
	_state = State.ATTRACTED


func update(delta: float) -> void:
	match _state:
		State.PATROL:
			_patrol(delta)
		State.ATTRACTED:
			if _move_toward(_target, _attract_speed * delta):
				_state = State.WAITING
				_wait = ATTRACT_WAIT
		State.WAITING:
			_wait -= delta
			if _wait <= 0.0:
				_target = clampf(_x, _left_limit, _right_limit)
				_state = State.PATROL if _target == _x else State.RETURNING
		State.RETURNING:
			if _move_toward(_target, _speed * delta):
				_state = State.PATROL


# Avance le manager : le trop-parcouru apres une limite est reporte dans l'autre sens
func _patrol(delta: float) -> void:
	_x += _direction * _speed * delta
	while _x < _left_limit or _x > _right_limit:
		if _x < _left_limit:
			_x = 2.0 * _left_limit - _x
			_direction = 1
		else:
			_x = 2.0 * _right_limit - _x
			_direction = -1


# Marche vers la cible sans la depasser ; renvoie true une fois arrive
func _move_toward(target: float, distance: float) -> bool:
	if target != _x:
		_direction = 1 if target > _x else -1
	_x = move_toward(_x, target, distance)
	return _x == target
