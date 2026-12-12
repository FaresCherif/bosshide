extends GutTest

const POST_X := 0.0
const S := HrDuty.State


func test_au_depart_elle_est_de_face_a_son_poste() -> void:
	var duty := HrDuty.new(POST_X)
	assert_eq(duty.get_state(), S.POSTED)
	assert_true(duty.is_front(), "A son poste, elle regarde devant elle (de face)")
	assert_false(duty.is_alerted())
	assert_eq(duty.get_speed(), 0.0, "Elle ne bouge pas a son poste")


func test_sans_bruit_elle_reste_a_son_poste() -> void:
	var duty := HrDuty.new(POST_X)
	duty.update(10.0)
	assert_eq(duty.get_x(), POST_X)
	assert_true(duty.is_front())


func test_un_sifflement_l_attire_de_profil_vers_le_bruit() -> void:
	var duty := HrDuty.new(POST_X)
	duty.hear(-300.0)
	assert_false(duty.is_front(), "En marche, elle est de profil")
	assert_true(duty.is_alerted())
	assert_eq(duty.get_direction(), -1, "Elle regarde du cote ou elle va")
	duty.update(1.0)
	assert_eq(duty.get_x(), POST_X - HrDuty.SPEED, "Elle marche a sa vitesse")


func test_arrivee_elle_cherche_en_regardant_a_gauche_et_a_droite() -> void:
	var duty := HrDuty.new(POST_X)
	duty.hear(150.0)
	duty.update(1.0)
	assert_eq(duty.get_state(), S.SEARCHING, "Arrivee au bruit, elle cherche")
	assert_eq(duty.get_speed(), 0.0, "Elle ne bouge pas en cherchant")
	assert_true(duty.is_alerted())
	var sides := [duty.get_direction()]
	for i in 3:
		duty.update(HrDuty.LOOK_PERIOD)
		sides.append(duty.get_direction())
	assert_eq(sides, [1, -1, 1, -1], "Elle regarde d'un cote puis de l'autre, en boucle")


func test_apres_sa_recherche_elle_rentre_a_son_poste_et_se_remet_de_face() -> void:
	var duty := HrDuty.new(POST_X)
	duty.hear(150.0)
	duty.update(1.0)
	duty.update(HrDuty.SEARCH_TIME)
	assert_eq(duty.get_state(), S.RETURNING, "Apres 3 s, elle rentre")
	assert_false(duty.is_alerted(), "Le « ? » disparait au retour")
	assert_eq(duty.get_direction(), -1, "Elle regarde vers son poste en rentrant")
	duty.update(1.0)
	assert_eq(duty.get_x(), POST_X)
	assert_true(duty.is_front(), "Revenue a son poste, elle est de nouveau de face")


func test_elle_ne_cherche_pas_plus_longtemps_que_prevu() -> void:
	var duty := HrDuty.new(POST_X)
	duty.hear(150.0)
	duty.update(1.0)
	duty.update(HrDuty.SEARCH_TIME - 0.01)
	assert_eq(duty.get_state(), S.SEARCHING, "Juste avant 3 s, elle cherche encore")


func test_un_nouveau_sifflement_la_fait_repartir_pendant_son_retour() -> void:
	var duty := HrDuty.new(POST_X)
	duty.hear(150.0)
	duty.update(1.0)
	duty.update(HrDuty.SEARCH_TIME)
	duty.update(0.5)
	duty.hear(300.0)
	assert_eq(duty.get_state(), S.ATTRACTED)
	assert_eq(duty.get_direction(), 1, "Elle repart vers le nouveau bruit")


func test_un_sifflement_sous_ses_pieds_la_fait_chercher_sur_place() -> void:
	var duty := HrDuty.new(POST_X)
	duty.hear(POST_X)
	duty.update(0.01)
	assert_eq(duty.get_state(), S.SEARCHING)
	duty.update(HrDuty.SEARCH_TIME)
	assert_eq(duty.get_state(), S.POSTED, "Deja a son poste, elle se remet de face sans marcher")


func test_sa_vitesse_se_regle() -> void:
	var duty := HrDuty.new(POST_X, 300.0)
	duty.hear(600.0)
	duty.update(1.0)
	assert_eq(duty.get_x(), 300.0)
