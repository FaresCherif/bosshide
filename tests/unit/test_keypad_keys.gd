extends GutTest

# Touches dessinees du panneau du digicode


func test_les_touches_sont_en_grille_de_telephone() -> void:
	assert_eq(KeypadKeys.cell("1"), Vector2i(0, 0), "1 en haut a gauche")
	assert_eq(KeypadKeys.cell("3"), Vector2i(2, 0), "3 en haut a droite")
	assert_eq(KeypadKeys.cell("5"), Vector2i(1, 1), "5 au milieu")
	assert_eq(KeypadKeys.cell("0"), Vector2i(1, 3), "0 en bas au milieu")
	assert_eq(KeypadKeys.cell("back"), Vector2i(0, 3), "Effacer en bas a gauche")
	assert_eq(KeypadKeys.cell("ok"), Vector2i(2, 3), "Valider en bas a droite")
	assert_eq(KeypadKeys.cell("x"), Vector2i(-1, -1), "Une touche inconnue n'a pas de case")


func test_chaque_chiffre_a_sa_touche() -> void:
	for digit in 10:
		assert_ne(KeypadKeys.cell(str(digit)), Vector2i(-1, -1), "Il manque la touche %d" % digit)


func test_une_touche_s_enfonce_puis_se_releve() -> void:
	var keys: KeypadKeys = add_child_autofree(KeypadKeys.new())
	assert_false(keys.is_pressed("4"), "Les touches sont levees au depart")
	keys.flash("4")
	assert_true(keys.is_pressed("4"), "La touche tapee s'enfonce")
	keys._process(KeypadKeys.FLASH_TIME + 0.01)
	assert_false(keys.is_pressed("4"), "La touche se releve ensuite")


func test_une_nouvelle_touche_remplace_la_precedente() -> void:
	var keys: KeypadKeys = add_child_autofree(KeypadKeys.new())
	keys.flash("4")
	keys.flash("ok")
	assert_false(keys.is_pressed("4"), "Une seule touche enfoncee a la fois")
	assert_true(keys.is_pressed("ok"), "La derniere touche tapee est enfoncee")
