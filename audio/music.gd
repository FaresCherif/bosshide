extends Node

# Autoload Music : joue les boucles de MusicRules sur le bus Music (regle par le curseur Music),
# avec un fondu enchaine d'une piste a l'autre. La piste du niveau a une seconde couche, la
# tension, lancee en meme temps et dont le volume suit MusicRules.step. Quitter le niveau (la
# pause) le met en pause au lieu de l'arreter : il reprend la ou il en etait.
# Les fondus sont calcules ici (advance), pas par des Tweens, pour que les tests les avancent.

const BUS := &"Music"
const CROSSFADE := 0.6
const END_FADE := 0.5
# Vitesse a laquelle un changement de gain (scenes, tirage de la roue) est suivi, en dB par seconde
const GAIN_SPEED := 12.0
const TRACKS := [MusicRules.MENU, MusicRules.LEVEL, MusicRules.WHEEL, MusicRules.SUCCESS, MusicRules.FAILURE]

enum State { STOPPED, PLAYING, PAUSED }

var current := MusicRules.NONE
# Niveau de la couche tension, de 0 a 1
var tension := 0.0

var _tension_wanted := false
# Piste de fin de niveau qui attend la fin du jingle, et le temps qu'il reste
var _queued := MusicRules.NONE
var _queue_left := 0.0
var _players := {}
var _tension_player: AudioStreamPlayer
# Par piste : etat, niveau du fondu, sa cible, sa duree, gain courant et cible, nombre de departs
var _state := {}
var _fade := {}
var _fade_target := {}
var _fade_time := {}
var _gain := {}
var _gain_target := {}
var _starts := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_bus()
	for track: String in TRACKS:
		var player := AudioStreamPlayer.new()
		player.name = track.capitalize()
		player.bus = BUS
		add_child(player)
		_players[track] = player
		_state[track] = State.STOPPED
		_fade[track] = 0.0
		_fade_target[track] = 0.0
		_fade_time[track] = CROSSFADE
		_gain[track] = 0.0
		_gain_target[track] = 0.0
		_starts[track] = 0
	_tension_player = AudioStreamPlayer.new()
	_tension_player.name = "Tension"
	_tension_player.bus = BUS
	add_child(_tension_player)
	_apply_volumes()


# Le bus Music est cree par le code (pas de fichier de bus) et envoie vers Master
static func ensure_bus() -> int:
	var index := AudioServer.get_bus_index(BUS)
	if index == -1:
		# Pas add_bus() : dans un navigateur, Godot 4.3 insere alors le bus avant Master, les deux se
		# renvoient le son et plus rien ne sort (ni musique ni bruitages)
		AudioServer.bus_count += 1
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, BUS)
		AudioServer.set_bus_send(index, &"Master")
	return index


func _process(delta: float) -> void:
	advance(delta)


# Joue la piste d'un ecran ; la meme piste continue sans redemarrer, seul son gain change
func play(track: String, gain_db := 0.0) -> void:
	_queued = MusicRules.NONE
	if track != MusicRules.NONE:
		_gain_target[track] = gain_db
	if track == current:
		return
	_leave(current)
	current = track
	if track == MusicRules.NONE:
		return
	if track == MusicRules.LEVEL and _state[track] == State.PAUSED:
		_set_level_paused(false)
	elif _state[track] == State.STOPPED:
		_start(track, gain_db)
	_fade_to(track, 1.0, CROSSFADE)


# Debut (ou rejeu) d'un niveau : sa musique repart du debut, sans tension
func start_level() -> void:
	_queued = MusicRules.NONE
	tension = 0.0
	_tension_wanted = false
	var track := MusicRules.LEVEL
	if current != track:
		_leave(current)
		current = track
	_stop(track)
	_start(track, _gain_target[track])
	_fade_to(track, 1.0, CROSSFADE)


# Fin du niveau (repere, temps ecoule ou reussite) : fondu vers le silence, puis la musique de
# l'ecran de fin (next) une fois le jingle passe (delay). Quitter l'ecran avant l'annule.
func end_level(next := MusicRules.NONE, delay := 0.0) -> void:
	_tension_wanted = false
	var track := MusicRules.LEVEL
	if current == track:
		current = MusicRules.NONE
	if _state[track] != State.STOPPED:
		_set_level_paused(false)
		_fade_to(track, 0.0, END_FADE)
	_queued = next
	_queue_left = delay
	if next != MusicRules.NONE and delay <= 0.0:
		play(next)


func queued() -> String:
	return _queued


func set_tension(wanted: bool) -> void:
	_tension_wanted = wanted


func is_tension_wanted() -> bool:
	return _tension_wanted


# Gain de la piste courante (le tirage de la roue la baisse)
func set_gain(gain_db: float) -> void:
	if current != MusicRules.NONE:
		_gain_target[current] = gain_db


func stop_all() -> void:
	for track: String in TRACKS:
		_stop(track)
	current = MusicRules.NONE
	tension = 0.0
	_tension_wanted = false
	_queued = MusicRules.NONE


# Avance les fondus de delta secondes
func advance(delta: float) -> void:
	tension = MusicRules.step(tension, _tension_wanted, delta)
	if _queued != MusicRules.NONE:
		_queue_left -= delta
		if _queue_left <= 0.0:
			play(_queued)
	for track: String in TRACKS:
		if _state[track] != State.PLAYING:
			continue
		_fade[track] = move_toward(_fade[track], _fade_target[track], delta / _fade_time[track])
		_gain[track] = move_toward(_gain[track], _gain_target[track], GAIN_SPEED * delta)
		if _fade[track] <= 0.0 and _fade_target[track] <= 0.0:
			_stop(track)
	_apply_volumes()


func player(track: String) -> AudioStreamPlayer:
	return _players[track]


func tension_player() -> AudioStreamPlayer:
	return _tension_player


func is_playing(track: String) -> bool:
	return _state[track] == State.PLAYING


func is_level_paused() -> bool:
	return _state[MusicRules.LEVEL] == State.PAUSED


func fade(track: String) -> float:
	return _fade[track]


func gain_db(track: String) -> float:
	return _gain[track]


func starts(track: String) -> int:
	return _starts[track]


# La piste quittee s'eteint en fondu, sauf le niveau, mis en pause pour reprendre apres la pause
func _leave(track: String) -> void:
	if track == MusicRules.NONE:
		return
	if track == MusicRules.LEVEL:
		_set_level_paused(true)
	else:
		_fade_to(track, 0.0, CROSSFADE)


func _start(track: String, gain_db: float) -> void:
	var stream := _load(MusicRules.path(track))
	var main: AudioStreamPlayer = _players[track]
	main.stream = stream
	_state[track] = State.PLAYING
	_fade[track] = 0.0
	_gain[track] = gain_db
	_starts[track] += 1
	if stream != null:
		main.play()
	if track == MusicRules.LEVEL:
		_tension_player.stream = _load(MusicRules.TENSION_PATH)
		if _tension_player.stream != null:
			_tension_player.play()
	_apply_volumes()


func _stop(track: String) -> void:
	var main: AudioStreamPlayer = _players[track]
	main.stop()
	main.stream_paused = false
	_state[track] = State.STOPPED
	_fade[track] = 0.0
	_fade_target[track] = 0.0
	if track == MusicRules.LEVEL:
		_tension_player.stop()
		_tension_player.stream_paused = false


func _set_level_paused(paused: bool) -> void:
	var track := MusicRules.LEVEL
	if _state[track] == State.STOPPED:
		return
	_state[track] = State.PAUSED if paused else State.PLAYING
	_players[track].stream_paused = paused
	_tension_player.stream_paused = paused


func _fade_to(track: String, target: float, duration: float) -> void:
	_fade_target[track] = target
	_fade_time[track] = duration


func _apply_volumes() -> void:
	for track: String in TRACKS:
		var level: float = _fade[track]
		var db: float = MusicRules.SILENT_DB if level <= 0.0 else _gain[track] + linear_to_db(level)
		_players[track].volume_db = maxf(MusicRules.SILENT_DB, db)
	var level_db: float = _players[MusicRules.LEVEL].volume_db
	_tension_player.volume_db = maxf(MusicRules.SILENT_DB, level_db + MusicRules.tension_db(tension))


# Un fichier absent (la musique de la roue pas encore generee) ne joue rien
func _load(path: String) -> AudioStream:
	if path == "" or not ResourceLoader.exists(path):
		return null
	return load(path)
