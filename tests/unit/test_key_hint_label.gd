extends GutTest

# Les lignes d'aide qui nomment une touche suivent les touches choisies par le joueur


func after_each() -> void:
	KeyBindings.new().apply()


func _label(template: String) -> KeyHintLabel:
	var label := KeyHintLabel.new()
	label.text = template
	return add_child_autofree(label)


func test_le_modele_est_mis_en_forme_avec_les_touches() -> void:
	var label := _label("{restart}: play again - Esc: level select")
	assert_eq(label.text, "R: play again - Esc: level select")
	assert_true(label.is_in_group(KeyHintLabel.GROUP), "La ligne doit pouvoir etre rafraichie")


func test_la_ligne_suit_la_nouvelle_touche() -> void:
	var label := _label("{restart}: play again")
	var bindings := KeyBindings.new()
	bindings.assign("restart", 0, KEY_T)
	bindings.apply()
	get_tree().call_group(KeyHintLabel.GROUP, "refresh_keys")
	assert_eq(label.text, "T: play again")


func test_les_aides_des_ecrans_de_fin_nomment_la_touche_rejouer() -> void:
	var hud: Node = add_child_autofree(load("res://level/hud.tscn").instantiate())
	for path: String in ["MessageSucces/Aide", "MessageGameOver/Aide"]:
		var label: Label = hud.get_node(path)
		assert_true(label is KeyHintLabel, "%s doit suivre les touches" % path)
		assert_eq(label.text, "R: play again - Esc: level select")
	var review: Node = add_child_autofree(load("res://ui/annual_review.tscn").instantiate())
	var help: Label = review.get_node("Aide")
	assert_true(help is KeyHintLabel, "L'aide du bilan doit suivre les touches")
	assert_eq(help.text, "R: play again - Esc: mission list")
