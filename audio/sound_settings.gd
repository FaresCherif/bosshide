class_name SoundSettings
extends RefCounted

# Volume general du jeu et volume de la musique, de 0 (muet) a 1, regles par les curseurs de la
# pause et du menu. Ils sont ranges dans leur propre fichier : broyer son dossier (SaveData.erase)
# ne les remet pas a zero.

const DEFAULT_VOLUME := 0.8
const SECTION := "sound"
const KEY := "volume"
const DEFAULT_MUSIC_VOLUME := 0.7
const MUSIC_KEY := "music"
# Sous ce volume, le bus est coupe
const MUTE_DB := -80.0

# Les tests le redirigent vers un fichier a part (tests/pre_run_hook.gd)
static var path := "user://settings.cfg"

var _volume := DEFAULT_VOLUME
var _music := DEFAULT_MUSIC_VOLUME


func volume() -> float:
	return _volume


func set_volume(value: float) -> void:
	_volume = clampf(value, 0.0, 1.0)


func is_muted() -> bool:
	return _volume <= 0.0


func volume_db() -> float:
	return MUTE_DB if is_muted() else linear_to_db(_volume)


func music_volume() -> float:
	return _music


func set_music_volume(value: float) -> void:
	_music = clampf(value, 0.0, 1.0)


func is_music_muted() -> bool:
	return _music <= 0.0


func music_volume_db() -> float:
	return MUTE_DB if is_music_muted() else linear_to_db(_music)


# Un fichier absent ou illisible, ou une valeur fausse, laissent le volume par defaut
func load_from(file_path := "") -> void:
	var config := ConfigFile.new()
	if config.load(_resolve(file_path)) != OK:
		return
	var value: Variant = config.get_value(SECTION, KEY, DEFAULT_VOLUME)
	if typeof(value) in [TYPE_FLOAT, TYPE_INT]:
		set_volume(float(value))
	var music: Variant = config.get_value(SECTION, MUSIC_KEY, DEFAULT_MUSIC_VOLUME)
	if typeof(music) in [TYPE_FLOAT, TYPE_INT]:
		set_music_volume(float(music))


# Relit le fichier pour garder les touches qui y sont rangees (KeyBindings)
func save(file_path := "") -> void:
	var config := ConfigFile.new()
	config.load(_resolve(file_path))
	config.set_value(SECTION, KEY, _volume)
	config.set_value(SECTION, MUSIC_KEY, _music)
	config.save(_resolve(file_path))


static func erase(file_path := "") -> void:
	var target := _resolve(file_path)
	if FileAccess.file_exists(target):
		DirAccess.remove_absolute(target)


static func _resolve(file_path: String) -> String:
	return file_path if file_path != "" else path
