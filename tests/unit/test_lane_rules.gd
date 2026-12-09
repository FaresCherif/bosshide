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


func test_le_couloir_2_est_plus_haut_que_le_couloir_1() -> void:
	assert_eq(LaneRules.lane_y(LaneRules.Lane.LANE_1), 0.0, "Le couloir 1 est la ligne de toujours")
	assert_eq(LaneRules.lane_y(LaneRules.Lane.LANE_2), LaneRules.LANE_2_Y)
	assert_lt(LaneRules.LANE_2_Y + 32.0, -44.0, "Les pieds du couloir 2 depassent la cloison basse : il a son propre sol")


func test_le_sol_du_couloir_2_et_le_boss_au_fond() -> void:
	assert_lt(LaneRules.LANE_2_FLOOR_TOP, LaneRules.LANE_2_Y + 32.0, "La moquette du couloir 2 commence derriere ses pieds")
	assert_lte(LaneRules.BOSS_FEET_Y, LaneRules.LANE_2_FLOOR_TOP, "Le Boss se tient au fond, derriere le couloir 2")


func test_la_touche_du_passage_montre_ou_l_on_va() -> void:
	assert_lt(LaneRules.prompt_y(LaneRules.Lane.LANE_1), -90.0, "Dans le couloir 1, au-dessus de la tete")
	var lane_2_prompt := LaneRules.prompt_y(LaneRules.Lane.LANE_2)
	assert_gt(lane_2_prompt, LaneRules.LANE_2_Y + 32.0, "Dans le couloir 2, sous ses pieds : dans l'ouverture de la cloison")
	assert_gte(lane_2_prompt, Corridor2Visual.PARTITION_TOP, "Dans l'ouverture, pas au-dessus de la cloison")
	assert_lt(lane_2_prompt + 30.0, float(LevelBounds.camera_bottom(Rect2(0, 32, 10, 40), LaneRules.Lane.LANE_2)), "Encore a l'ecran une fois la camera montee")


func test_une_patrouille_du_couloir_2_attiree_reste_dans_son_couloir() -> void:
	var span := Vector2(-400, 600)
	assert_eq(LaneRules.clamp_to_span(100.0, span, 50.0), 100.0, "Dans le couloir, elle va droit au bruit")
	assert_eq(LaneRules.clamp_to_span(-900.0, span, 50.0), -350.0, "Le bruit a gauche : elle s'arrete au bout gauche")
	assert_eq(LaneRules.clamp_to_span(2000.0, span, 50.0), 550.0, "Le bruit a droite : elle s'arrete au bout droit")


func test_les_zones_surveillees_de_couloirs_differents_peuvent_se_croiser() -> void:
	var both := [LaneRules.Lane.LANE_1, LaneRules.Lane.LANE_2]
	assert_true(LaneRules.watched_lanes_overlap([LaneRules.Lane.LANE_1], [LaneRules.Lane.LANE_1]))
	assert_false(LaneRules.watched_lanes_overlap([LaneRules.Lane.LANE_1], [LaneRules.Lane.LANE_2]), "Deux patrouilles de couloirs differents")
	assert_true(LaneRules.watched_lanes_overlap(both, [LaneRules.Lane.LANE_2]), "Le Boss voit les deux couloirs")


# Portions du couloir 2 sans ouverture, entre deux murs : on n'y entre jamais, elles deviennent un mur plein
func test_une_portion_sans_ouverture_est_fermee() -> void:
	var door_wall := Vector2(-726.0, -674.0)
	var closed := LaneRules.closed_portions(Vector2(-1380.0, 1380.0), [door_wall], [-500.0, 330.0, 1180.0])
	assert_eq(closed, [Vector2(-1380.0, -726.0)], "De l'interieur du mur gauche jusqu'au mur de la porte")


func test_un_couloir_avec_des_ouvertures_partout_reste_ouvert() -> void:
	assert_eq(LaneRules.closed_portions(Vector2(-580.0, 580.0), [], [-350.0, 120.0]), [])
	assert_eq(LaneRules.closed_portions(Vector2(-580.0, 580.0), [Vector2(-12.0, 12.0)], [-350.0, 120.0]), [], "Une ouverture de chaque cote du mur")


func test_les_portions_fermees_suivent_l_ordre_des_murs() -> void:
	var blocks := [Vector2(788.0, 812.0), Vector2(-226.0, -174.0)]
	var closed := LaneRules.closed_portions(Vector2(-1000.0, 1000.0), blocks, [0.0])
	assert_eq(closed, [Vector2(-1000.0, -226.0), Vector2(812.0, 1000.0)], "Les deux bouts sans ouverture, du plus a gauche au plus a droite")
