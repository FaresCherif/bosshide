extends GutTest

# Ecran de la roue seul, sans le jeu

const SCENE_PATH := "res://ui/reward_wheel_panel.tscn"


func _add_panel(coins: int) -> RewardWheelPanel:
	var panel: RewardWheelPanel = add_child_autofree(load(SCENE_PATH).instantiate())
	var profile := EmployeeProfile.new()
	profile.earn(coins)
	panel.setup(profile)
	panel.open()
	return panel


func test_la_scene_s_instancie_et_ses_boutons_sont_branches() -> void:
	var panel := _add_panel(0)
	assert_true(panel.spin_button.pressed.is_connected(panel.spin))
	assert_true(panel.wear_button.pressed.is_connected(panel._wear))
	assert_true(panel.back_button.pressed.is_connected(panel._close))
	assert_eq(panel.get_node("Titre").text, RewardWheel.TITLE)
	assert_eq(panel.spin_button.text, RewardWheel.SPIN_LABEL)
	assert_false(panel.get_node("Resultat/Photo").visible, "Pas de tenue avant le premier tour")
	assert_false(panel.wear_button.visible)
	assert_eq(panel.get_node("Resultat/Blague").prize, "mystery", "Un paquet mystere a la place du lot")


func test_la_roue_montre_une_case_par_lot() -> void:
	var panel := _add_panel(0)
	var wheel: RewardWheelVisual = panel.get_node("Roue")
	assert_eq(wheel.segments, RewardWheel.segments(["classic"]))


func test_back_to_lobby_previent_le_jeu() -> void:
	var panel := _add_panel(0)
	watch_signals(panel)
	panel.back_button.pressed.emit()
	assert_signal_emitted(panel, "closed")


func test_un_tour_previent_le_jeu_pour_sauvegarder() -> void:
	var panel := _add_panel(100)
	watch_signals(panel)
	panel.spin()
	assert_signal_emitted(panel, "changed")
	panel.back_button.pressed.emit()
	assert_signal_not_emitted(panel, "closed", "Pas de retour pendant la rotation")


func test_la_roue_ne_repete_pas_une_couleur_a_cote() -> void:
	var ids: Array = EmployeeProfile.ICONS.map(func(icon): return icon["id"])
	# Les roues obtenues en gagnant les tenues une a une, dans plusieurs ordres (pas premiers avec 14,
	# pour passer par toutes les tenues)
	for step in [1, 3, 5, 9]:
		var owned := ["classic"]
		for round in ids.size():
			if not RewardWheel.has_outfits_left(owned):
				break
			var list := RewardWheel.segments(owned)
			var colors := RewardWheelVisual.colors_for(list)
			for i in list.size():
				var next := (i + 1) % list.size()
				if next != i:
					assert_false(colors[i].is_equal_approx(colors[next]), "%s et %s cote a cote ont la meme couleur" % [list[i]["id"], list[next]["id"]])
			for k in ids.size():
				var id: String = ids[(k * step) % ids.size()]
				if not owned.has(id):
					owned.append(id)
					break


func test_une_tenue_garde_sa_couleur_quand_une_autre_disparait() -> void:
	var before := RewardWheel.segments(["classic"])
	var after := RewardWheel.segments(["classic", "tie"])
	var colors_before := RewardWheelVisual.colors_for(before)
	var colors_after := RewardWheelVisual.colors_for(after)
	var hacker_before: int = before.map(func(s): return s["id"]).find("hacker")
	var hacker_after: int = after.map(func(s): return s["id"]).find("hacker")
	assert_eq(colors_before[hacker_before], colors_after[hacker_after], "The Hacker garde sa couleur")


func test_la_case_gagnee_se_referme_sans_faire_sauter_la_roue() -> void:
	var wheel: RewardWheelVisual = autofree(RewardWheelVisual.new())
	wheel.segments = RewardWheel.segments(["classic"])
	var count := wheel.segments.size()
	wheel.angle = RewardWheel.target_angle(4, count, 0.0, 1, 0.5)
	var before: Array = wheel.slice_starts()
	wheel.start_collapse(4)
	var started: Array = wheel.slice_starts()
	for i in count:
		assert_almost_eq(fposmod(started[i][0] - before[i][0] + PI, TAU) - PI, 0.0, 0.001, "La case %d ne bouge pas au debut" % i)
	wheel.collapse = 0.0
	var closed: Array = wheel.slice_starts()
	var owned := ["classic", wheel.segments[4]["id"]]
	wheel.finish_collapse(RewardWheel.segments(owned))
	var after: Array = wheel.slice_starts()
	assert_eq(after.size(), count - 1)
	for i in count - 1:
		var j := i if i < 4 else i + 1
		assert_almost_eq(fposmod(after[i][0] - closed[j][0] + PI, TAU) - PI, 0.0, 0.001, "La case %d reste en place a la fin" % j)
