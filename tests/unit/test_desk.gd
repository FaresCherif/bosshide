extends GutTest

# Les bureaux intermediaires sont des armoires a tiroirs : le joueur y fait semblant de chercher

const DESK_SCENE_PATH := "res://level/desk.tscn"
const HOME_DESK_SCENE_PATH := "res://level/home_desk.tscn"


func _add_desk(path := DESK_SCENE_PATH) -> Node:
	var scene: PackedScene = load(path)
	return add_child_autofree(scene.instantiate())


func test_le_bureau_est_une_zone() -> void:
	assert_true(_add_desk() is Area2D, "Le bureau doit etre une zone que le joueur traverse")


func test_le_visuel_couvre_la_forme() -> void:
	var desk := _add_desk()
	var shape: RectangleShape2D = desk.get_node("CollisionShape2D").shape
	var visual: Control = desk.get_node("Visuel")
	assert_eq(visual.size, shape.size, "Le visuel doit avoir la taille de la zone")


func test_l_armoire_est_grise_et_fermee_au_depart() -> void:
	var visual: FilingCabinetVisual = _add_desk().get_node("Visuel")
	var color := FilingCabinetVisual.BODY_COLOR
	assert_almost_eq(color.r, color.b, 0.1, "L'armoire doit etre grise")
	assert_almost_eq(color.g, color.b, 0.1, "L'armoire doit etre grise")
	assert_false(visual.open, "Le tiroir doit etre ferme au depart")


# Un peu plus haute que le bureau, mais assez basse pour qu'on voie le visage du boss derriere
func test_l_armoire_arrive_a_la_poitrine_du_joueur() -> void:
	var visual: Control = _add_desk().get_node("Visuel")
	var top := visual.position.y + FilingCabinetVisual.TOP_Y
	var home: Control = autofree(load(HOME_DESK_SCENE_PATH).instantiate()).get_node("Visuel")
	var home_top := home.position.y + HomeDeskVisual.TOP_Y
	assert_lt(top, home_top, "L'armoire doit etre un peu plus haute que le bureau")
	assert_gt(top, PlayerLook.FEET_Y - PlayerLook.HEIGHT * 0.65, "L'armoire ne doit pas cacher le visage d'un manager derriere elle")


func test_utiliser_l_armoire_ouvre_son_tiroir() -> void:
	var desk := _add_desk()
	desk.set_in_use(true)
	assert_true(desk.get_node("Visuel").open, "Le tiroir doit s'ouvrir")
	desk.set_in_use(false)
	assert_false(desk.get_node("Visuel").open, "Le tiroir doit se refermer")


func test_on_fouille_une_armoire_mais_pas_son_bureau() -> void:
	assert_true(_add_desk().searching, "A une armoire, le joueur fouille")
	var home := _add_desk(HOME_DESK_SCENE_PATH)
	assert_false(home.searching, "A son bureau, le joueur tape au clavier")
	home.set_in_use(true)
	assert_true(home.is_in_group("desks"), "Le bureau perso reste un bureau")
