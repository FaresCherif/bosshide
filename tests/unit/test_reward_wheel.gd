extends GutTest


func _all_ids() -> Array:
	return EmployeeProfile.ICONS.map(func(icon): return icon["id"])


func test_le_gain_depend_du_score_et_du_niveau() -> void:
	assert_eq(RewardWheel.coins_for(800, 1, false), 45, "800 points au niveau 1 : 40 + 5")
	assert_eq(RewardWheel.coins_for(600, 11, false), 85, "600 points au niveau 11 : 30 + 55")
	assert_eq(RewardWheel.coins_for(819, 2, false), 50, "Le score est arrondi vers le bas : 40 + 10")


func test_un_niveau_deja_reussi_rapporte_la_moitie() -> void:
	assert_eq(RewardWheel.coins_for(800, 1, true), 22, "La moitie de 45, arrondie vers le bas")
	assert_eq(RewardWheel.coins_for(600, 11, true), 42)


func test_un_score_nul_rapporte_quand_meme_le_niveau() -> void:
	assert_eq(RewardWheel.coins_for(0, 3, false), 15)
	assert_eq(RewardWheel.coins_for(-50, 3, false), 15, "Un score negatif compte comme 0")


func test_une_case_par_tenue_verrouillee_plus_les_blagues() -> void:
	var list := RewardWheel.segments(["classic"])
	assert_eq(list.size(), EmployeeProfile.ICONS.size() - 1 + RewardWheel.JOKES.size(), "13 tenues et 2 blagues")
	var ids := list.map(func(segment): return segment["id"])
	assert_false(ids.has("classic"), "Une tenue possedee n'a pas de case")
	for joke in RewardWheel.JOKES:
		assert_true(ids.has(joke["id"]), joke["id"] + " doit avoir sa case")


func test_les_blagues_sont_reparties_entre_les_tenues() -> void:
	var list := RewardWheel.segments(["classic"])
	assert_eq(list[0]["kind"], RewardWheel.OUTFIT, "La roue commence par une tenue")
	assert_eq(list[list.size() - 1]["kind"], RewardWheel.OUTFIT, "Et finit par une tenue")
	for i in list.size() - 1:
		assert_false(list[i]["kind"] == RewardWheel.JOKE and list[i + 1]["kind"] == RewardWheel.JOKE, "Deux blagues ne se suivent pas")


func test_une_tenue_gagnee_garde_sa_case_mais_n_est_plus_tiree() -> void:
	var before := RewardWheel.segments(["classic"])
	var after := RewardWheel.segments(["classic", "mug"])
	assert_eq(after.size(), before.size(), "La case reste sur la roue")
	var mug: Dictionary = after[after.map(func(segment): return segment["id"]).find("mug")]
	assert_true(mug["owned"], "Marquee comme possedee")
	assert_eq(mug["weight"], 0, "Plus jamais tiree")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 2000:
		assert_ne(after[RewardWheel.pick(after, rng)]["id"], "mug")


func test_les_cases_suivent_un_ordre_fixe_qui_alterne_les_raretes() -> void:
	var list := RewardWheel.segments(["classic"])
	assert_eq(list.map(func(segment): return segment["id"]), RewardWheel.WHEEL_ORDER)
	assert_eq(RewardWheel.WHEEL_ORDER.size(), EmployeeProfile.ICONS.size() - 1 + RewardWheel.JOKES.size(), "Chaque tenue a gagner et chaque blague, une fois")
	for i in list.size():
		var next: Dictionary = list[(i + 1) % list.size()]
		assert_ne(list[i]["rarity"] + list[i]["kind"], next["rarity"] + next["kind"], "%s et %s cote a cote ont la meme rarete" % [list[i]["id"], next["id"]])


func test_on_ne_tourne_pas_sans_100_pieces() -> void:
	assert_false(RewardWheel.can_spin(99, ["classic"]))
	assert_true(RewardWheel.can_spin(100, ["classic"]))
	assert_eq(RewardWheel.blocked_reason(99, ["classic"]), RewardWheel.NOT_ENOUGH)


func test_plus_de_tour_quand_tout_est_gagne() -> void:
	assert_false(RewardWheel.can_spin(1000, _all_ids()), "Plus rien a gagner")
	assert_eq(RewardWheel.blocked_reason(1000, _all_ids()), RewardWheel.ALL_CLAIMED)
	for segment: Dictionary in RewardWheel.segments(_all_ids()):
		if segment["kind"] == RewardWheel.OUTFIT:
			assert_true(segment["owned"], segment["id"] + " est possedee")


func test_le_tirage_est_deterministe_avec_une_graine() -> void:
	var list := RewardWheel.segments(["classic"])
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 42
	b.seed = 42
	for i in 20:
		var index := RewardWheel.pick(list, a)
		assert_eq(index, RewardWheel.pick(list, b))
		assert_between(index, 0, list.size() - 1)


func test_l_angle_final_arrete_la_case_tiree_sous_l_aiguille() -> void:
	for count in [2, 5, 15]:
		for index in count:
			for jitter in [-1.0, 0.0, 1.0]:
				var angle := RewardWheel.target_angle(index, count, 1.3, 4, jitter)
				assert_eq(RewardWheel.segment_at(angle, count), index, "Case %d sur %d" % [index, count])
				assert_gt(angle, 1.3 + 4 * TAU - 0.001, "Au moins 4 tours de plus")


func test_la_case_sous_l_aiguille_au_repos() -> void:
	assert_eq(RewardWheel.segment_at(0.0, 4), 0, "Au repos, la case 0 est sous l'aiguille")
	assert_eq(RewardWheel.segment_at(TAU / 4.0 * 0.5, 4), 3, "En tournant dans le sens horaire, la derniere case arrive")


func test_les_textes() -> void:
	assert_eq(RewardWheel.coins_line(45, false), "+45 coins")
	assert_string_contains(RewardWheel.coins_line(22, true), "+22 coins")
	assert_string_contains(RewardWheel.coins_line(22, true), "half")
	assert_eq(RewardWheel.balance_line(245), "245 coins")
	assert_eq(RewardWheel.result_line({"kind": RewardWheel.OUTFIT, "id": "hacker", "name": "The Hacker"}), "New outfit: The Hacker!")
	assert_string_contains(RewardWheel.result_line({"kind": RewardWheel.JOKE, "id": "pizza"}), "50 coins")


func test_chaque_case_porte_sa_rarete_et_son_poids() -> void:
	for segment: Dictionary in RewardWheel.segments(["classic"]):
		if segment["kind"] == RewardWheel.JOKE:
			assert_eq(segment["rarity"], "", "Une blague n'a pas de rarete")
			assert_eq(segment["weight"], Rarity.JOKE_WEIGHT)
		else:
			assert_eq(segment["rarity"], Rarity.of(segment["id"]))
			assert_eq(segment["weight"], Rarity.weight(segment["rarity"]))


func test_les_chances_suivent_les_poids_caches() -> void:
	var list := RewardWheel.segments(["classic"])
	var ids: Array = list.map(func(segment): return segment["id"])
	assert_almost_eq(RewardWheel.chance(list, ids.find("hacker")), 1.0 / 50.0, 0.0001, "Une Legendary : 1 sur 50 au depart")
	assert_almost_eq(RewardWheel.chance(list, ids.find("tie")), 6.0 / 50.0, 0.0001, "Une Common : 6 sur 50")
	assert_almost_eq(RewardWheel.chance(list, ids.find("pizza")), 3.0 / 50.0, 0.0001, "Une blague : 3 sur 50")
	var total := 0.0
	for i in list.size():
		total += RewardWheel.chance(list, i)
	assert_almost_eq(total, 1.0, 0.0001)


func test_le_tirage_suit_les_poids() -> void:
	var list := RewardWheel.segments(["classic"])
	var ids: Array = list.map(func(segment): return segment["id"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var counts := {}
	for i in 20000:
		var id: String = ids[RewardWheel.pick(list, rng)]
		counts[id] = counts.get(id, 0) + 1
	var common: int = counts.get("tie", 0)
	var legendary: int = counts.get("hacker", 0)
	assert_between(legendary, 250, 560, "Environ 400 Legendary sur 20000")
	assert_between(float(common) / legendary, 4.5, 8.0, "Une Common sort environ 6 fois plus")
