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


func test_le_haut_parleur_montre_le_volume_en_ondes() -> void:
	assert_eq(PaSpeaker.wave_count(0.0), 0, "Muet : aucune onde")
	assert_eq(PaSpeaker.wave_count(0.2), 1)
	assert_eq(PaSpeaker.wave_count(0.5), 2)
	assert_eq(PaSpeaker.wave_count(1.0), PaSpeaker.WAVES, "Au maximum, toutes les ondes")
