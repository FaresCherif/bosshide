extends GutTest


func test_on_siffle_seulement_libre() -> void:
	var whistle := Whistle.new()
	assert_true(whistle.can_whistle(true), "Debout et libre, on peut siffler")
	assert_false(whistle.can_whistle(false), "Occupe (travail, digicode, question...), on ne siffle pas")


func test_il_faut_attendre_entre_deux_sifflements() -> void:
	var whistle := Whistle.new()
	whistle.start()
	assert_false(whistle.can_whistle(true), "Juste apres, il faut attendre")
	whistle.update(Whistle.COOLDOWN - 0.1)
	assert_false(whistle.can_whistle(true), "Pas avant 5 s")
	whistle.update(0.1)
	assert_true(whistle.can_whistle(true), "Apres 5 s, on peut resiffler")


func test_le_joueur_est_immobile_pendant_qu_il_siffle() -> void:
	var whistle := Whistle.new()
	assert_false(whistle.is_frozen())
	whistle.start()
	assert_true(whistle.is_frozen(), "Il siffle : il ne bouge pas")
	whistle.update(Whistle.FREEZE - 0.1)
	assert_true(whistle.is_frozen())
	whistle.update(0.1)
	assert_false(whistle.is_frozen(), "Apres 1 s, il est libre")


func test_le_delai_se_remplit_pour_l_icone() -> void:
	var whistle := Whistle.new()
	assert_eq(whistle.cooldown_ratio(), 1.0, "Au depart, le sifflet est pret")
	whistle.start()
	assert_eq(whistle.cooldown_ratio(), 0.0)
	whistle.update(Whistle.COOLDOWN / 2.0)
	assert_almost_eq(whistle.cooldown_ratio(), 0.5, 0.001)


func test_la_rh_entend_dans_le_rayon() -> void:
	assert_true(Whistle.hears(0.0, Whistle.RADIUS, []), "Au bord du rayon, elle entend")
	assert_true(Whistle.hears(0.0, -200.0, []))
	assert_false(Whistle.hears(0.0, Whistle.RADIUS + 1.0, []), "Trop loin, elle n'entend rien")


func test_une_porte_fermee_bloque_le_sifflement() -> void:
	assert_false(Whistle.hears(0.0, 300.0, [150.0]), "Derriere une porte fermee, elle n'entend rien")
	assert_true(Whistle.hears(0.0, 300.0, [400.0]), "Une porte plus loin ne gene pas")
