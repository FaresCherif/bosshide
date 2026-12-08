extends Area2D

# Collegue qui interpelle le joueur : il attend, puis salue pendant sa question (affichage seulement).
# Tete marque le haut de son crane, ou le niveau accroche la bulle de dialogue.

var _idle: Texture2D = load(ManagerLook.COLLEAGUE_IDLE)
var _ask: Texture2D = load(ManagerLook.COLLEAGUE_ASK)

const SHADOW_WIDTH := 44.0


func _ready() -> void:
	ContactShadow.attach($Visuel, Vector2.ZERO, SHADOW_WIDTH)


# Appele par le niveau pendant la question
func set_asking(asking: bool) -> void:
	$Visuel.texture = _ask if asking else _idle
