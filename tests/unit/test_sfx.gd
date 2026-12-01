extends GutTest


func before_each() -> void:
	Sfx.played.clear()
	# Les sons des tests precedents peuvent encore jouer
	for player: AudioStreamPlayer in Sfx.get_children():
		player.stop()


func test_sfx_est_un_autoload() -> void:
	assert_not_null(get_tree().root.get_node_or_null("Sfx"), "Sfx doit etre charge au demarrage")


func test_jouer_un_son_le_garde_dans_l_historique() -> void:
	Sfx.play(SoundBank.CLICK)
	assert_eq(Sfx.played, [SoundBank.CLICK] as Array[String])


func test_un_son_inconnu_est_ignore() -> void:
	Sfx.play("inconnu")
	assert_eq(Sfx.played.size(), 0, "Un son inconnu ne doit rien jouer")


func test_plusieurs_sons_se_superposent() -> void:
	Sfx.play(SoundBank.STEP)
	Sfx.play(SoundBank.BUSTED)
	var playing := Sfx.get_children().filter(func(p: AudioStreamPlayer) -> bool: return p.playing)
	assert_eq(playing.size(), 2, "Deux sons doivent jouer en meme temps")


func test_l_historique_est_limite() -> void:
	for i in Sfx.HISTORY + 5:
		Sfx.play(SoundBank.CLICK)
	assert_eq(Sfx.played.size(), Sfx.HISTORY)
