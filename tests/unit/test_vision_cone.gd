extends GutTest

# Cone de vision des managers (affichage) : geometrie du polygone


func test_le_cone_part_des_yeux_et_couvre_le_sol_regarde() -> void:
	var points := VisionCone.polygon(Vector2(0, -150), -100.0, 100.0, 32.0)
	assert_eq(points.size(), 3, "Un triangle")
	assert_eq(points[0], Vector2(0, -150), "Il part des yeux")
	assert_eq(points[1], Vector2(-100, 32), "Bord gauche au sol")
	assert_eq(points[2], Vector2(100, 32), "Bord droit au sol")


func test_le_cone_suit_ses_reglages() -> void:
	var cone: VisionCone = autofree(VisionCone.new())
	cone.apex = Vector2(10, -100)
	cone.left_x = -50.0
	cone.right_x = 150.0
	cone.floor_y = 32.0
	assert_eq(cone.points(), VisionCone.polygon(Vector2(10, -100), -50.0, 150.0, 32.0))


func test_le_cone_coupe_ne_garde_que_le_bas() -> void:
	var points := VisionCone.polygon(Vector2(0, -100), -100.0, 100.0, 100.0, 0.0)
	assert_eq(points.size(), 4, "Une bande : le haut est coupe")
	assert_eq(points[0], Vector2(-50, 0), "Bord gauche a mi-hauteur")
	assert_eq(points[1], Vector2(50, 0), "Bord droit a mi-hauteur")
	assert_eq(points[2], Vector2(100, 100))
	assert_eq(points[3], Vector2(-100, 100))
