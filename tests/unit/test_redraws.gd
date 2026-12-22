extends "res://tests/support/bosshide_test.gd"

# Chaque redessin recree des formes, ce qui coute cher en WebGL (le jeu ramait sur itch.io) :
# un element qui n'a pas change ne doit pas se redessiner.

const LEVEL_PATH := "res://levels/level_11.tscn"
const FRAMES := 20

var _redraws := 0


func _count_redraws(items: Array) -> int:
	_redraws = 0
	var count := func() -> void: _redraws += 1
	for item: CanvasItem in items:
		item.draw.connect(count)
	await wait_frames(FRAMES)
	for item: CanvasItem in items:
		item.draw.disconnect(count)
	return _redraws


func _items_of(root_node: Node, type: Variant) -> Array:
	return root_node.find_children("*", "CanvasItem", true, false).filter(
		func(node: Node) -> bool: return is_instance_of(node, type))


func test_les_armoires_ne_se_redessinent_pas_sans_changer() -> void:
	var level: Node = add_child_autofree(load(LEVEL_PATH).instantiate())
	await wait_frames(3)
	var cabinets := _items_of(level, FilingCabinetVisual)
	assert_gt(cabinets.size(), 0)
	assert_eq(await _count_redraws(cabinets), 0, "Une armoire fermee reste la meme image")
	cabinets[0].open = true
	assert_gt(await _count_redraws([cabinets[0]]), 0, "Le tiroir qui s'ouvre doit se voir")


func test_un_cone_immobile_ne_se_redessine_pas() -> void:
	var cone: VisionCone = add_child_autofree(VisionCone.new())
	cone.left_x = -50.0
	await wait_frames(2)
	cone.left_x = -50.0
	cone.apex = cone.apex
	cone.lane_line_y = NAN
	cone.top_y = -INF
	assert_eq(await _count_redraws([cone]), 0, "Remettre les memes valeurs ne change rien")
	cone.left_x = -40.0
	assert_gt(await _count_redraws([cone]), 0, "Un cone qui bouge doit se voir")


func test_le_sifflet_pret_ne_se_redessine_pas() -> void:
	var icon: WhistleIcon = add_child_autofree(WhistleIcon.new())
	await wait_frames(2)
	icon.progress = 1.0
	assert_eq(await _count_redraws([icon]), 0)


func test_le_halo_pulse_sans_redessiner_les_objets_du_mur() -> void:
	var game := _add_game()
	await wait_frames(3)
	var buttons := _items_of(game.get_node("Interface/MenuPrincipal"), GlowButton)
	assert_gt(buttons.size(), 5)
	# Le voyant de la pointeuse clignote : quelques redessins, pas un par image et par objet
	assert_lt(await _count_redraws(buttons), 4, "Seul le halo change, par sa transparence")


func test_le_halo_suit_le_survol_et_se_cache_sur_un_bouton_desactive() -> void:
	var button := GlowButton.new()
	# Place avant d'entrer dans l'arbre : la souris est en (0, 0) sans fenetre, et le survolerait
	button.size = Vector2(100, 50)
	button.position = Vector2(400, 300)
	add_child_autofree(button)
	await wait_seconds(0.1)
	assert_true(button.halo.visible)
	assert_between(button.halo.modulate.a, GlowButton.IDLE_MIN, GlowButton.IDLE_MAX)
	assert_eq(button.halo.mouse_filter, Control.MOUSE_FILTER_IGNORE, "Le halo ne doit pas prendre les clics")
	assert_eq(button.halo.size, button.size)
	button.disabled = true
	await wait_seconds(0.1)
	assert_false(button.halo.visible, "Pas de halo sur un bouton desactive")


func test_un_lot_de_formes_ne_fait_qu_un_dessin() -> void:
	var batch := PolygonBatch.new()
	batch.add(PackedVector2Array([Vector2(0, 0), Vector2(4, 0), Vector2(4, 4), Vector2(0, 4)]), Color.RED)
	batch.add_rect(Rect2(10, 10, 5, 5), Color.BLUE)
	assert_eq(Array(batch.indices), [0, 1, 2, 0, 2, 3, 4, 5, 6, 4, 6, 7], "Deux triangles par carre, dans l'ordre d'ajout")
	assert_eq(batch.colors[3], Color.RED)
	assert_eq(batch.colors[4], Color.BLUE)
	batch.add_ellipse(Vector2(50, 0), Vector2(20, 10), Color.WHITE)
	assert_eq(batch.points.size(), 8 + ContactShadow.POINTS)
	batch.flush(add_child_autofree(Node2D.new()))
	assert_true(batch.points.is_empty() and batch.indices.is_empty(), "Le lot est pret pour les formes suivantes")


func test_seul_ce_qui_est_a_l_ecran_est_dessine() -> void:
	var half := 1152.0 / LevelBounds.CAMERA_ZOOM / 2.0
	assert_true(DepthRules.on_screen(1000, 1000, 1000))
	assert_true(DepthRules.on_screen(1000 + half - 1, 1000 + half + 50, 1000), "Une forme coupee par le bord se voit")
	assert_true(DepthRules.on_screen(1000 - half - 50, 1000 - half + 1, 1000))
	assert_true(DepthRules.on_screen(0, 5000, 1000), "Une forme plus large que l'ecran se voit")
	assert_false(DepthRules.on_screen(1000 + half + 50, 1000 + half + 90, 1000))
	assert_false(DepthRules.on_screen(1000 - half - 90, 1000 - half - 50, 1000))


func test_la_vue_floue_s_eteint_quand_rien_n_est_flou() -> void:
	var world: Node2D = add_child_autofree(Node2D.new())
	var item := Node2D.new()
	world.add_child(item)
	var blur := DepthOfField.new()
	world.add_child(blur)
	var view: SubViewport = blur.get_node("Vue")
	assert_eq(view.render_target_update_mode, SubViewport.UPDATE_DISABLED)
	assert_false(blur.get_node("Image").visible)
	blur.set_blurred(item, true)
	assert_eq(view.render_target_update_mode, SubViewport.UPDATE_ALWAYS)
	assert_true(blur.get_node("Image").visible)
	blur.set_blurred(item, false)
	assert_eq(view.render_target_update_mode, SubViewport.UPDATE_DISABLED)


func test_un_lot_garde_ses_triangles_quand_les_formes_se_repetent() -> void:
	var batch := PolygonBatch.new()
	var item: Node2D = add_child_autofree(Node2D.new())
	for x: float in [0.0, 5.0]:
		batch.add_disc(Vector2(x, 0), 3.0, Color.RED, 8)
		assert_eq(batch.indices.size(), 6 * 3, "Six triangles pour un disque a 8 cotes")
		batch.flush(item)
	batch.add_disc(Vector2.ZERO, 3.0, Color.RED, 8)
	batch.add_rect(Rect2(0, 0, 1, 1), Color.RED)
	assert_eq(batch.indices.size(), 8 * 3, "Une forme de plus recalcule les triangles")
	batch.transform = Transform2D(0.0, Vector2(10, 0))
	batch.add_line(Vector2.ZERO, Vector2(4, 0), Color.RED, 2.0)
	assert_eq(batch.points[-1].x, 10.0, "La transformation s'applique aux formes ajoutees ensuite")


func test_la_roue_ne_redessine_que_ses_lumieres() -> void:
	var wheel := RewardWheelVisual.new()
	wheel.size = Vector2(900, 386)
	wheel.top_only = true
	wheel.segments = RewardWheel.segments([] as Array[String])
	add_child_autofree(wheel)
	await wait_seconds(0.1)
	assert_eq(await _count_redraws([wheel._base, wheel._slices, wheel._shine, wheel._lines, wheel._plates, wheel._glint,
		wheel._hub, wheel._pointer, wheel._pivot]), 0, "Au repos, le reste est deja dessine")
	assert_gt(await _count_redraws([wheel._lights]), 0, "Les ampoules vivent")
	var before := wheel._slices.transform
	wheel.angle += 1.0
	await wait_seconds(0.1)
	assert_ne(wheel._slices.transform, before, "Les cases tournent")
	assert_eq(wheel._sparkles.transform, wheel._slices.transform, "Les scintillements restent sur leur case")
	assert_eq(await _count_redraws([wheel._slices, wheel._lines]), 0, "Tourner ne redessine pas les cases")


func test_le_menu_cache_par_la_roue_n_est_pas_dessine() -> void:
	var game := _add_game()
	var badge: Control = game.get_node("Interface/MenuPrincipal/Badge")
	assert_true(badge.is_visible_in_tree())
	game._open_wheel()
	assert_false(badge.is_visible_in_tree(), "L'ecran de la roue couvre tout le menu")
	assert_true(game.get_node("Interface/MenuPrincipal/RoueGrande").is_visible_in_tree())
	game._close_wheel()
	assert_true(badge.is_visible_in_tree())
	await wait_frames(2)
	assert_true(game.get_node("Interface/MenuPrincipal/Roue").has_focus(), "Le focus revient sur la roue du mur")


func test_la_tranche_de_la_roue_ne_peint_pas_ce_que_les_cases_couvrent() -> void:
	var wheel: RewardWheelVisual = autofree(RewardWheelVisual.new())
	wheel.size = Vector2(900, 386)
	wheel.top_only = true
	wheel.segments = RewardWheel.segments([])
	var shapes := wheel.base_shapes()
	var painted := 0.0
	for i in range(0, shapes.indices.size(), 3):
		var a := shapes.points[shapes.indices[i]]
		painted += absf((shapes.points[shapes.indices[i + 1]] - a).cross(shapes.points[shapes.indices[i + 2]] - a)) / 2.0
	var radii := wheel.outer_radii()
	assert_lt(painted, 5.0 * PI * radii.x * radii.y, "Des anneaux : 16 disques pleins peindraient 16 fois la roue")


func test_le_projecteur_est_prepare_a_l_ouverture_de_la_roue() -> void:
	var game := _add_game()
	game._open_wheel()
	var panel: RewardWheelPanel = game.get_node("Interface/MenuPrincipal/RoueGrande")
	var pixel: ColorRect = panel.get_node_or_null("Prechauffe")
	assert_not_null(pixel, "Un pixel dessine l'effet avant le premier tirage")
	assert_eq(pixel.material, panel.get_node("Obscurite").material, "Le meme effet que le voile")
	await wait_seconds(0.2)
	assert_null(panel.get_node_or_null("Prechauffe"), "Puis il disparait")
	panel.open()
	assert_null(panel.get_node_or_null("Prechauffe"), "Une seule fois suffit")
