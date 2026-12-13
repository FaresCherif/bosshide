extends GutTest

# Musique d'un niveau (test des mecaniques) : elle demarre avec le niveau, sa couche tension monte
# dans la zone du Boss, pres d'une patrouille attiree ou a la fin du chrono, et s'eteint a la fin

const LEVEL_PATH := "res://levels/test_mecaniques.tscn"
const LEFT_SECTOR_OFFSET := Vector2(-200, 0)


func before_each() -> void:
	Music.stop_all()


func after_all() -> void:
	Music.stop_all()


# Niveau sans les managers qu'on ne veut pas (retires avant d'entrer dans l'arbre)
func _add_level(time_limit := 0.0, keep: Array = ["Manager", "ManagerPatrouille"]) -> Node:
	var scene: PackedScene = load(LEVEL_PATH)
	var level := scene.instantiate()
	level.time_limit = time_limit
	for manager_name: String in ["Manager", "ManagerPatrouille"]:
		if not manager_name in keep:
			level.get_node(manager_name).free()
	return add_child_autofree(level)


func test_un_niveau_lance_seul_joue_sa_musique() -> void:
	_add_level()
	assert_eq(Music.current, MusicRules.LEVEL, "Un niveau lance avec F6 doit jouer sa musique")


func test_un_niveau_ne_redemarre_pas_la_musique_du_jeu() -> void:
	Music.start_level()
	var starts := Music.starts(MusicRules.LEVEL)
	_add_level()
	assert_eq(Music.starts(MusicRules.LEVEL), starts, "Le jeu a deja lance la musique du niveau")


func test_loin_de_tout_pas_de_tension() -> void:
	_add_level(0.0, [])
	await wait_physics_frames(5)
	assert_false(Music.is_tension_wanted())


func test_dans_la_zone_du_boss_la_tension_monte() -> void:
	var level := _add_level(0.0, ["Manager"])
	# Boss de dos : le joueur est dans sa zone sans etre repere
	level.get_node("Manager")._physics_process(ManagerWatch.FACING_DURATION)
	level.get_node("Player").position = level.get_node("Manager").position + LEFT_SECTOR_OFFSET
	await wait_physics_frames(3)
	assert_true(Music.is_tension_wanted(), "Dans la zone du Boss, la musique doit se tendre")


func test_une_patrouille_attiree_fait_monter_la_tension() -> void:
	var level := _add_level(0.0, ["ManagerPatrouille"])
	await wait_physics_frames(2)
	assert_false(Music.is_tension_wanted())
	level.get_node("ManagerPatrouille").attract(level.get_node("PorteDigicode").position.x)
	await wait_physics_frames(2)
	assert_true(Music.is_tension_wanted(), "Une patrouille attiree doit tendre la musique")


func test_une_patrouille_proche_fait_monter_la_tension() -> void:
	var level := _add_level(0.0, ["ManagerPatrouille"])
	var patrol: Node2D = level.get_node("ManagerPatrouille")
	await wait_physics_frames(2)
	# Le joueur est proche, mais au-dela de sa courte vision : elle ne le voit pas encore
	assert_lt(patrol.VISION_LENGTH, MusicRules.NEAR_DISTANCE - 50.0)
	level.get_node("Player").global_position.x = patrol.global_position.x - (MusicRules.NEAR_DISTANCE - 50.0)
	await wait_physics_frames(2)
	assert_true(Music.is_tension_wanted(), "Une patrouille toute proche doit tendre la musique")


func test_les_dernieres_secondes_font_monter_la_tension() -> void:
	_add_level(LevelScore.TIME_WARNING - 1.0, [])
	await wait_physics_frames(3)
	assert_true(Music.is_tension_wanted(), "Sous dix secondes, la musique doit se tendre")


func test_etre_repere_eteint_la_musique() -> void:
	var level := _add_level(0.0, ["Manager"])
	level.get_node("Player").position = level.get_node("Manager").position + LEFT_SECTOR_OFFSET
	await wait_physics_frames(5)
	assert_eq(Music.current, MusicRules.NONE, "BUSTED : la musique s'eteint en fondu")
	assert_false(Music.is_tension_wanted())


func test_l_avertissement_rh_a_sa_musique_apres_le_dun_dun_dun() -> void:
	var level := _add_level(0.0, ["Manager"])
	level.get_node("Player").position = level.get_node("Manager").position + LEFT_SECTOR_OFFSET
	await wait_physics_frames(5)
	assert_eq(Music.queued(), MusicRules.FAILURE)
	Music.advance(MusicRules.end_delay(false))
	assert_eq(Music.current, MusicRules.FAILURE)


func test_le_temps_ecoule_a_la_musique_de_l_avertissement_rh() -> void:
	_add_level(0.1, [])
	await wait_physics_frames(15)
	assert_eq(Music.queued(), MusicRules.FAILURE, "TOO LATE! a la meme musique que BUSTED!")


func test_la_reussite_eteint_la_musique() -> void:
	var level := _add_level(0.0, [])
	level.get_node("Player").position = level.get_node("Arrivee").position
	await wait_physics_frames(5)
	assert_eq(Music.current, MusicRules.NONE, "A l'arrivee, la fanfare joue seule")
	assert_eq(Music.queued(), MusicRules.SUCCESS, "Puis la musique de la reussite")
	Music.advance(MusicRules.end_delay(true))
	assert_eq(Music.current, MusicRules.SUCCESS)
