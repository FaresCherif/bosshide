extends GutTest


func test_la_camera_s_arrete_aux_bords_exterieurs_des_murs() -> void:
	var left_wall := Rect2(-1520, -400, 40, 800)
	var right_wall := Rect2(1480, -400, 40, 800)
	assert_eq(LevelBounds.camera_limits(left_wall, right_wall), Vector2i(-1520, 1520), "La camera ne doit pas montrer l'exterieur du batiment")


func test_le_rectangle_d_un_mur() -> void:
	assert_eq(LevelBounds.wall_rect(Vector2(-1500, 0), Vector2(40, 800)), Rect2(-1520, -400, 40, 800))


func test_la_camera_s_arrete_juste_sous_le_sol() -> void:
	var floor_rect := Rect2(-1500, 32, 3000, 40)
	assert_eq(LevelBounds.camera_bottom(floor_rect), 72 + LevelBounds.CARPET_MARGIN, "On ne voit qu'une bande de moquette sous le sol")


func test_dans_le_couloir_2_la_camera_monte() -> void:
	var floor_rect := Rect2(-1500, 32, 3000, 40)
	var lane_1 := LevelBounds.camera_bottom(floor_rect, LaneRules.Lane.LANE_1)
	var lane_2 := LevelBounds.camera_bottom(floor_rect, LaneRules.Lane.LANE_2)
	assert_eq(lane_1, LevelBounds.camera_bottom(floor_rect), "Le couloir 1 garde le cadrage de toujours")
	assert_eq(lane_2, lane_1 - LevelBounds.CAMERA_LANE_2_RISE, "La camera monte pour suivre le couloir 2")
	assert_lt(lane_2, 32, "Le sol du couloir 1 sort de l'ecran")
	assert_gt(lane_2, -20, "Le haut des armoires du couloir 1 reste visible au premier plan")


func test_le_cache_d_une_porte_va_jusqu_au_mur_droit() -> void:
	assert_eq(LevelBounds.door_cover_width(-400.0, 26.0, 1480.0), 1854.0, "La piece cachee va du bord de la porte au mur droit")
	assert_eq(LevelBounds.door_cover_width(1500.0, 26.0, 1480.0), 0.0, "Une largeur n'est jamais negative")
