extends GutTest

const DOOR_SCENE_PATH := "res://level/door.tscn"


func _load_door() -> Node:
	var scene: PackedScene = load(DOOR_SCENE_PATH)
	return scene.instantiate()


func test_la_porte_s_instancie() -> void:
	var door: Node = autofree(_load_door())
	assert_true(door is StaticBody2D, "La porte doit bloquer le joueur")
	assert_true(door.get_node("Zone") is Area2D, "La porte doit detecter le joueur proche")


func test_la_porte_bloque_au_depart() -> void:
	var door: Node = add_child_autofree(_load_door())
	assert_true(door.visible, "La porte doit etre visible au depart")
	assert_false(door.get_node("CollisionShape2D").disabled, "La porte doit bloquer au depart")


func test_la_zone_depasse_la_porte() -> void:
	var door: Node = autofree(_load_door())
	var body_width: float = door.get_node("CollisionShape2D").shape.size.x
	var zone_width: float = door.get_node("Zone/CollisionShape2D").shape.size.x
	assert_gt(zone_width, body_width, "La zone doit toucher le joueur colle a la porte")


func test_ouvrir_dessine_la_porte_ouverte_et_la_rend_traversable() -> void:
	var door: Node = add_child_autofree(_load_door())
	door.open()
	await wait_physics_frames(2)
	assert_true(door.visible, "La porte ouverte doit rester dessinee")
	assert_true(door.get_node("Visuel").open, "La porte doit etre dessinee ouverte")
	assert_true(door.get_node("CollisionShape2D").disabled, "La porte ouverte ne doit plus bloquer")


const KEYPAD_DOOR_SCENE_PATH := "res://level/keypad_door.tscn"


func test_la_porte_a_cle_est_en_bois_et_fermee() -> void:
	var visual: DoorVisual = autofree(_load_door()).get_node("Visuel")
	assert_eq(visual.style, DoorVisual.Style.KEY, "La porte a cle doit avoir une serrure")
	assert_false(visual.open, "La porte doit etre fermee au depart")


func test_la_porte_a_digicode_a_son_boitier() -> void:
	var door: Node = autofree(load(KEYPAD_DOOR_SCENE_PATH).instantiate())
	assert_true(door is StaticBody2D, "La porte a digicode doit bloquer le joueur")
	assert_true(door.get_node("Zone") is Area2D, "La porte a digicode doit detecter le joueur proche")
	assert_eq(door.get_node("Visuel").style, DoorVisual.Style.KEYPAD, "La porte a digicode doit avoir un clavier")
	assert_eq(door.get_script(), autofree(_load_door()).get_script(), "Les deux portes partagent le meme script")


func test_le_voyant_passe_au_vert_a_l_ouverture() -> void:
	var closed := DoorVisual.led_color(false)
	var open := DoorVisual.led_color(true)
	assert_gt(closed.r, closed.g, "Porte fermee : voyant rouge")
	assert_gt(open.g, open.r, "Porte ouverte : voyant vert")


# Ouverte, la porte ne doit pas peindre un trou noir : on voit le decor a travers l'encadrement
func test_la_porte_ouverte_laisse_voir_le_decor() -> void:
	var frame := Rect2(0, 0, DoorVisual.DOOR_WIDTH, 132)
	var center := frame.get_center()
	for rect: Rect2 in DoorVisual.frame_rects(frame, true):
		assert_false(rect.has_point(center), "L'ouverture ne doit pas etre peinte")
	var closed: Array[Rect2] = DoorVisual.frame_rects(frame, false)
	assert_true(closed.any(func(rect: Rect2) -> bool: return rect.has_point(center)), "Fermee, la porte remplit son cadre")


const BUILDING_WALL_COLOR := Color(0.52, 0.52, 0.54)
const FLOOR_TOP := 32.0
const SCREEN_TOP := -900.0
# Le cache descend juste assez dans le sol pour couvrir l'ombre des chaussures des managers
const SHOE_SHADOW := 4.0


func _both_doors() -> Array:
	return [_load_door(), load(KEYPAD_DOOR_SCENE_PATH).instantiate()]


func test_la_porte_est_prise_dans_un_mur() -> void:
	for door: Node in _both_doors():
		autofree(door)
		var wall: ColorRect = door.get_node("Cloison")
		var visual: Control = door.get_node("Visuel")
		assert_eq(wall.color, BUILDING_WALL_COLOR, "%s : le mur au-dessus de la porte est en beton" % door.name)
		assert_eq(wall.position.y, SCREEN_TOP, "%s : le mur monte jusqu'en haut de l'ecran" % door.name)
		assert_eq(wall.get_rect().end.y, visual.position.y, "%s : le mur s'arrete sur la porte" % door.name)
		assert_eq(wall.get_rect().end.x, visual.get_rect().end.x, "%s : le mur a la largeur de l'encadrement" % door.name)
		assert_eq(wall.size.x, DoorVisual.DOOR_WIDTH, "%s : le mur a la largeur de l'encadrement" % door.name)


func test_fermee_la_porte_cache_la_piece_derriere() -> void:
	for door: Node in _both_doors():
		add_child_autofree(door)
		var cover: ColorRect = door.get_node("Cache")
		var visual: Control = door.get_node("Visuel")
		assert_true(cover.visible, "%s : la piece derriere est cachee au depart" % door.name)
		assert_eq(cover.color.a, 1.0, "%s : on ne voit rien a travers" % door.name)
		assert_lt(cover.color.v, 0.1, "%s : la piece est dans le noir" % door.name)
		assert_gt(cover.z_index, 0, "%s : le cache passe devant les managers et le decor" % door.name)
		assert_eq(cover.position.x, visual.get_rect().end.x, "%s : le cache commence juste apres la porte" % door.name)
		assert_eq(cover.position.y, SCREEN_TOP, "%s : le cache monte jusqu'en haut de l'ecran" % door.name)
		assert_eq(cover.get_rect().end.y, FLOOR_TOP + SHOE_SHADOW, "%s : le sol reste visible, l'ombre des chaussures est cachee" % door.name)


func test_le_cache_va_jusqu_ou_le_niveau_le_demande() -> void:
	var door: Node2D = add_child_autofree(_load_door())
	door.position.x = 300.0
	door.cover_until(1480.0)
	var cover: ColorRect = door.get_node("Cache")
	assert_eq(door.position.x + cover.get_rect().end.x, 1480.0, "Le cache s'arrete au mur droit")


func test_a_l_ouverture_la_piece_s_eclaire() -> void:
	var door: Node = add_child_autofree(_load_door())
	assert_false(door.is_open(), "La porte est fermee au depart")
	door.open()
	assert_true(door.is_open(), "La porte est ouverte")
	assert_true(door.get_node("Cache").visible, "Le cache s'efface en fondu, pas d'un coup")
	await wait_seconds(door.COVER_FADE + 0.1)
	assert_false(door.get_node("Cache").visible, "Une fois ouverte, on voit la piece derriere")
