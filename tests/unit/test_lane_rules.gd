extends GutTest

# Regles des deux couloirs : passages, calques de collision


func test_un_passage_est_a_portee_pres_de_son_milieu() -> void:
	var passages := [100.0, 400.0]
	assert_true(LaneRules.passage_in_reach(100.0, passages))
	assert_true(LaneRules.passage_in_reach(400.0 - LaneRules.PASSAGE_REACH, passages))
	assert_false(LaneRules.passage_in_reach(100.0 + LaneRules.PASSAGE_REACH + 1.0, passages))
	assert_false(LaneRules.passage_in_reach(250.0, passages), "Entre deux passages, la cloison bloque")
	assert_false(LaneRules.passage_in_reach(0.0, []), "Sans couloir du fond, aucun passage")


func test_on_change_de_couloir_seulement_a_un_passage() -> void:
	assert_true(LaneRules.can_switch(LaneRules.Lane.LANE_1, LaneRules.Lane.LANE_2, true, false, false))
	assert_true(LaneRules.can_switch(LaneRules.Lane.LANE_2, LaneRules.Lane.LANE_1, true, false, false))
	assert_false(LaneRules.can_switch(LaneRules.Lane.LANE_1, LaneRules.Lane.LANE_2, false, false, false), "Hors d'un passage")


func test_pas_de_changement_vers_le_couloir_ou_l_on_est() -> void:
	assert_false(LaneRules.can_switch(LaneRules.Lane.LANE_1, LaneRules.Lane.LANE_1, true, false, false))
	assert_false(LaneRules.can_switch(LaneRules.Lane.LANE_2, LaneRules.Lane.LANE_2, true, false, false))


func test_pas_de_changement_en_travaillant_ou_occupe() -> void:
	assert_false(LaneRules.can_switch(LaneRules.Lane.LANE_1, LaneRules.Lane.LANE_2, true, true, false), "En travaillant")
	assert_false(LaneRules.can_switch(LaneRules.Lane.LANE_1, LaneRules.Lane.LANE_2, true, false, true), "Au digicode ou en pleine question")


func test_les_calques_du_joueur_selon_le_couloir() -> void:
	assert_eq(LaneRules.layers(LaneRules.Lane.LANE_1), 1, "Devant : le calque de toujours")
	assert_eq(LaneRules.layers(LaneRules.Lane.LANE_2), 2, "Au fond : un autre calque, ignore par les zones de devant")


func test_murs_et_portes_bloquent_les_deux_couloirs() -> void:
	assert_ne(LaneRules.mask(LaneRules.Lane.LANE_1) & 1, 0, "Devant, les murs bloquent")
	assert_ne(LaneRules.mask(LaneRules.Lane.LANE_2) & 1, 0, "Au fond aussi : portes et murs coupent tout le batiment")
	assert_eq(LaneRules.mask(LaneRules.Lane.LANE_1) & LaneRules.bit(LaneRules.CORRIDOR_END_LAYER), 0, "Les bouts du couloir du fond ne bloquent pas devant")
	assert_ne(LaneRules.mask(LaneRules.Lane.LANE_2) & LaneRules.bit(LaneRules.CORRIDOR_END_LAYER), 0, "Ils bloquent au fond")


func test_dans_le_couloir_2_on_voit_le_couloir_1_en_transparence() -> void:
	assert_eq(LaneRules.lane_1_alpha(LaneRules.Lane.LANE_1), 1.0, "Dans le couloir 1, tout est opaque")
	assert_lt(LaneRules.lane_1_alpha(LaneRules.Lane.LANE_2), 1.0, "Dans le couloir 2, le couloir 1 est transparent")
	assert_gt(LaneRules.lane_1_alpha(LaneRules.Lane.LANE_2), 0.0, "Mais on le voit encore")


func test_le_boss_statique_est_derriere_le_couloir_2() -> void:
	assert_lt(LaneRules.BACKGROUND_Z_INDEX, LaneRules.LANE_2_Z_INDEX, "Le joueur du couloir 2 passe devant le Boss")
	var corridor: Node = autofree(load("res://level/corridor_2.tscn").instantiate())
	assert_lt(LaneRules.BACKGROUND_Z_INDEX, corridor.get_node("Fond").z_index, "Le Boss est derriere le fond du couloir 2")
	var boss: Node = autofree(load("res://manager/manager.tscn").instantiate())
	assert_eq(boss.get_node("Visuel").z_index, LaneRules.BACKGROUND_Z_INDEX, "Le Boss statique est a l'arriere-plan")
