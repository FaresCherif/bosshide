extends Node

# Autoload Sfx : joue les bruitages (SoundBank) sur quelques lecteurs, pour que plusieurs sons
# se superposent. Les sons du niveau sont declenches par ses noeuds : un niveau fige (pause, fin)
# n'en declenche plus.

const VOICES := 10
# Derniers sons joues, pour les tests
const HISTORY := 64

var played: Array[String] = []
var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


# Un son inconnu est ignore ; pitch_jitter fait varier un peu la hauteur (les pas), pitch la fixe
func play(id: String, pitch_jitter := 0.0, pitch := 1.0) -> void:
	var stream := _stream(id)
	if stream == null:
		return
	played.append(id)
	if played.size() > HISTORY:
		played.pop_front()
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = stream
	player.pitch_scale = pitch + randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func _stream(id: String) -> AudioStream:
	if not SoundBank.has(id):
		return null
	if not _streams.has(id):
		_streams[id] = load(SoundBank.path(id))
	return _streams[id]
