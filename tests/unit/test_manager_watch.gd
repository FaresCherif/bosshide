extends GutTest


func test_au_depart_le_manager_est_de_face() -> void:
	var watch := ManagerWatch.new()
	assert_true(watch.is_facing(), "Le manager doit commencer de face")


func test_le_manager_reste_de_face_juste_avant_10_secondes() -> void:
	var watch := ManagerWatch.new()
	watch.update(9.9)
	assert_true(watch.is_facing(), "Le manager doit rester de face pendant 10 secondes")


func test_le_manager_se_retourne_apres_10_secondes() -> void:
	var watch := ManagerWatch.new()
	watch.update(10.0)
	assert_false(watch.is_facing(), "Le manager doit etre de dos apres 10 secondes")


func test_le_manager_reste_de_dos_juste_avant_15_secondes() -> void:
	var watch := ManagerWatch.new()
	watch.update(10.0)
	watch.update(4.9)
	assert_false(watch.is_facing(), "Le manager doit rester de dos pendant 5 secondes")


func test_le_manager_revient_de_face_apres_15_secondes() -> void:
	var watch := ManagerWatch.new()
	watch.update(10.0)
	watch.update(5.0)
	assert_true(watch.is_facing(), "Le manager doit revenir de face apres 5 secondes de dos")


func test_le_cycle_se_repete() -> void:
	var watch := ManagerWatch.new()
	watch.update(15.0)
	watch.update(10.0)
	assert_false(watch.is_facing(), "Le manager doit se retourner a nouveau au deuxieme cycle")


func test_le_temps_en_trop_est_reporte_sur_la_phase_suivante() -> void:
	var watch := ManagerWatch.new()
	watch.update(12.0)
	watch.update(3.0)
	assert_true(watch.is_facing(), "Les 2 secondes en trop doivent compter dans la phase de dos")


func test_un_grand_delta_traverse_plusieurs_phases() -> void:
	var watch := ManagerWatch.new()
	watch.update(26.0)
	assert_false(watch.is_facing(), "A 26 secondes le manager doit etre de dos au deuxieme cycle")


func test_le_balayage_dure_toute_la_phase_de_face() -> void:
	var duration := ManagerWatch.SCAN_ORDER.size() * ManagerWatch.SECTOR_DURATION
	assert_eq(duration, ManagerWatch.FACING_DURATION, "Le balayage doit remplir les 10 secondes de face")


func test_le_manager_balaye_de_gauche_a_droite_puis_de_droite_a_gauche() -> void:
	var watch := ManagerWatch.new()
	for expected in [-1, 0, 1, 0, -1]:
		assert_eq(watch.current_sector(), expected, "Le manager doit suivre l'ordre gauche, centre, droite, centre, gauche")
		watch.update(ManagerWatch.SECTOR_DURATION)


func test_le_manager_reste_sur_une_zone_juste_avant_2_secondes() -> void:
	var watch := ManagerWatch.new()
	watch.update(1.9)
	assert_eq(watch.current_sector(), -1, "Le manager doit rester 2 secondes sur la zone gauche")


func test_le_balayage_recommence_au_cycle_suivant() -> void:
	var watch := ManagerWatch.new()
	watch.update(15.0)
	assert_eq(watch.current_sector(), -1, "Le balayage doit recommencer a gauche")
	watch.update(ManagerWatch.SECTOR_DURATION)
	assert_eq(watch.current_sector(), 0, "Le balayage doit continuer au centre")


func test_les_trois_zones_decoupent_la_largeur() -> void:
	assert_eq(ManagerWatch.sector_at(-150.0, 600.0), -1, "A -150 le corps doit etre dans la zone gauche")
	assert_eq(ManagerWatch.sector_at(-99.0, 600.0), 0, "A -99 le corps doit etre au centre")
	assert_eq(ManagerWatch.sector_at(0.0, 600.0), 0, "A 0 le corps doit etre au centre")
	assert_eq(ManagerWatch.sector_at(99.0, 600.0), 0, "A 99 le corps doit etre au centre")
	assert_eq(ManagerWatch.sector_at(150.0, 600.0), 1, "A 150 le corps doit etre dans la zone droite")


func test_le_manager_voit_la_zone_regardee() -> void:
	var watch := ManagerWatch.new()
	assert_true(watch.sees(-200.0, 600.0), "Le manager doit voir dans la zone regardee")


func test_le_manager_ne_voit_pas_les_autres_zones() -> void:
	var watch := ManagerWatch.new()
	assert_false(watch.sees(0.0, 600.0), "Le manager ne doit pas voir le centre en regardant a gauche")
	assert_false(watch.sees(200.0, 600.0), "Le manager ne doit pas voir la droite en regardant a gauche")


func test_de_dos_le_manager_ne_voit_aucune_zone() -> void:
	var watch := ManagerWatch.new()
	watch.update(ManagerWatch.FACING_DURATION)
	for offset in [-200.0, 0.0, 200.0]:
		assert_false(watch.sees(offset, 600.0), "De dos le manager ne doit rien voir")


func _watch_after(seconds: float) -> ManagerWatch:
	var watch := ManagerWatch.new()
	watch.update(seconds)
	return watch


func test_la_position_du_regard_suit_le_balayage() -> void:
	var expected := {
		1.0: -1.0, 2.0: -0.5, 3.0: 0.0, 4.0: 0.5, 5.0: 1.0, 6.0: 0.5, 7.0: 0.0, 8.0: -0.5, 9.0: -1.0,
	}
	for seconds in expected:
		assert_eq(_watch_after(seconds).look_position(), expected[seconds], "Position du regard a %s secondes" % seconds)


func test_le_regard_attend_a_gauche_au_debut_et_a_la_fin() -> void:
	assert_eq(ManagerWatch.new().look_position(), -1.0, "Le regard doit commencer a gauche")
	assert_eq(_watch_after(0.5).look_position(), -1.0, "Le regard doit attendre a gauche la premiere seconde")
	assert_eq(_watch_after(9.5).look_position(), -1.0, "Le regard doit attendre a gauche la derniere seconde")


func test_le_regard_avance_progressivement() -> void:
	assert_eq(_watch_after(2.5).look_position(), -0.25, "Le regard doit glisser entre deux zones")


func test_le_regard_est_au_milieu_de_chaque_zone_a_mi_etape() -> void:
	for step in ManagerWatch.SCAN_ORDER.size():
		var seconds := (step + 0.5) * ManagerWatch.SECTOR_DURATION
		assert_eq(_watch_after(seconds).look_position(), float(ManagerWatch.SCAN_ORDER[step]), "Le regard doit etre au milieu de la zone")


func test_le_regard_passe_la_limite_quand_la_zone_change() -> void:
	for step in range(1, ManagerWatch.SCAN_ORDER.size()):
		var seconds := step * ManagerWatch.SECTOR_DURATION
		assert_eq(absf(_watch_after(seconds).look_position()), 0.5, "Le regard doit etre sur une limite au changement de zone")


func test_de_dos_le_regard_est_a_gauche() -> void:
	assert_eq(_watch_after(12.0).look_position(), -1.0, "De dos le regard doit etre pret a repartir de la gauche")


func test_la_fleche_est_visible_de_face() -> void:
	assert_true(ManagerWatch.new().is_arrow_visible(), "La fleche doit etre visible de face")


func test_la_fleche_est_cachee_de_dos() -> void:
	assert_false(_watch_after(ManagerWatch.FACING_DURATION).is_arrow_visible(), "La fleche doit etre cachee de dos")
	assert_false(_watch_after(13.5).is_arrow_visible(), "La fleche doit rester cachee 1,5 seconde avant le retournement")


func test_la_fleche_previent_avant_le_retournement() -> void:
	assert_true(_watch_after(14.5).is_arrow_visible(), "La fleche doit reapparaitre juste avant le retournement")


func test_les_durees_sont_reglables() -> void:
	var watch := ManagerWatch.new(6.0, 4.0, 1.2)
	watch.update(5.9)
	assert_true(watch.is_facing(), "Le manager reste de face pendant la duree choisie")
	watch.update(0.1)
	assert_false(watch.is_facing(), "Le manager se retourne apres la duree choisie")
	watch.update(4.0)
	assert_true(watch.is_facing(), "Le manager revient de face apres la duree de dos choisie")


func test_la_duree_par_tiers_est_reglable() -> void:
	var watch := ManagerWatch.new(6.0, 4.0, 1.2)
	assert_eq(watch.current_sector(), -1, "Le scan commence a gauche")
	watch.update(1.3)
	assert_eq(watch.current_sector(), 0, "Le scan passe au centre apres la duree par tiers choisie")
	watch.update(1.2)
	assert_eq(watch.current_sector(), 1, "Puis a droite")


func test_par_defaut_les_durees_sont_celles_d_origine() -> void:
	var watch := ManagerWatch.new()
	watch.update(ManagerWatch.FACING_DURATION - 0.1)
	assert_true(watch.is_facing(), "Les valeurs par defaut ne changent pas")
	watch.update(0.1)
	assert_false(watch.is_facing(), "Les valeurs par defaut ne changent pas")


# Sans duree de dos, le manager ne se retourne jamais et balaie en continu
func _sweep_after(seconds: float) -> ManagerWatch:
	var watch := ManagerWatch.new(ManagerWatch.FACING_DURATION, 0.0, 2.0)
	watch.update(seconds)
	return watch


func test_sans_pause_le_manager_ne_se_retourne_jamais() -> void:
	for seconds in [0.0, 7.9, 8.0, 10.0, 15.0, 33.3, 100.0]:
		var watch := _sweep_after(seconds)
		assert_true(watch.is_facing(), "Le manager reste de face a %s secondes" % seconds)
		assert_true(watch.is_arrow_visible(), "La fleche reste visible a %s secondes" % seconds)


# Avec 2 s par tiers et 1 s d'arret a chaque bout : arret a gauche (0-1), vers la droite (1-5),
# arret a droite (5-6), vers la gauche (6-10), puis le cycle recommence
func test_sans_pause_le_manager_balaie_de_gauche_a_droite_en_boucle() -> void:
	var times := [0.5, 3.0, 5.5, 8.0, 10.5, 13.0, 15.5]
	var expected := [-1, 0, 1, 0, -1, 0, 1]
	for i in times.size():
		assert_eq(_sweep_after(times[i]).current_sector(), expected[i], "Zone regardee a %s secondes" % times[i])


func test_le_regard_s_arrete_une_seconde_a_chaque_bout() -> void:
	assert_eq(ManagerWatch.SIDE_PAUSE, 1.0)
	for seconds in [0.0, 0.5, 0.99, 10.0, 10.9]:
		assert_eq(_sweep_after(seconds).look_position(), -1.0, "Arret a gauche a %s secondes" % seconds)
	for seconds in [5.0, 5.5, 5.99]:
		assert_eq(_sweep_after(seconds).look_position(), 1.0, "Arret a droite a %s secondes" % seconds)
	assert_gt(_sweep_after(1.2).look_position(), -1.0, "Apres l'arret, le regard repart")
	assert_lt(_sweep_after(6.2).look_position(), 1.0, "Il repart aussi de la droite")


func test_sans_pause_le_regard_glisse_sans_a_coup() -> void:
	var previous := _sweep_after(0.0).look_position()
	var seconds := 0.1
	while seconds <= 24.0:
		var look := _sweep_after(seconds).look_position()
		assert_lt(absf(look - previous), 0.1, "Le regard ne doit pas sauter a %s secondes" % seconds)
		previous = look
		seconds += 0.1


func test_sans_pause_le_regard_est_au_milieu_de_chaque_zone() -> void:
	var times := [0.5, 3.0, 5.5, 8.0, 10.5]
	var expected := [-1.0, 0.0, 1.0, 0.0, -1.0]
	for i in times.size():
		assert_almost_eq(_sweep_after(times[i]).look_position(), expected[i], 0.001, "Le regard au milieu de la zone a %s secondes" % times[i])


func test_sans_pause_le_regard_passe_la_limite_quand_la_zone_change() -> void:
	for seconds in [2.0, 4.0, 7.0, 9.0, 12.0, 14.0]:
		assert_almost_eq(absf(_sweep_after(seconds).look_position()), 0.5, 0.001, "Le regard sur une limite a %s secondes" % seconds)


func test_le_regard_couvre_un_tiers_centre_sur_sa_position() -> void:
	var watch := _sweep_after(1.0)
	assert_eq(watch.look_center(600.0), -200.0, "Au milieu de la zone gauche")
	watch = _sweep_after(2.0)
	assert_almost_eq(watch.look_center(600.0), -100.0, 0.001, "Entre la gauche et le centre")


func test_sans_pause_la_detection_glisse_avec_le_regard() -> void:
	# A 2 s, le regard est entre la gauche et le centre : il voit de -200 a 0
	var watch := _sweep_after(2.0)
	assert_true(watch.sees(-150.0, 600.0), "Le regard couvre encore le bord droit de la zone gauche")
	assert_true(watch.sees(-10.0, 600.0), "Et deja le bord gauche du centre")
	assert_false(watch.sees(-250.0, 600.0), "Plus le bord gauche de la zone")
	assert_false(watch.sees(50.0, 600.0), "Pas encore la droite du centre")
