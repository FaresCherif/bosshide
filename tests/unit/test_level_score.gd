extends GutTest


func test_au_depart_le_chrono_est_a_zero_et_le_score_au_maximum() -> void:
	var score := LevelScore.new()
	assert_eq(score.elapsed(), 0.0, "Le chrono doit etre a zero au depart")
	assert_eq(score.score(), LevelScore.BASE_SCORE, "Le score doit etre au maximum au depart")


func test_update_cumule_le_temps() -> void:
	var score := LevelScore.new()
	score.update(1.5)
	score.update(2.0)
	assert_almost_eq(score.elapsed(), 3.5, 0.0001, "Le chrono doit cumuler le temps")


func test_stop_fige_le_chrono() -> void:
	var score := LevelScore.new()
	score.update(2.0)
	score.stop()
	score.update(5.0)
	assert_almost_eq(score.elapsed(), 2.0, 0.0001, "Le chrono arrete ne doit plus avancer")


func test_le_score_baisse_avec_le_temps() -> void:
	var score := LevelScore.new()
	score.update(12.34)
	assert_eq(score.score(), 877, "Le score doit perdre 10 points par seconde")


func test_sous_le_temps_de_reference_le_score_est_au_maximum() -> void:
	var score := LevelScore.new()
	score.update(29.9)
	assert_eq(score.score(30.0), LevelScore.BASE_SCORE, "Sous le par, rien n'est retire")
	score.add_wrong_code()
	assert_eq(score.score(30.0), LevelScore.BASE_SCORE - LevelScore.WRONG_CODE_PENALTY, "Les penalites comptent toujours")


func test_au_dela_du_temps_de_reference_le_score_perd_dix_points_par_seconde() -> void:
	var score := LevelScore.new()
	score.update(42.34)
	assert_eq(score.score(30.0), 877, "12,34 s au-dela du par")


func test_le_score_ne_descend_pas_sous_zero() -> void:
	var score := LevelScore.new()
	score.update(500.0)
	assert_eq(score.score(), 0, "Le score ne doit pas etre negatif")


func test_format_du_temps_a_zero() -> void:
	assert_eq(LevelScore.format_time(0.0), "00:00.0")


func test_format_du_temps_en_secondes() -> void:
	assert_eq(LevelScore.format_time(12.34), "00:12.3")


func test_format_du_temps_en_minutes() -> void:
	assert_eq(LevelScore.format_time(75.5), "01:15.5")


func test_une_penalite_baisse_le_score() -> void:
	var score := LevelScore.new()
	score.add_penalty(LevelScore.WRONG_CODE_PENALTY)
	assert_eq(score.score(), LevelScore.BASE_SCORE - 100, "Un mauvais code doit couter 100 points")


func test_les_penalites_ne_rendent_pas_le_score_negatif() -> void:
	var score := LevelScore.new()
	score.update(95.0)
	score.add_penalty(LevelScore.WRONG_CODE_PENALTY)
	assert_eq(score.score(), 0, "Le score ne doit pas etre negatif")


func test_un_mauvais_code_est_compte_et_penalise() -> void:
	var score := LevelScore.new()
	score.add_wrong_code()
	score.add_wrong_code()
	assert_eq(score.wrong_codes(), 2, "Les mauvais codes doivent etre comptes")
	assert_eq(score.wrong_answers(), 0)
	assert_eq(score.score(), LevelScore.BASE_SCORE - 2 * LevelScore.WRONG_CODE_PENALTY)


func test_une_mauvaise_reponse_est_comptee_et_penalisee() -> void:
	var score := LevelScore.new()
	score.add_wrong_answer()
	assert_eq(score.wrong_answers(), 1, "Les mauvaises reponses doivent etre comptees")
	assert_eq(score.wrong_codes(), 0)
	assert_eq(score.score(), LevelScore.BASE_SCORE - LevelScore.WRONG_ANSWER_PENALTY)


func test_sans_limite_le_temps_n_est_jamais_ecoule() -> void:
	var score := LevelScore.new()
	score.update(10000.0)
	assert_false(score.is_time_up(0.0), "Un niveau sans limite ne finit jamais par le temps")


func test_le_temps_restant_diminue() -> void:
	var score := LevelScore.new()
	score.update(30.0)
	assert_eq(score.time_left(100.0), 70.0, "Il reste la limite moins le temps ecoule")
	assert_false(score.is_time_up(100.0), "Le temps n'est pas encore ecoule")


func test_le_temps_restant_ne_descend_pas_sous_zero() -> void:
	var score := LevelScore.new()
	score.update(120.0)
	assert_eq(score.time_left(100.0), 0.0, "Le temps restant s'arrete a zero")
	assert_true(score.is_time_up(100.0), "Le temps est ecoule")


func test_le_chrono_compte_a_rebours_seulement_avec_une_limite() -> void:
	var score := LevelScore.new()
	score.update(30.0)
	assert_eq(score.chrono_seconds(0.0), 30.0, "Sans limite, le chrono affiche le temps ecoule")
	assert_eq(score.chrono_seconds(100.0), 70.0, "Avec une limite, le chrono affiche le temps restant")


func test_l_alerte_s_allume_dans_les_dernieres_secondes() -> void:
	var score := LevelScore.new()
	score.update(100.0 - LevelScore.TIME_WARNING - 0.1)
	assert_false(score.is_running_out(100.0), "Pas d'alerte avant les dernieres secondes")
	score.update(0.2)
	assert_true(score.is_running_out(100.0), "Alerte dans les dernieres secondes")
	assert_false(LevelScore.new().is_running_out(0.0), "Pas d'alerte sans limite")


func test_le_coeur_bat_quand_on_passe_sous_les_dix_secondes() -> void:
	assert_true(LevelScore.warning_tick(10.02, 9.99), "Le coeur doit battre en passant sous 10 s")


func test_le_coeur_bat_a_chaque_nouvelle_seconde() -> void:
	assert_true(LevelScore.warning_tick(5.01, 4.98), "Le coeur doit battre a chaque seconde")
	assert_false(LevelScore.warning_tick(4.7, 4.6), "Pas de battement au milieu d'une seconde")


func test_le_coeur_ne_bat_pas_avant_les_dernieres_secondes() -> void:
	assert_false(LevelScore.warning_tick(15.01, 14.98), "Pas de battement avant les dix dernieres secondes")


func test_le_coeur_ne_bat_plus_a_zero() -> void:
	assert_false(LevelScore.warning_tick(0.02, 0.0), "A zero, c'est le game over qui sonne")


func test_dix_battements_pendant_les_dix_dernieres_secondes() -> void:
	var beats := 0
	var left := 12.0
	while left > 0.0:
		var next := maxf(0.0, left - 1.0 / 60.0)
		if LevelScore.warning_tick(left, next):
			beats += 1
		left = next
	assert_eq(beats, 10, "Un battement par seconde des dix dernieres")
