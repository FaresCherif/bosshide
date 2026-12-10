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


# Coupe du bas : seule la bande entre top_y et bottom_y est dessinee, sans lisere au sol
func test_le_cone_peut_s_arreter_avant_le_sol() -> void:
	var points := VisionCone.polygon(Vector2(0, -100), -100.0, 100.0, 100.0, -INF, 0.0)
	assert_eq(points.size(), 3, "Un triangle des yeux a la coupe du bas")
	assert_eq(points[0], Vector2(0, -100), "Il part des yeux")
	assert_almost_eq(points[1].x, 50.0, 0.001, "A mi-hauteur, le cone fait la moitie de sa largeur au sol")
	assert_almost_eq(points[1].y, 0.0, 0.001)
	points = VisionCone.polygon(Vector2(0, -100), -100.0, 100.0, 100.0, -50.0, 0.0)
	assert_almost_eq(points[0].y, -50.0, 0.001, "Coupe en haut et en bas")
	assert_almost_eq(points[2].y, 0.0, 0.001)


# Lisere d'un sol intermediaire (le couloir 2) : la tranche du cone a cette hauteur
func test_le_cone_peut_marquer_un_second_sol() -> void:
	var cone: VisionCone = autofree(VisionCone.new())
	cone.apex = Vector2(0, -100)
	cone.left_x = -100.0
	cone.right_x = 100.0
	cone.floor_y = 100.0
	assert_true(is_nan(cone.lane_line_y), "Pas de second sol par defaut")
	cone.lane_line_y = 0.0
	assert_eq(cone.lane_line_span(), Vector2(-50.0, 50.0), "A mi-hauteur, la moitie de la largeur au sol")
