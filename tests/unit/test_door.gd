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
