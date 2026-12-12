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


func test_une_tenue_gagnee_disparait_de_la_roue() -> void:
	var before := RewardWheel.segments(["classic"]).size()
	var after := RewardWheel.segments(["classic", "mug"])
	assert_eq(after.size(), before - 1)
	assert_false(after.map(func(segment): return segment["id"]).has("mug"))


func test_on_ne_tourne_pas_sans_100_pieces() -> void:
	assert_false(RewardWheel.can_spin(99, ["classic"]))
	assert_true(RewardWheel.can_spin(100, ["classic"]))
	assert_eq(RewardWheel.blocked_reason(99, ["classic"]), RewardWheel.NOT_ENOUGH)


func test_plus_de_tour_quand_tout_est_gagne() -> void:
	assert_false(RewardWheel.can_spin(1000, _all_ids()), "Plus rien a gagner")
	assert_eq(RewardWheel.blocked_reason(1000, _all_ids()), RewardWheel.ALL_CLAIMED)
	assert_eq(RewardWheel.segments(_all_ids()).size(), RewardWheel.JOKES.size(), "Il ne reste que les blagues")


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
