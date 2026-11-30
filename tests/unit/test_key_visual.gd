extends GutTest

# Cle des archives : laiton, etiquette, reflet qui scintille


func test_l_etiquette_est_celle_des_archives() -> void:
	assert_eq(KeyVisual.TAG_TEXT, DoorVisual.PLATES[DoorVisual.Style.KEY], "La cle porte le nom de la porte qu'elle ouvre")


func test_le_reflet_passe_de_temps_en_temps() -> void:
	assert_true(KeyVisual.glint_visible(0.05), "Le reflet passe au debut de chaque periode")
	assert_false(KeyVisual.glint_visible(KeyVisual.GLINT_PERIOD / 2.0), "Le reflet est eteint le reste du temps")
	assert_true(KeyVisual.glint_visible(KeyVisual.GLINT_PERIOD + 0.05), "Le reflet revient a chaque periode")


func test_sans_reflet_la_cle_ne_scintille_pas() -> void:
	var key: KeyVisual = add_child_autofree(KeyVisual.new())
	key.glint = false
	key._process(0.05)
	assert_false(key.is_glinting(), "L'icone du HUD ne scintille pas")
	key.glint = true
	assert_true(key.is_glinting(), "La cle posee scintille au debut de la periode")
