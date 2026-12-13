extends GutTest

# Fichiers des musiques, generes par tools/make_music.py : des WAV qui bouclent sans couture


func _paths() -> Array:
	var paths := []
	for track: String in [MusicRules.MENU, MusicRules.LEVEL, MusicRules.WHEEL, MusicRules.SUCCESS, MusicRules.FAILURE]:
		paths.append(MusicRules.path(track))
	paths.append(MusicRules.TENSION_PATH)
	return paths


func test_chaque_musique_a_son_fichier_wav() -> void:
	for path: String in _paths():
		assert_true(load(path) is AudioStreamWAV, "%s doit etre un WAV importe" % path)


func test_chaque_musique_boucle() -> void:
	for path: String in _paths():
		var stream := load(path) as AudioStreamWAV
		if stream == null:
			fail_test("%s manque" % path)
			continue
		assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, "%s doit boucler" % path)
		assert_eq(stream.loop_begin, 0, "%s doit boucler depuis le debut" % path)


func test_la_tension_a_la_longueur_de_la_boucle_calme() -> void:
	var calm := load(MusicRules.path(MusicRules.LEVEL)) as AudioStreamWAV
	var tension := load(MusicRules.TENSION_PATH) as AudioStreamWAV
	assert_almost_eq(tension.get_length(), calm.get_length(), 0.0001, "Les deux couches doivent rester calees")
	assert_eq(tension.loop_end, calm.loop_end)
