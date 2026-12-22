@tool
class_name GlowButton
extends Button

# Bouton qui se signale comme interactif : halo jaune qui pulse doucement au repos
# et s'allume au survol, curseur en main (affichage seulement). Le halo est dessine une fois dans son
# propre noeud et ne change que de transparence : redessiner le bouton a chaque image faisait ramer
# la version Web.

const IDLE_MIN := 0.15
const IDLE_MAX := 0.45
const PULSE_SPEED := 2.2
const GLOW_COLOR := Color(1, 0.85, 0.2)
const GLOW_MARGIN := 5.0

var halo := Control.new()


static func glow_alpha(time: float, hovered: bool) -> float:
	if hovered:
		return 1.0
	return IDLE_MIN + (IDLE_MAX - IDLE_MIN) * (0.5 + 0.5 * sin(time * PULSE_SPEED))


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.set_anchors_preset(Control.PRESET_FULL_RECT)
	halo.draw.connect(_draw_halo)
	halo.resized.connect(halo.queue_redraw)
	# Noeud interne : absent de get_children(), au-dessus de l'objet et sous ses autres enfants
	add_child(halo, false, Node.INTERNAL_MODE_FRONT)


func _notification(what: int) -> void:
	# Jamais entre dans l'arbre : le halo n'a pas de parent pour le liberer
	if what == NOTIFICATION_PREDELETE and is_instance_valid(halo) and halo.get_parent() == null:
		halo.free()


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	halo.visible = not disabled
	halo.modulate.a = glow_alpha(Time.get_ticks_msec() / 1000.0, is_hovered())


func _draw_halo() -> void:
	halo.draw_rect(Rect2(Vector2.ZERO, halo.size).grow(GLOW_MARGIN), GLOW_COLOR, false, 4.0)
