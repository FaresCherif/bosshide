extends GutTest

const AREA := Rect2(0, 0, 800, 600)


func _show(tier: String, seed: int = 7) -> ConfettiShow:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var show := ConfettiShow.new()
	show.start(Rarity.effect_for(tier), AREA, Rarity.colors_for(tier), rng)
	return show


func _run(show: ConfettiShow, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		show.update(1.0 / 60.0)
		t += 1.0 / 60.0


func test_une_blague_n_a_pas_de_confettis() -> void:
	var show := _show("")
	assert_eq(show.spawned(), 0)
	assert_true(show.is_done())


func test_plus_de_confettis_selon_la_rarete() -> void:
	assert_lt(_show(Rarity.COMMON).spawned(), _show(Rarity.RARE).spawned())
	assert_lt(_show(Rarity.RARE).spawned(), _show(Rarity.EPIC).spawned())
	assert_lt(_show(Rarity.EPIC).spawned(), _show(Rarity.LEGENDARY).spawned())


func test_les_confettis_tombent_du_haut_puis_s_eteignent() -> void:
	var show := _show(Rarity.EPIC)
	_run(show, 0.1)
	var first: Array = show.pieces()
	assert_gt(first.size(), 0, "Des confettis partent tout de suite")
	for piece: Dictionary in first:
		assert_lt(piece["position"].y, 60.0, "Ils partent du haut de la zone")
		assert_between(piece["color"].a, 0.0, 1.0)
	_run(show, 1.0)
	var lower := 0
	for piece: Dictionary in show.pieces():
		if piece["position"].y > 60.0:
			lower += 1
	assert_gt(lower, 0, "Ils tombent")
	_run(show, Rarity.effect_for(Rarity.EPIC)["duration"] + 3.0)
	assert_true(show.is_done(), "Tout disparait apres l'effet")


func test_des_bandelettes_et_des_post_its() -> void:
	var show := _show(Rarity.LEGENDARY)
	_run(show, 2.0)
	var kinds := {}
	for piece: Dictionary in show.pieces():
		kinds[piece["kind"]] = true
	assert_true(kinds.has(ConfettiShow.STRIP) and kinds.has(ConfettiShow.NOTE))


func test_meme_graine_meme_pluie() -> void:
	var a := _show(Rarity.RARE, 3)
	var b := _show(Rarity.RARE, 3)
	_run(a, 0.8)
	_run(b, 0.8)
	assert_eq(a.pieces(), b.pieces())
