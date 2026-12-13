extends GutTest

const FILE := "user://test_sound_settings_unit.cfg"


func after_each() -> void:
	SoundSettings.erase(FILE)


func test_le_volume_par_defaut() -> void:
	assert_eq(SoundSettings.new().volume(), SoundSettings.DEFAULT_VOLUME)


func test_le_volume_reste_entre_0_et_1() -> void:
	var settings := SoundSettings.new()
	settings.set_volume(1.5)
	assert_eq(settings.volume(), 1.0, "Le volume ne doit pas depasser 1")
	settings.set_volume(-0.5)
	assert_eq(settings.volume(), 0.0, "Le volume ne doit pas descendre sous 0")


func test_a_zero_le_son_est_coupe() -> void:
	var settings := SoundSettings.new()
	settings.set_volume(0.0)
	assert_true(settings.is_muted(), "A zero, le son doit etre coupe")
	assert_eq(settings.volume_db(), SoundSettings.MUTE_DB)


func test_au_maximum_le_bus_est_a_zero_decibel() -> void:
	var settings := SoundSettings.new()
	settings.set_volume(1.0)
	assert_false(settings.is_muted())
	assert_almost_eq(settings.volume_db(), 0.0, 0.001)


func test_plus_le_volume_est_bas_plus_les_decibels_baissent() -> void:
	var low := SoundSettings.new()
	low.set_volume(0.2)
	var high := SoundSettings.new()
	high.set_volume(0.7)
	assert_lt(low.volume_db(), high.volume_db())


func test_le_volume_est_sauvegarde_et_relu() -> void:
	var settings := SoundSettings.new()
	settings.set_volume(0.35)
	settings.save(FILE)
	var loaded := SoundSettings.new()
	loaded.load_from(FILE)
	assert_almost_eq(loaded.volume(), 0.35, 0.0001, "Le volume doit etre relu")


func test_sans_fichier_le_volume_par_defaut() -> void:
	var loaded := SoundSettings.new()
	loaded.load_from(FILE)
	assert_eq(loaded.volume(), SoundSettings.DEFAULT_VOLUME)


func test_une_valeur_fausse_est_ignoree() -> void:
	var config := ConfigFile.new()
	config.set_value(SoundSettings.SECTION, SoundSettings.KEY, "fort")
	config.save(FILE)
	var loaded := SoundSettings.new()
	loaded.load_from(FILE)
	assert_eq(loaded.volume(), SoundSettings.DEFAULT_VOLUME, "Une valeur fausse doit laisser le defaut")


func test_une_valeur_trop_grande_est_bornee() -> void:
	var config := ConfigFile.new()
	config.set_value(SoundSettings.SECTION, SoundSettings.KEY, 3)
	config.save(FILE)
	var loaded := SoundSettings.new()
	loaded.load_from(FILE)
	assert_eq(loaded.volume(), 1.0)


func test_effacer_la_sauvegarde_garde_le_volume() -> void:
	var settings := SoundSettings.new()
	settings.set_volume(0.3)
	settings.save()
	SaveData.erase()
	var loaded := SoundSettings.new()
	loaded.load_from()
	assert_almost_eq(loaded.volume(), 0.3, 0.0001, "Broyer son dossier ne doit pas toucher au volume")
	SoundSettings.erase()


func test_le_volume_de_la_musique_par_defaut() -> void:
	assert_eq(SoundSettings.new().music_volume(), SoundSettings.DEFAULT_MUSIC_VOLUME)


func test_le_volume_de_la_musique_reste_entre_0_et_1() -> void:
	var settings := SoundSettings.new()
	settings.set_music_volume(2.0)
	assert_eq(settings.music_volume(), 1.0)
	settings.set_music_volume(-1.0)
	assert_eq(settings.music_volume(), 0.0)
	assert_true(settings.is_music_muted(), "A zero, la musique doit etre coupee")
	assert_eq(settings.music_volume_db(), SoundSettings.MUTE_DB)


func test_la_musique_ne_change_pas_le_volume_general() -> void:
	var settings := SoundSettings.new()
	settings.set_volume(0.5)
	settings.set_music_volume(0.1)
	assert_eq(settings.volume(), 0.5)


func test_les_deux_volumes_sont_sauvegardes_avec_les_touches() -> void:
	var bindings := KeyBindings.new()
	bindings.assign("work", 1, KEY_T, KEY_T)
	bindings.save(FILE)
	var settings := SoundSettings.new()
	settings.set_volume(0.45)
	settings.set_music_volume(0.25)
	settings.save(FILE)
	var loaded := SoundSettings.new()
	loaded.load_from(FILE)
	assert_almost_eq(loaded.volume(), 0.45, 0.0001, "Le volume general doit etre relu")
	assert_almost_eq(loaded.music_volume(), 0.25, 0.0001, "Le volume de la musique doit etre relu")
	var keys := KeyBindings.new()
	keys.load_from(FILE)
	assert_eq(keys.keys("work")[1], KEY_T, "Les touches ne doivent pas etre effacees")


func test_une_valeur_fausse_pour_la_musique_est_ignoree() -> void:
	var config := ConfigFile.new()
	config.set_value(SoundSettings.SECTION, SoundSettings.MUSIC_KEY, "jazz")
	config.set_value(SoundSettings.SECTION, SoundSettings.KEY, 0.4)
	config.save(FILE)
	var loaded := SoundSettings.new()
	loaded.load_from(FILE)
	assert_eq(loaded.music_volume(), SoundSettings.DEFAULT_MUSIC_VOLUME)
	assert_almost_eq(loaded.volume(), 0.4, 0.0001, "Le volume general reste lu")


func test_le_haut_parleur_montre_le_volume_en_ondes() -> void:
	assert_eq(PaSpeaker.wave_count(0.0), 0, "Muet : aucune onde")
	assert_eq(PaSpeaker.wave_count(0.2), 1)
	assert_eq(PaSpeaker.wave_count(0.5), 2)
	assert_eq(PaSpeaker.wave_count(1.0), PaSpeaker.WAVES, "Au maximum, toutes les ondes")
