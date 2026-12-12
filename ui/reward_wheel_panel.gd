class_name RewardWheelPanel
extends Control

# Ecran de la roue des recompenses, ouvert par-dessus le menu : solde, bouton Spin, roue qui tourne
# et carte du lot. Les regles sont dans RewardWheel, les pieces et les tenues dans EmployeeProfile.
# Le tour est paye et le lot donne des le clic (quitter pendant la rotation garde le gain), mais
# l'ecran ne revele le lot qu'a l'arret : le solde affiche n'ajoute le remboursement qu'a ce moment.

signal closed
# Pieces ou tenues changees : le jeu sauvegarde et met a jour l'objet du mur
signal changed
signal outfit_worn(id: String)

const SPIN_DURATION := 4.0
const TURNS := 4
# Ecart minimal entre deux cliquetis, pour ne pas saturer les sons au debut de la rotation
const TICK_GAP := 0.035
# Apres un gain, la case gagnee se referme et disparait de la roue
const COLLAPSE_DELAY := 0.9
const COLLAPSE_DURATION := 0.45
const WEAR_LABEL := "Wear it"
const WORN_LABEL := "Wearing it!"
const MYSTERY_TEXT := "Mystery prize!\nSpin to find out."
const SPINNING_TEXT := "Spinning...\nLook busy."
const ALL_CLAIMED_TEXT := "You own every outfit.\nHR is out of ideas."
# Texte de la carte : a droite de l'image, ou sur toute la largeur sans image
const TEXT_LEFT_WITH_ICON := 112.0
const TEXT_RIGHT_MARGIN := 4.0
# Roue estompee sous le tampon ALL CLAIMED
const CLAIMED_WHEEL_TINT := Color(1, 1, 1, 0.3)

var rng := RandomNumberGenerator.new()
var _profile: EmployeeProfile
var _spinning := false
var _tween: Tween
var _collapse_tween: Tween
var _target_angle := 0.0
var _pending: Dictionary = {}
var _last_segment := -1
var _last_tick_ms := -1000
var _won_id := ""

@onready var _wheel: RewardWheelVisual = $Roue
@onready var _balance: Label = $Solde
@onready var spin_button: Button = $Tourner
@onready var _reason: Label = $Raison
@onready var _all_claimed: Label = $Epuise
@onready var _result: Control = $Resultat
@onready var _result_photo: IdPhoto = $Resultat/Photo
@onready var _result_joke: JokePrizeIcon = $Resultat/Blague
@onready var _result_text: Label = $Resultat/Texte
@onready var wear_button: Button = $Resultat/Porter
@onready var back_button: Button = $Retour


func _ready() -> void:
	rng.randomize()
	spin_button.pressed.connect(spin)
	wear_button.pressed.connect(_wear)
	back_button.pressed.connect(_close)


func setup(profile: EmployeeProfile) -> void:
	_profile = profile


func open() -> void:
	_finish_collapse()
	_wheel.segments = RewardWheel.segments(_profile.owned())
	_show_mystery(MYSTERY_TEXT)
	if not RewardWheel.has_outfits_left(_profile.owned()):
		_result_joke.visible = false
		_result_text.text = ALL_CLAIMED_TEXT
	_fit_text()
	_refresh()
	_focus_main()


func is_spinning() -> bool:
	return _spinning


# Solde a montrer : pendant la rotation, le remboursement d'une case blague n'est pas encore compte
func displayed_coins() -> int:
	if _spinning:
		return _profile.coins() - int(_pending["segment"]["refund"])
	return _profile.coins()


func _refresh() -> void:
	_balance.text = RewardWheel.balance_line(displayed_coins())
	var can_spin := RewardWheel.can_spin(_profile.coins(), _profile.owned())
	spin_button.disabled = _spinning or not can_spin
	_reason.text = RewardWheel.blocked_reason(displayed_coins(), _profile.owned())
	back_button.disabled = _spinning
	var claimed := not _spinning and not RewardWheel.has_outfits_left(_profile.owned())
	_all_claimed.visible = claimed
	_wheel.modulate = CLAIMED_WHEEL_TINT if claimed else Color.WHITE


func _focus_main() -> void:
	_focus_later(spin_button if not spin_button.disabled else back_button)


# Le focus est donne a l'image suivante, sauf si la roue s'est mise a tourner entre-temps
func _focus_later(button: Button) -> void:
	_grab_if_idle.call_deferred(button)


func _grab_if_idle(button: Button) -> void:
	if not _spinning and button.is_visible_in_tree():
		button.grab_focus()


# Carte du lot avant de connaitre le resultat : un paquet cadeau avec un point d'interrogation
func _show_mystery(text: String) -> void:
	_result_photo.visible = false
	wear_button.visible = false
	_result_joke.visible = true
	_result_joke.prize = "mystery"
	_result_text.text = text
	_fit_text()


# Sans image a gauche, le texte de la carte prend toute sa largeur et reste centre
func _fit_text() -> void:
	var with_icon := _result_photo.visible or _result_joke.visible
	_result_text.position.x = TEXT_LEFT_WITH_ICON if with_icon else 0.0
	_result_text.size.x = _result.size.x - _result_text.position.x - TEXT_RIGHT_MARGIN


# Lance la roue : renvoie le resultat (vide si on ne peut pas tourner)
func spin() -> Dictionary:
	if _spinning or not RewardWheel.can_spin(_profile.coins(), _profile.owned()):
		return {}
	_finish_collapse()
	# La roue montre les cases d'avant le tour, celles du tirage
	_wheel.segments = RewardWheel.segments(_profile.owned())
	_wheel.angle = fposmod(_wheel.angle, TAU)
	var result := _profile.spin(rng)
	_pending = result
	_spinning = true
	_show_mystery(SPINNING_TEXT)
	changed.emit()
	_refresh()
	# Rien n'a le focus pendant la rotation : les boutons sont grises
	get_viewport().gui_release_focus()
	_target_angle = RewardWheel.target_angle(result["index"], result["count"], _wheel.angle, TURNS, rng.randf_range(-1.0, 1.0))
	_last_segment = RewardWheel.segment_at(_wheel.angle, result["count"])
	_tween = create_tween()
	_tween.tween_property(_wheel, "angle", _target_angle, SPIN_DURATION).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_show_result)
	return result


# Arrete la rotation sur son resultat tout de suite (tests)
func skip_spin() -> void:
	if not _spinning:
		return
	_tween.kill()
	_wheel.angle = _target_angle
	_show_result()


func _process(_delta: float) -> void:
	if not _spinning:
		return
	var segment := RewardWheel.segment_at(_wheel.angle, _pending["count"])
	if segment != _last_segment:
		_last_segment = segment
		_wheel.kick()
		var now := Time.get_ticks_msec()
		if now - _last_tick_ms >= TICK_GAP * 1000.0:
			_last_tick_ms = now
			Sfx.play(SoundBank.WHEEL_TICK, 0.05)


func _show_result() -> void:
	_spinning = false
	var segment: Dictionary = _pending["segment"]
	var outfit: bool = segment["kind"] == RewardWheel.OUTFIT
	_result_text.text = RewardWheel.result_line(segment)
	_result_photo.visible = outfit
	_result_joke.visible = not outfit
	wear_button.visible = outfit
	if outfit:
		_won_id = segment["id"]
		_result_photo.icon_id = _won_id
		wear_button.disabled = false
		wear_button.text = WEAR_LABEL
		Sfx.play(SoundBank.WHEEL_WIN)
		_start_collapse(_pending["index"])
	else:
		_result_joke.prize = segment["id"]
		Sfx.play(SoundBank.WHEEL_JOKE)
	_fit_text()
	UiFx.pop_in(_result)
	# Le remboursement d'une blague apparait maintenant sur le solde (et sur le mur)
	changed.emit()
	_refresh()
	if outfit:
		_focus_later(wear_button)
	else:
		_focus_main()


# La case gagnee se referme sous l'aiguille, puis la roue garde seulement les lots restants
func _start_collapse(index: int) -> void:
	_collapse_tween = create_tween()
	_collapse_tween.tween_interval(COLLAPSE_DELAY)
	_collapse_tween.tween_callback(_wheel.start_collapse.bind(index))
	_collapse_tween.tween_property(_wheel, "collapse", 0.0, COLLAPSE_DURATION).set_trans(Tween.TRANS_SINE)
	_collapse_tween.tween_callback(_finish_collapse)


func _finish_collapse() -> void:
	if _collapse_tween != null and _collapse_tween.is_valid():
		_collapse_tween.kill()
	_collapse_tween = null
	_wheel.finish_collapse(RewardWheel.segments(_profile.owned()))


func _wear() -> void:
	if _won_id == "":
		return
	outfit_worn.emit(_won_id)
	wear_button.disabled = true
	wear_button.text = WORN_LABEL
	_focus_main()


func _close() -> void:
	if not _spinning:
		closed.emit()
