class_name ConfettiShow
extends RefCounted

# Simulation des confettis d'un gain a la roue (dessines par PrizeConfetti) : des bandelettes et de
# petits post-its partent du haut de la zone, tombent en se balancant et tournent sur eux-memes.
# Sans arbre de scene, pour etre testee seule.

const FALL_SPEED := Vector2(110.0, 190.0)
const LIFE := Vector2(3.0, 4.0)
const SWAY := 40.0
const STRIP := "strip"
const NOTE := "note"
# Les departs s'etalent sur cette part de la revelation
const SPAWN_SHARE := 0.5

var _pieces: Array[Dictionary] = []
var _spawned := 0


func start(effect: Dictionary, area: Rect2, colors: Array, rng: RandomNumberGenerator) -> void:
	_pieces.clear()
	_spawned = 0
	var count: int = effect["confetti"]
	var duration: float = effect["duration"]
	for i in count:
		var note := i % 4 == 3
		_pieces.append({
			"kind": NOTE if note else STRIP,
			"start": Vector2(rng.randf_range(area.position.x, area.end.x), area.position.y - rng.randf_range(10.0, 60.0)),
			"fall": rng.randf_range(FALL_SPEED.x, FALL_SPEED.y),
			"sway": rng.randf_range(0.6, 1.6),
			"phase": rng.randf_range(0.0, TAU),
			"spin": rng.randf_range(-4.0, 4.0),
			"flip": rng.randf_range(4.0, 9.0),
			"age": -rng.randf_range(0.0, duration * SPAWN_SHARE),
			"life": rng.randf_range(LIFE.x, LIFE.y),
			"size": Vector2(9, 9) if note else Vector2(5, 11),
			"color": colors[i % colors.size()] if not colors.is_empty() else Color.WHITE,
		})
		_spawned += 1


func update(delta: float) -> void:
	for piece in _pieces:
		piece["age"] += delta
	_pieces = _pieces.filter(func(p): return p["age"] < p["life"])


# Confettis visibles : centre, taille (largeur reduite quand il se retourne), angle et couleur
# (qui s'eteint a la fin de sa vie)
func pieces() -> Array:
	var visible := []
	for piece in _pieces:
		var t: float = piece["age"]
		if t < 0.0:
			continue
		var position: Vector2 = piece["start"] + Vector2(sin(piece["phase"] + t * 3.0 * piece["sway"]) * SWAY, piece["fall"] * t)
		var color: Color = piece["color"]
		color.a = clampf((piece["life"] - t) / 0.4, 0.0, 1.0)
		var size: Vector2 = piece["size"]
		visible.append({"kind": piece["kind"], "position": position, "color": color,
			"size": Vector2(size.x * absf(cos(t * piece["flip"])) + 1.0, size.y), "angle": t * piece["spin"]})
	return visible


func is_done() -> bool:
	return _pieces.is_empty()


func spawned() -> int:
	return _spawned
