class_name RewardWheelPanel
extends Control

# Ecran de la roue des recompenses, ouvert par-dessus le menu : solde, bouton Spin, grande roue facon
# jeu tele dont seule la moitie haute se voit (le nom de la case sous l'aiguille au-dessus), et carte
# du lot par-dessus a l'arret. Les regles sont dans RewardWheel et Rarity, les pieces et les tenues
# dans EmployeeProfile.
# Le tour est paye et le lot donne des le clic (quitter le jeu pendant la rotation garde le gain), mais
# l'ecran ne revele le lot qu'a l'arret : le solde, la ligne sous Spin et la roue affichent l'etat
# d'avant le tour jusque-la. Au clic, un faisceau de projecteur tombe sur la roue dans le noir ; a
# l'arret vient la revelation (carte, confettis et son selon la rarete), puis la lumiere revient, la
# case d'une tenue gagnee se grise et on peut rejouer.

signal closed
# Pieces ou tenues changees : le jeu sauvegarde et met a jour l'objet du mur
signal changed
signal outfit_worn(id: String)
# Debut du tirage (true) et fin de la revelation (false) : le jeu baisse la musique de la roue entre les deux
signal busy_changed(busy: bool)

const SPIN_DURATION := 4.0
const TURNS := 4
# Ecart minimal entre deux cliquetis, pour ne pas saturer les sons au debut de la rotation
const TICK_GAP := 0.035
const WEAR_LABEL := "Wear it"
const WORN_LABEL := "Wearing it!"
const MYSTERY_TEXT := "Mystery prize! Spin to find out."
const SPINNING_TEXT := "Spinning... Look busy."
const ALL_CLAIMED_TEXT := "You own every outfit. HR is out of ideas."
# Nom de la case sous l'aiguille, et sa marque quand la tenue est deja gagnee
const OWNED_SUFFIX := " (owned)"
const POINTER_JOKE_COLOR := Color(0.62, 0.55, 0.45, 1)
const STATUS_COLOR := Color(0.8, 0.82, 0.88, 1)
# Couleur des textes au-dessus du fond sombre
const STATUS_DARK_COLOR := Color(1, 0.9, 0.6, 1)
const DARKEN_DURATION := 0.35
const RAYS_FADE := 0.3
# Faisceau du projecteur : son sommet au-dessus de l'ecran, sa marge autour de la roue
const BEAM_APEX_Y := -90.0
const BEAM_MARGIN := 6.0
# L'estrade, devant la roue, s'assombrit avec la piece
const PODIUM_DARK := Color(0.4, 0.4, 0.46, 1)
# Hauteur du carillon d'une tenue Rare
const RARE_PITCH := 1.26
# Texte de la carte : a droite de l'image, ou sur toute la largeur sans image
const TEXT_LEFT_WITH_ICON := 118.0
const TEXT_RIGHT_MARGIN := 4.0
# Roue assombrie sous le tampon ALL CLAIMED (opaque : une roue transparente laisserait voir sa tranche)
const CLAIMED_WHEEL_TINT := Color(0.45, 0.46, 0.52, 1)
# Pendant la rotation, le nom sous l'aiguille ne s'affiche que si les cases passent moins vite que
# ca (secondes entre deux cases) : au debut, trop rapide, il montre POINTER_FAST_TEXT au lieu de clignoter
const NAME_MIN_GAP := 0.12
const POINTER_FAST_TEXT := "..."

var rng := RandomNumberGenerator.new()
var _profile: EmployeeProfile
var _spinning := false
var _revealing := false
var _tween: Tween
var _reveal_tween: Tween
var _shade_tween: Tween
var _warmed_up := false
var _target_angle := 0.0
var _pending: Dictionary = {}
var _last_segment := -1
var _last_tick_ms := -1000
var _won_id := ""
var _placed := false
var _last_change_ms := 0

@onready var _wheel: RewardWheelVisual = $Roue
@onready var _pointer_name: Label = $Pointe
@onready var _balance: Label = $Solde
@onready var _balance_label: Label = $Libelle
@onready var spin_button: Button = $Tourner
@onready var _reason: Label = $Raison
@onready var _all_claimed: Label = $Epuise
@onready var _status: Label = $Statut
@onready var _shade: ColorRect = $Obscurite
@onready var _podium: Control = $Estrade
@onready var _rays: PrizeRays = $CadreRayons/Rayons
@onready var _confetti: PrizeConfetti = $Confettis
@onready var _legendary_stamp: Label = $TamponLegendaire
@onready var _result: Control = $Resultat
@onready var _result_tier: Label = $Resultat/Rarete
@onready var _result_photo: OutfitPortrait = $Resultat/Photo
@onready var _result_joke: JokePrizeIcon = $Resultat/Blague
@onready var _result_text: Label = $Resultat/Texte
@onready var wear_button: Button = $Resultat/Porter
@onready var back_button: Button = $Retour


func _ready() -> void:
	rng.randomize()
	# Le prix et les textes viennent des regles ; ceux de la scene ne servent que d'apercu dans l'editeur
	$Titre.text = RewardWheel.TITLE
	spin_button.text = RewardWheel.SPIN_LABEL
	_legendary_stamp.text = Rarity.STAMP_TEXT
	spin_button.pressed.connect(spin)
	wear_button.pressed.connect(_wear)
	back_button.pressed.connect(_close)
	_link_focus()


func setup(profile: EmployeeProfile) -> void:
	_profile = profile


func open() -> void:
	_wheel.segments = RewardWheel.segments(_profile.owned())
	# La premiere fois, l'aiguille tombe au milieu de la premiere case ; ensuite la roue reste ou elle s'est arretee
	if not _placed:
		_placed = true
		_wheel.angle = -TAU / maxi(_wheel.segments.size(), 1) / 2.0
	_clear_prize()
	_set_dark(false, true)
	_aim_spotlight()
	_refresh()
	_show_pointer_name()
	_focus_main()
	_warm_up_spotlight()


# La carte graphique prepare l'effet du projecteur la premiere fois qu'il est dessine (pres d'une
# demi-seconde), et Godot ne dessine pas un voile transparent : sans cela le premier tirage se figeait.
# Un pixel dessine avec le meme effet pendant deux images suffit, des l'ouverture.
func _warm_up_spotlight() -> void:
	if _warmed_up or not is_inside_tree():
		return
	_warmed_up = true
	var pixel := ColorRect.new()
	pixel.name = "Prechauffe"
	pixel.material = _shade.material
	pixel.color = _shade.color
	pixel.size = Vector2.ONE
	pixel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pixel, false, Node.INTERNAL_MODE_BACK)
	await get_tree().process_frame
	await get_tree().process_frame
	pixel.queue_free()


func is_spinning() -> bool:
	return _spinning


# Rotation ou revelation du lot en cours : pas de retour ni de nouveau tour
func is_busy() -> bool:
	return _spinning or _revealing


# Son du gain selon la rarete (une blague n'a pas de rarete) : [id, hauteur]
static func win_sound(tier: String) -> Array:
	match tier:
		Rarity.COMMON:
			return [SoundBank.WHEEL_WIN, 1.0]
		Rarity.RARE:
			return [SoundBank.WHEEL_WIN, RARE_PITCH]
		Rarity.EPIC:
			return [SoundBank.WHEEL_EPIC, 1.0]
		Rarity.LEGENDARY:
			return [SoundBank.WHEEL_LEGENDARY, 1.0]
	return [SoundBank.WHEEL_JOKE, 1.0]


# Solde a montrer : pendant la rotation, le remboursement d'une case blague n'est pas encore compte
func displayed_coins() -> int:
	if _spinning:
		return _profile.coins() - int(_pending["segment"]["refund"])
	return _profile.coins()


# Tenues possedees a montrer : pendant la rotation, la tenue tiree n'est pas encore comptee
func displayed_owned() -> Array:
	var owned := _profile.owned()
	if _spinning and _pending["segment"]["kind"] == RewardWheel.OUTFIT:
		owned = owned.filter(func(id): return id != _pending["segment"]["id"])
	return owned


func _refresh() -> void:
	_balance.text = RewardWheel.balance_line(displayed_coins())
	var can_spin := RewardWheel.can_spin(_profile.coins(), _profile.owned())
	spin_button.disabled = is_busy() or not can_spin
	_reason.text = RewardWheel.blocked_reason(displayed_coins(), displayed_owned())
	back_button.disabled = is_busy()
	var claimed := not is_busy() and not RewardWheel.has_outfits_left(_profile.owned())
	# La carte du dernier lot reste par-dessus la roue : le tampon ALL CLAIMED attend le prochain passage
	_all_claimed.visible = claimed and not _result.visible
	_wheel.modulate = CLAIMED_WHEEL_TINT if claimed and not _result.visible else Color.WHITE
	_pointer_name.modulate = _wheel.modulate
	_link_focus()
	if _spinning:
		_status.text = SPINNING_TEXT
	elif _revealing:
		_status.text = ""
	elif not RewardWheel.has_outfits_left(_profile.owned()):
		_status.text = ALL_CLAIMED_TEXT
	else:
		_status.text = MYSTERY_TEXT


# Nom de la case sous l'aiguille, a la couleur de sa rarete
func _show_pointer_name() -> void:
	var index := _wheel.segment_under_pointer()
	if index < 0:
		_pointer_name.text = ""
		return
	var segment: Dictionary = _wheel.segments[index]
	_pointer_name.text = segment["name"] + (OWNED_SUFFIX if segment.get("owned", false) else "")
	var tier: String = segment.get("rarity", "")
	_pointer_name.add_theme_color_override("font_color", Rarity.color(tier) if tier != "" else POINTER_JOKE_COLOR)


# Le focus reste entre les boutons actifs de la roue : jamais sur le menu cache derriere ni sur
# un bouton grise
func _link_focus() -> void:
	var buttons: Array[Button] = []
	for button: Button in [spin_button, back_button, wear_button]:
		if button.visible and not button.disabled:
			buttons.append(button)
	for i in buttons.size():
		var button := buttons[i]
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			button.set_focus_neighbor(side, button.get_path())
		button.focus_next = buttons[(i + 1) % buttons.size()].get_path()
		button.focus_previous = buttons[(i - 1 + buttons.size()) % buttons.size()].get_path()
	var spin := buttons.has(spin_button)
	var back := buttons.has(back_button)
	if spin and back:
		spin_button.focus_neighbor_right = back_button.get_path()
		spin_button.focus_neighbor_left = back_button.get_path()
		back_button.focus_neighbor_left = spin_button.get_path()
	if buttons.has(wear_button):
		for above: Button in [spin_button, back_button]:
			if buttons.has(above):
				above.focus_neighbor_bottom = wear_button.get_path()
		wear_button.focus_neighbor_top = (spin_button if spin else back_button).get_path() if spin or back else wear_button.get_path()
		if back:
			wear_button.focus_neighbor_right = back_button.get_path()
		if spin:
			wear_button.focus_neighbor_left = spin_button.get_path()


# Pendant la rotation, le nom n'est lisible que si les cases passent assez lentement
static func shows_name(gap: float) -> bool:
	return gap >= NAME_MIN_GAP


func _focus_main() -> void:
	_focus_later(spin_button if not spin_button.disabled else back_button)


# Le focus est donne a l'image suivante, sauf si la roue s'est mise a tourner entre-temps
func _focus_later(button: Button) -> void:
	_grab_if_idle.call_deferred(button)


func _grab_if_idle(button: Button) -> void:
	if not is_busy() and button.is_visible_in_tree():
		button.grab_focus()


# Plus de carte du lot ni d'effets : la roue est libre
func _clear_prize() -> void:
	_result.visible = false
	wear_button.visible = false
	_link_focus()
	_legendary_stamp.visible = false
	_rays.visible = false
	_confetti.stop()


# Noir avec un faisceau de projecteur sur la roue ; now l'applique sans transition
func _set_dark(dark: bool, now := false) -> void:
	if _shade_tween != null and _shade_tween.is_valid():
		_shade_tween.kill()
	var alpha := 1.0 if dark else 0.0
	# Le solde est dans le noir ; la ligne d'etat reste dans le faisceau clair, elle garde sa couleur
	_balance_label.add_theme_color_override("font_color", STATUS_DARK_COLOR if dark else STATUS_COLOR)
	var podium := PODIUM_DARK if dark else Color.WHITE
	if now:
		_shade.modulate.a = alpha
		_podium.modulate = podium
		return
	_shade_tween = create_tween().set_parallel()
	_shade_tween.tween_property(_shade, "modulate:a", alpha, DARKEN_DURATION)
	_shade_tween.tween_property(_podium, "modulate", podium, DARKEN_DURATION)


# Faisceau qui epouse une roue dont la face est centree en face, le dos en back, de demi-axes radii
# (marge comprise) : un cone depuis un sommet a apex_y au-dessus du dos, tangent a l'ellipse du dos
# (spread, demi-largeur par pixel de hauteur ; tangent_y, hauteur des points de contact), puis la
# silhouette de la roue elle-meme
static func beam(face: Vector2, back: Vector2, radii: Vector2, apex_y: float) -> Dictionary:
	var drop := maxf(back.y - apex_y, radii.y + 1.0)
	return {
		"apex": Vector2(back.x, apex_y),
		"spread": radii.x / sqrt(drop * drop - radii.y * radii.y),
		"tangent_y": back.y - radii.y * radii.y / drop,
		"face_center": face,
		"back_center": back,
		"radii": radii,
	}


# Le faisceau tombe d'au-dessus de l'ecran et ne couvre que la roue
func _aim_spotlight() -> void:
	var material := _shade.material as ShaderMaterial
	if material == null:
		return
	var offset := _wheel.position - _shade.position
	var radii := _wheel.outer_radii() + Vector2.ONE * BEAM_MARGIN
	var shape := beam(offset + _wheel.wheel_center(), offset + _wheel.back_center(), radii, BEAM_APEX_Y)
	for key: String in shape:
		material.set_shader_parameter(key, shape[key])


# Sans image a gauche, le texte de la carte prend toute sa largeur et reste centre
func _fit_text() -> void:
	var with_icon := _result_photo.visible or _result_joke.visible
	_result_text.position.x = TEXT_LEFT_WITH_ICON if with_icon else 0.0
	_result_text.size.x = _result.size.x - _result_text.position.x - TEXT_RIGHT_MARGIN


# Lance la roue : renvoie le resultat (vide si on ne peut pas tourner)
func spin() -> Dictionary:
	if is_busy() or not RewardWheel.can_spin(_profile.coins(), _profile.owned()):
		return {}
	# La roue montre les cases d'avant le tour, celles du tirage
	_wheel.segments = RewardWheel.segments(_profile.owned())
	_wheel.angle = fposmod(_wheel.angle, TAU)
	var result := _profile.spin(rng)
	_pending = result
	_spinning = true
	_wheel.spinning = true
	_clear_prize()
	_set_dark(true)
	_aim_spotlight()
	Sfx.play(SoundBank.WHEEL_DRUMROLL)
	busy_changed.emit(true)
	changed.emit()
	_refresh()
	# Rien n'a le focus pendant la rotation : les boutons sont grises
	get_viewport().gui_release_focus()
	_target_angle = RewardWheel.target_angle(result["index"], result["count"], _wheel.angle, TURNS, rng.randf_range(-1.0, 1.0))
	_last_segment = RewardWheel.segment_at(_wheel.angle, result["count"])
	_last_change_ms = Time.get_ticks_msec()
	_tween = create_tween()
	_tween.tween_property(_wheel, "angle", _target_angle, SPIN_DURATION).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_show_result)
	return result


# Arrete la rotation et la revelation tout de suite (tests)
func skip_spin() -> void:
	skip_rotation()
	skip_reveal()


# Arrete la rotation sur son resultat : la revelation commence (tests)
func skip_rotation() -> void:
	if not _spinning:
		return
	_tween.kill()
	_wheel.angle = _target_angle
	_show_result()


# Termine la revelation tout de suite (tests)
func skip_reveal() -> void:
	if not _revealing:
		return
	_reveal_tween.kill()
	_end_reveal()


func _process(_delta: float) -> void:
	if not _spinning:
		return
	var segment := RewardWheel.segment_at(_wheel.angle, _pending["count"])
	if segment != _last_segment:
		_last_segment = segment
		_wheel.kick()
		var now := Time.get_ticks_msec()
		if shows_name((now - _last_change_ms) / 1000.0):
			_show_pointer_name()
		else:
			_pointer_name.text = POINTER_FAST_TEXT
			_pointer_name.add_theme_color_override("font_color", POINTER_JOKE_COLOR)
		_last_change_ms = now
		if now - _last_tick_ms >= TICK_GAP * 1000.0:
			_last_tick_ms = now
			Sfx.play(SoundBank.WHEEL_TICK, 0.05)


func _show_result() -> void:
	_spinning = false
	_revealing = true
	_wheel.spinning = false
	_show_pointer_name()
	var segment: Dictionary = _pending["segment"]
	var outfit: bool = segment["kind"] == RewardWheel.OUTFIT
	var tier: String = segment.get("rarity", "")
	var effect := Rarity.effect_for(tier)
	_result_text.text = RewardWheel.result_line(segment)
	_result_photo.visible = outfit
	_result_joke.visible = not outfit
	_result_tier.visible = tier != ""
	_result_tier.text = Rarity.label(tier)
	_result_tier.add_theme_color_override("font_color", Rarity.color(tier))
	if outfit:
		_won_id = segment["id"]
		_result_photo.icon_id = _won_id
		_result_photo.backdrop = Color(Rarity.color(tier), 0.35)
		wear_button.text = WEAR_LABEL
		wear_button.disabled = false
	else:
		_result_joke.prize = segment["id"]
	# Wear it n'apparait qu'a la fin de la revelation
	wear_button.visible = false
	var sound := win_sound(tier)
	Sfx.play(sound[0], 0.0, sound[1])
	_fit_text()
	_result.visible = true
	UiFx.pop_in(_result)
	_play_effects(effect, tier)
	# Le remboursement d'une blague apparait maintenant sur le solde (et sur le mur)
	changed.emit()
	_refresh()
	_reveal_tween = create_tween()
	_reveal_tween.tween_interval(effect["duration"])
	_reveal_tween.tween_callback(_end_reveal)


# Confettis sur toute la feuille ; pour une Legendary, soleil de rayons derriere la roue et tampon
func _play_effects(effect: Dictionary, tier: String) -> void:
	var sheet: Control = $Fiche
	_confetti.play(tier, rng, Rect2(sheet.position - _confetti.position, sheet.size))
	_rays.visible = effect["rays"]
	if effect["rays"]:
		_rays.modulate.a = 0.0
		create_tween().tween_property(_rays, "modulate:a", 1.0, RAYS_FADE)
	_legendary_stamp.visible = effect["stamp"]
	if effect["stamp"]:
		_legendary_stamp.modulate = Color.WHITE
		UiFx.stamp(_legendary_stamp, -0.18)


# Fin de la revelation : la lumiere revient, la case gagnee se grise et on peut rejouer
func _end_reveal() -> void:
	_revealing = false
	busy_changed.emit(false)
	_set_dark(false)
	for shown: CanvasItem in [_rays, _legendary_stamp]:
		if shown.visible:
			var fade := create_tween()
			fade.tween_property(shown, "modulate:a", 0.0, RAYS_FADE)
			fade.tween_callback(shown.hide)
	_wheel.segments = RewardWheel.segments(_profile.owned())
	_show_pointer_name()
	var outfit: bool = _pending["segment"]["kind"] == RewardWheel.OUTFIT
	wear_button.visible = outfit
	if outfit:
		UiFx.pop_in(wear_button)
	_refresh()
	if outfit:
		_focus_later(wear_button)
	else:
		_focus_main()


func _wear() -> void:
	if _won_id == "":
		return
	outfit_worn.emit(_won_id)
	wear_button.disabled = true
	wear_button.text = WORN_LABEL
	_link_focus()
	_focus_main()


func _close() -> void:
	if not is_busy():
		closed.emit()
