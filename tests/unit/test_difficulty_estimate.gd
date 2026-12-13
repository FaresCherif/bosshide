extends GutTest

# Estimation theorique de la difficulte d'un niveau : temps d'un joueur expert, temps de reference,
# limite de temps et indice de difficulte, sans arbre de scene


# Niveau minimal : marcher 1500 px sans rien sur le chemin
func _layout(extra := {}) -> Dictionary:
	var layout := {
		"start_x": -750.0, "goal_x": 750.0, "time_limit": 0.0,
		"bosses": [], "patrols": [], "hr": 0,
		"key": false, "keypad": false, "colleague": false,
	}
	layout.merge(extra, true)
	return layout


func _boss(sector := ManagerWatch.SECTOR_DURATION) -> Dictionary:
	return {"sector_duration": sector, "facing_duration": ManagerWatch.FACING_DURATION, "back_duration": 0.0}


func test_le_temps_expert_d_un_niveau_vide_est_la_marche() -> void:
	assert_almost_eq(DifficultyEstimate.expert_time(_layout()), 1500.0 / PlayerMovement.DEFAULT_SPEED, 0.001, "Seulement la marche")


func test_un_boss_qui_balaie_fait_attendre_la_moitie_de_son_cycle() -> void:
	var cycle := ManagerWatch.SWEEP_ORDER.size() * 1.5 + 2.0 * ManagerWatch.SIDE_PAUSE
	var time := DifficultyEstimate.expert_time(_layout({"bosses": [_boss(1.5)]}))
	assert_almost_eq(time, 5.0 + cycle / 2.0, 0.001, "La moitie du balayage en attente")


func test_un_boss_qui_se_retourne_fait_attendre_la_moitie_de_face_et_dos() -> void:
	var boss := {"sector_duration": 2.0, "facing_duration": 10.0, "back_duration": 5.0}
	var time := DifficultyEstimate.expert_time(_layout({"bosses": [boss]}))
	assert_almost_eq(time, 5.0 + 7.5, 0.001, "La moitie du cycle face et dos")


func test_une_patrouille_fait_attendre_la_moitie_de_son_aller_retour() -> void:
	var patrol := {"left": -300.0, "right": 300.0, "speed": 150.0}
	var time := DifficultyEstimate.expert_time(_layout({"patrols": [patrol]}))
	assert_almost_eq(time, 5.0 + 4.0, 0.001, "600 px a 150 px/s")


func test_une_rh_coute_le_sifflet_deux_changements_de_couloir_et_sa_recherche() -> void:
	var expected := Whistle.FREEZE + 2.0 * LaneRules.SWITCH_DURATION + HrDuty.SEARCH_TIME
	var time := DifficultyEstimate.expert_time(_layout({"hr": 1}))
	assert_almost_eq(time, 5.0 + expected, 0.001, "Attirer la RH puis passer derriere elle")


func test_chaque_obstacle_ajoute_son_temps() -> void:
	var key := DifficultyEstimate.expert_time(_layout({"key": true})) - 5.0
	var code := DifficultyEstimate.expert_time(_layout({"keypad": true})) - 5.0
	var quiz := DifficultyEstimate.expert_time(_layout({"colleague": true})) - 5.0
	assert_almost_eq(key, DifficultyEstimate.KEY_TIME + DifficultyEstimate.DOOR_TIME, 0.001, "Prendre la cle et ouvrir")
	assert_almost_eq(code, DifficultyEstimate.POST_IT_TIME + DifficultyEstimate.KEYPAD_TIME, 0.001, "Lire et taper le code")
	assert_almost_eq(quiz, DifficultyEstimate.QUIZ_TIME, 0.001, "Repondre a la collegue")


func test_le_temps_de_reference_est_arrondi_aux_cinq_secondes_superieures() -> void:
	assert_eq(DifficultyEstimate.par_time(_layout()), 5.0, "5 s pile reste 5 s")
	assert_eq(DifficultyEstimate.par_time(_layout({"goal_x": 751.0})), 10.0, "Un peu plus de 5 s donne 10 s")


func test_la_limite_de_temps_est_le_temps_expert_multiplie_arrondi() -> void:
	# 5 s de marche + 4 s de patrouille = 9 s ; x 2 = 18 s -> 20 s ; x 1,5 = 13,5 s -> 15 s
	var layout := _layout({"patrols": [{"left": -300.0, "right": 300.0, "speed": 150.0}]})
	assert_eq(DifficultyEstimate.time_limit_for(layout, 2.0), 20.0)
	assert_eq(DifficultyEstimate.time_limit_for(layout, 1.5), 15.0)


func test_l_indice_additionne_menaces_obstacles_et_longueur() -> void:
	assert_almost_eq(DifficultyEstimate.index(_layout()), 1.5, 0.001, "1500 px de longueur")
	var full := _layout({
		"bosses": [_boss()], "patrols": [{"left": 0.0, "right": 300.0, "speed": 150.0}], "hr": 1,
		"key": true, "keypad": true, "colleague": true,
	})
	var expected := 1.5 + DifficultyEstimate.BOSS_WEIGHT + DifficultyEstimate.PATROL_WEIGHT + DifficultyEstimate.HR_WEIGHT \
		+ DifficultyEstimate.KEY_WEIGHT + DifficultyEstimate.CODE_WEIGHT + DifficultyEstimate.COLLEAGUE_WEIGHT
	assert_almost_eq(DifficultyEstimate.index(full), expected, 0.001, "Chaque element compte")


func test_un_boss_ou_une_patrouille_plus_rapide_est_plus_dur() -> void:
	var slow := DifficultyEstimate.index(_layout({"bosses": [_boss(2.0)]}))
	var fast := DifficultyEstimate.index(_layout({"bosses": [_boss(1.5)]}))
	assert_almost_eq(fast - slow, DifficultyEstimate.BOSS_WEIGHT * (2.0 / 1.5 - 1.0), 0.001, "Le Boss compte selon sa vitesse")
	var walker := DifficultyEstimate.index(_layout({"patrols": [{"left": 0.0, "right": 300.0, "speed": 150.0}]}))
	var runner := DifficultyEstimate.index(_layout({"patrols": [{"left": 0.0, "right": 300.0, "speed": 300.0}]}))
	assert_almost_eq(runner - walker, DifficultyEstimate.PATROL_WEIGHT, 0.001, "Deux fois plus vite, deux fois plus dur")


func test_une_limite_de_temps_serree_augmente_l_indice() -> void:
	var free := DifficultyEstimate.index(_layout())
	var loose := DifficultyEstimate.index(_layout({"time_limit": 10.0}))
	var tight := DifficultyEstimate.index(_layout({"time_limit": 5.0}))
	assert_almost_eq(loose - free, DifficultyEstimate.TIME_PRESSURE_WEIGHT * 0.5, 0.001, "Marge x2")
	assert_almost_eq(tight - free, DifficultyEstimate.TIME_PRESSURE_WEIGHT, 0.001, "Aucune marge")


func test_une_courbe_qui_monte_n_a_aucun_defaut() -> void:
	assert_eq(DifficultyEstimate.saw_tooth_faults([1.0, 2.0, 3.0, 4.0], []), [])


func test_un_niveau_d_introduction_peut_redescendre() -> void:
	# Le niveau 3 introduit une mecanique : il peut etre sous le 2, mais au-dessus du 1
	assert_eq(DifficultyEstimate.saw_tooth_faults([1.0, 3.0, 2.0, 4.0], [3]), [])


func test_un_niveau_ordinaire_ne_redescend_pas() -> void:
	assert_eq(DifficultyEstimate.saw_tooth_faults([1.0, 3.0, 2.0, 4.0], []), [3])


func test_un_niveau_d_introduction_reste_au_dessus_de_celui_d_avant_le_precedent() -> void:
	assert_eq(DifficultyEstimate.saw_tooth_faults([1.0, 3.0, 0.5, 4.0], [3]), [3])


func test_le_dernier_niveau_est_le_plus_dur() -> void:
	# Le niveau 4 introduit une mecanique et depasse le 2, mais le 3 reste plus dur
	assert_eq(DifficultyEstimate.saw_tooth_faults([1.0, 2.0, 5.0, 3.0], [4]), [4])
