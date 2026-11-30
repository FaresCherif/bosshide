extends GutTest

# Un manager ne voit pas a travers une porte fermee

const DOOR_STUB := preload("res://tests/doubles/door_stub.gd")


func test_une_porte_fermee_entre_les_deux_cache_la_vue() -> void:
	assert_true(LineOfSight.blocked(0.0, -300.0, [-100.0]), "La porte est entre le manager et le joueur")
	assert_true(LineOfSight.blocked(-300.0, 0.0, [-100.0]), "Dans les deux sens")


func test_une_porte_hors_du_chemin_ne_cache_rien() -> void:
	assert_false(LineOfSight.blocked(0.0, -300.0, [200.0]), "La porte est derriere le manager")
	assert_false(LineOfSight.blocked(0.0, -300.0, [-500.0]), "La porte est derriere le joueur")
	assert_false(LineOfSight.blocked(0.0, -300.0, []), "Sans porte, rien ne cache la vue")


func test_un_manager_a_la_porte_voit_devant_lui() -> void:
	assert_false(LineOfSight.blocked(-100.0, -200.0, [-100.0]), "Le manager venu au digicode est deja passe")


func test_seules_les_portes_fermees_comptent() -> void:
	var closed: Node2D = add_child_autofree(DOOR_STUB.new())
	closed.position.x = -100.0
	var opened: Node2D = add_child_autofree(DOOR_STUB.new())
	opened.position.x = 300.0
	opened.open = true
	assert_eq(LineOfSight.closed_doors_x([closed, opened]), [-100.0], "Une porte ouverte ne cache plus rien")


func test_voir_un_corps_selon_les_portes() -> void:
	var viewer: Node2D = add_child_autofree(Node2D.new())
	var target: Node2D = add_child_autofree(Node2D.new())
	target.position.x = -300.0
	var door: Node2D = add_child_autofree(DOOR_STUB.new())
	door.position.x = -100.0
	assert_false(LineOfSight.can_see(viewer, target, [door]), "La porte fermee cache le joueur")
	door.open = true
	assert_true(LineOfSight.can_see(viewer, target, [door]), "La porte ouverte laisse voir le joueur")
