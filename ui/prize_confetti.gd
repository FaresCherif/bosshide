class_name PrizeConfetti
extends Control

# Confettis d'un gain a la roue : dessine la simulation ConfettiShow (bandelettes et petits post-its
# qui tombent en tournant). Affichage seulement, ne prend pas la souris.

var show := ConfettiShow.new()
# Garde d'une image a l'autre : tous les confettis en un seul dessin
var _batch := PolygonBatch.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# Lance les confettis de la rarete tier sur la zone area (tout le noeud si vide), en coordonnees du noeud
func play(tier: String, rng: RandomNumberGenerator, area := Rect2()) -> void:
	if not area.has_area():
		area = Rect2(Vector2.ZERO, size)
	show.start(Rarity.effect_for(tier), area, Rarity.colors_for(tier), rng)
	queue_redraw()


func stop() -> void:
	show = ConfettiShow.new()
	queue_redraw()


func _process(delta: float) -> void:
	if show.is_done():
		return
	show.update(delta)
	queue_redraw()


func _draw() -> void:
	for piece: Dictionary in show.pieces():
		var size: Vector2 = piece["size"]
		_batch.transform = Transform2D(piece["angle"], piece["position"])
		_batch.add_rect(Rect2(-size / 2.0, size), piece["color"])
		if piece["kind"] == ConfettiShow.NOTE:
			# Petit post-it : une ligne au marqueur
			_batch.add_line(Vector2(-size.x * 0.3, 0), Vector2(size.x * 0.3, 0), Color(0, 0, 0, piece["color"].a * 0.35), 1.0)
	_batch.flush(self)
