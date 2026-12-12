extends GutTest


func test_au_depart_l_icone_est_la_silhouette_classique() -> void:
	assert_eq(EmployeeProfile.new().icon_id(), "classic")


func test_choisir_une_icone_connue() -> void:
	var profile := EmployeeProfile.new()
	profile.unlock("mug")
	assert_true(profile.select("mug"), "Une icone connue doit etre acceptee")
	assert_eq(profile.icon_id(), "mug")


func test_une_icone_inconnue_est_refusee() -> void:
	var profile := EmployeeProfile.new()
	profile.unlock("tie")
	profile.select("tie")
	assert_false(profile.select("dragon"), "Une icone inconnue doit etre refusee")
	assert_eq(profile.icon_id(), "tie", "Le choix precedent doit rester")


func test_quatorze_icones_aux_ids_uniques_et_nommees() -> void:
	var ids := {}
	for icon in EmployeeProfile.ICONS:
		ids[icon["id"]] = true
		assert_ne(EmployeeProfile.icon_name(icon["id"]), "", icon["id"] + " doit avoir un nom")
	assert_eq(EmployeeProfile.ICONS.size(), 14, "Il doit y avoir 14 icones")
	assert_eq(ids.size(), 14, "Les ids doivent etre uniques")


func test_chaque_icone_peut_etre_dessinee() -> void:
	for icon in EmployeeProfile.ICONS:
		assert_true(IdPhoto.supports(icon["id"]), icon["id"] + " doit avoir un dessin")


func test_remettre_a_zero_revient_a_l_icone_par_defaut() -> void:
	var profile := EmployeeProfile.new()
	profile.unlock("mug")
	profile.select("mug")
	profile.reset()
	assert_eq(profile.icon_id(), EmployeeProfile.DEFAULT_ICON, "L'icone doit revenir a la silhouette classique")


func test_au_depart_seule_la_tenue_classique_est_possedee() -> void:
	var profile := EmployeeProfile.new()
	assert_eq(profile.owned(), ["classic"])
	assert_eq(profile.coins(), 0, "Aucune piece au depart")


func test_une_tenue_pas_gagnee_est_refusee() -> void:
	var profile := EmployeeProfile.new()
	assert_false(profile.select("hacker"), "The Hacker se gagne a la roue")
	assert_eq(profile.icon_id(), "classic", "Le choix precedent doit rester")
	assert_true(profile.unlock("hacker"))
	assert_false(profile.unlock("hacker"), "Une tenue deja gagnee ne se regagne pas")
	assert_false(profile.unlock("dragon"), "Une tenue inconnue ne se gagne pas")
	assert_true(profile.select("hacker"))


func test_gagner_et_depenser_des_pieces() -> void:
	var profile := EmployeeProfile.new()
	profile.earn(45)
	profile.earn(-10)
	assert_eq(profile.coins(), 45, "Un gain negatif est ignore")
	assert_false(profile.spend(100), "Pas de depense au-dela du solde")
	assert_eq(profile.coins(), 45)
	assert_true(profile.spend(40))
	assert_eq(profile.coins(), 5)


func test_un_tour_sans_assez_de_pieces_ne_fait_rien() -> void:
	var profile := EmployeeProfile.new()
	profile.earn(99)
	assert_eq(profile.spin(RandomNumberGenerator.new()), {})
	assert_eq(profile.coins(), 99, "Rien n'est debite")


func test_un_tour_debite_100_pieces_et_donne_la_case() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 30:
		var profile := EmployeeProfile.new()
		profile.earn(250)
		var before := RewardWheel.segments(profile.owned())
		var result := profile.spin(rng)
		assert_eq(result["count"], before.size(), "Le nombre de cases d'avant le tour")
		var segment: Dictionary = result["segment"]
		assert_eq(segment, before[result["index"]], "La case tiree est celle de la roue d'avant le tour")
		if segment["kind"] == RewardWheel.OUTFIT:
			assert_true(profile.owns(segment["id"]), "La tenue tiree est gagnee")
			assert_eq(profile.coins(), 150)
		else:
			assert_eq(profile.coins(), 150 + segment["refund"], "La blague rend son remboursement")
			assert_eq(profile.owned(), ["classic"])


func test_quand_tout_est_gagne_on_ne_tourne_plus() -> void:
	var profile := EmployeeProfile.new()
	for icon in EmployeeProfile.ICONS:
		profile.unlock(icon["id"])
	profile.earn(500)
	assert_eq(profile.spin(RandomNumberGenerator.new()), {})
	assert_eq(profile.coins(), 500)


func test_restaurer_ignore_les_valeurs_fausses() -> void:
	var profile := EmployeeProfile.new()
	profile.restore(320, ["mug", "dragon", 3, "mug", "hacker"])
	assert_eq(profile.coins(), 320)
	assert_eq(profile.owned(), ["classic", "mug", "hacker"], "Classic reste, les valeurs fausses et les doublons sont ignores")
	profile.restore(-4, "abc")
	assert_eq(profile.coins(), 0, "Un solde negatif donne 0")
	assert_eq(profile.owned(), ["classic"], "Une liste fausse donne la tenue de depart")


func test_remettre_a_zero_efface_pieces_et_tenues() -> void:
	var profile := EmployeeProfile.new()
	profile.earn(300)
	profile.unlock("chef")
	profile.reset()
	assert_eq(profile.coins(), 0)
	assert_eq(profile.owned(), ["classic"])
