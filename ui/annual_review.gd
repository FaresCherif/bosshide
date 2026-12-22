class_name AnnualReview
extends Control

# Ecran du bilan annuel, apres le dernier niveau (affichage et boutons seulement) : un diplome
# « Employee of the Year » accroche au mur, avec la photo du badge, le total de la partie et
# le meilleur total. Le jeu calcule les scores et ecoute les deux signaux.

signal replay_requested
signal selector_requested

const SEAL_ANGLE := -0.2
# Le sceau tombe une fois le diplome apparu
const SEAL_DELAY := 0.5
const RECORD_COLOR := Color(0.12, 0.5, 0.28, 1)

var _seal_tween: Tween

@onready var _diploma: AnnualDiploma = $Diplome
@onready var _total: Label = $Diplome/Total
@onready var _record: Label = $Diplome/Record
@onready var _photo: IdPhoto = $Diplome/Photo
@onready var _seal: Label = $Diplome/Sceau
@onready var _replay_button: Button = $Boutons/Rejouer
@onready var _selector_button: Button = $Boutons/Selection


func _ready() -> void:
	# Les textes viennent de LevelResult ; ceux de la scene ne servent que d'apercu dans l'editeur
	$Diplome/Titre.text = LevelResult.ANNUAL_TITLE
	$Diplome/SousTitre.text = LevelResult.ANNUAL_SUBTITLE
	$Diplome/Mention.text = LevelResult.ANNUAL_MENTION
	$Diplome/Recompense.text = LevelResult.ANNUAL_REWARD
	_seal.text = LevelResult.ANNUAL_SEAL
	_replay_button.pressed.connect(replay_requested.emit)
	_selector_button.pressed.connect(selector_requested.emit)


func show_review(total: int, best: int, is_new: bool, icon_id: String) -> void:
	_total.text = LevelResult.annual_total_line(total)
	_record.text = LevelResult.best_total_line(best, is_new)
	if is_new:
		_record.add_theme_color_override("font_color", RECORD_COLOR)
	else:
		_record.remove_theme_color_override("font_color")
	_photo.icon_id = icon_id
	Sfx.play(SoundBank.SUCCESS)
	UiFx.pop_in(_diploma)
	_seal.modulate.a = 0.0
	if _seal_tween:
		_seal_tween.kill()
	_seal_tween = create_tween()
	_seal_tween.tween_interval(SEAL_DELAY)
	_seal_tween.tween_callback(func() -> void: UiFx.stamp(_seal, SEAL_ANGLE))
	_replay_button.call_deferred("grab_focus")
