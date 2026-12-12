class_name Whistle
extends RefCounted

# Le joueur sifflote pour attirer la RH : seulement debout et libre, une fois toutes les COOLDOWN
# secondes, et il reste immobile FREEZE secondes pendant qu'il siffle. Une RH entend dans un rayon
# horizontal de RADIUS, sauf si une porte fermee est entre elle et le joueur.

const RADIUS := 450.0
const COOLDOWN := 5.0
const FREEZE := 1.0

var _cooldown_left := 0.0
var _freeze_left := 0.0


# free : le joueur est debout, sans travail, digicode, question ni changement de couloir en cours
func can_whistle(free: bool) -> bool:
	return free and _cooldown_left <= 0.0


func start() -> void:
	_cooldown_left = COOLDOWN
	_freeze_left = FREEZE


func update(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_freeze_left = maxf(_freeze_left - delta, 0.0)


func is_frozen() -> bool:
	return _freeze_left > 0.0


# 0 juste apres un sifflement, 1 quand on peut siffler de nouveau (icone du HUD)
func cooldown_ratio() -> float:
	return 1.0 - _cooldown_left / COOLDOWN


static func hears(listener_x: float, player_x: float, closed_doors_x: Array) -> bool:
	return absf(listener_x - player_x) <= RADIUS and not LineOfSight.blocked(listener_x, player_x, closed_doors_x)
