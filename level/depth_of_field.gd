class_name DepthOfField
extends Node2D

# Flou de profondeur : une seconde vue (SubViewport) partage le monde du niveau mais ne dessine que
# les objets de son calque (blur_layer) ; son image est posee floue par-dessus le monde, sous
# l'interface. La vue principale ne dessine plus ce qui n'est que flou.
# Le niveau en a deux : le couloir 1 quand le joueur est dans le couloir 2 (BLUR_LAYER, rayon anime),
# et le premier plan (FOREGROUND_LAYER, toujours flou, au-dessus).

const BLUR_SHADER := preload("res://ui/depth_blur.gdshader")
# Au-dessus de tout le monde du niveau (les caches des portes sont a 5)
const Z := 100

# Calque dessine par cette vue
var blur_layer := DepthRules.BLUR_LAYER

var radius := 0.0:
	set(value):
		radius = value
		if _image:
			(_image.material as ShaderMaterial).set_shader_parameter("radius", value)
# Objets flous -> vrai s'ils restent aussi dessines nets
var _items := {}
var _view: SubViewport
var _image: Sprite2D


func _ready() -> void:
	z_index = Z + (1 if blur_layer == DepthRules.FOREGROUND_LAYER else 0)
	z_as_relative = false
	_view = SubViewport.new()
	_view.name = "Vue"
	_view.transparent_bg = true
	_view.disable_3d = true
	_view.world_2d = get_viewport().world_2d
	_view.canvas_cull_mask = blur_layer
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_image = Sprite2D.new()
	_image.name = "Image"
	_image.centered = false
	_image.texture = _view.get_texture()
	var material := ShaderMaterial.new()
	material.shader = BLUR_SHADER
	_image.material = material
	add_child(_image)
	radius = radius
	_refresh_active()
	get_viewport().canvas_cull_mask = DepthRules.main_cull_mask()
	RenderingServer.frame_pre_draw.connect(_follow_main_view)
	_follow_main_view()


# Le masque de la vue principale reste pose : seuls les objets flous d'un niveau en dependent, et le
# niveau suivant peut etre deja la quand celui-ci part
func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_follow_main_view):
		RenderingServer.frame_pre_draw.disconnect(_follow_main_view)


# Met un objet (et tout ce qu'il contient) dans la vue floue, ou le rend a la vue nette.
# also_sharp : il reste aussi dessine net (le cache d'une porte garde la piece sombre cachee).
func set_blurred(item: CanvasItem, blurred: bool, also_sharp := false) -> void:
	if blurred:
		_items[item] = also_sharp
	else:
		_items.erase(item)
	_refresh_active()
	_set_layer_deep(item, DepthRules.layer(blurred, also_sharp, blur_layer))
	if blurred:
		_share_with_ancestors(item)


# Rien de flou (tout le temps passe dans le couloir 1) : la vue s'eteint, sinon elle redessinerait et
# reposerait un ecran vide a chaque image
func is_active() -> bool:
	return not _items.is_empty()


func _refresh_active() -> void:
	if _view == null:
		return
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_active() else SubViewport.UPDATE_DISABLED
	_image.visible = is_active()


func is_blurred(item: CanvasItem) -> bool:
	return _items.has(item)


func _set_layer_deep(node: Node, layer: int) -> void:
	if node is CanvasItem:
		(node as CanvasItem).visibility_layer = layer
	for child in node.get_children():
		if child is CanvasLayer or child == self:
			continue
		_set_layer_deep(child, layer)


# La vue floue ne dessine un objet que si tous ses parents sont aussi dans son calque
func _share_with_ancestors(item: CanvasItem) -> void:
	var parent := item.get_parent()
	while parent is CanvasItem:
		(parent as CanvasItem).visibility_layer |= blur_layer
		parent = parent.get_parent()


# Juste avant le dessin : meme taille et meme camera que la vue principale, image posee sur l'ecran
func _follow_main_view() -> void:
	if not is_inside_tree():
		return
	var main := get_viewport()
	var screen_size := Vector2i(main.get_visible_rect().size)
	if _view.size != screen_size:
		_view.size = screen_size
	_view.canvas_transform = main.canvas_transform
	_image.global_transform = main.canvas_transform.affine_inverse()
