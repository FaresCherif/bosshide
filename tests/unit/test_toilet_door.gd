extends GutTest

# Porte des toilettes a l'arrivee : voyant VACANT, puis OCCUPIED quand le joueur est entre


func test_le_voyant_dit_si_les_toilettes_sont_libres() -> void:
	assert_eq(ToiletDoorVisual.sign_text(false), "VACANT", "Libre : VACANT")
	assert_eq(ToiletDoorVisual.sign_text(true), "OCCUPIED", "Occupe : OCCUPIED")


func test_le_voyant_passe_du_vert_au_rouge() -> void:
	var vacant := ToiletDoorVisual.sign_color(false)
	var occupied := ToiletDoorVisual.sign_color(true)
	assert_gt(vacant.g, vacant.r, "Libre : vert")
	assert_gt(occupied.r, occupied.g, "Occupe : rouge")


func test_la_porte_touche_le_mur_droit_comme_l_arrivee() -> void:
	var visual: Control = autofree(load("res://level/toilet_door.tscn").instantiate())
	assert_true(visual is ToiletDoorVisual, "La scene doit etre la porte des toilettes")
	assert_eq(visual.position.x + visual.size.x, 20.0, "La porte doit finir au bord droit de l'arrivee")
	assert_eq(visual.position.y + visual.size.y, PlayerLook.FEET_Y, "La porte doit poser sur le sol")
	assert_gt(visual.size.y, PlayerLook.HEIGHT, "Le joueur doit passer sous l'encadrement")
