extends GutTest


func _ids_of(tier: String) -> Array:
	var ids := []
	for icon: Dictionary in EmployeeProfile.ICONS:
		if Rarity.of(icon["id"]) == tier:
			ids.append(icon["id"])
	return ids


func test_chaque_tenue_a_gagner_a_une_rarete() -> void:
	assert_eq(Rarity.of("classic"), "", "La tenue gratuite n'a pas de rarete")
	for icon: Dictionary in EmployeeProfile.ICONS:
		if icon["id"] != "classic":
			assert_true(Rarity.TIERS.has(Rarity.of(icon["id"])), icon["id"] + " doit avoir une rarete")
	assert_eq(Rarity.of("inconnue"), "", "Une tenue inconnue n'a pas de rarete")


func test_repartition_des_raretes() -> void:
	assert_eq(_ids_of(Rarity.COMMON), ["tie", "glasses", "bun", "cap"])
	assert_eq(_ids_of(Rarity.RARE), ["shades", "mug", "plant", "stapler"])
	assert_eq(_ids_of(Rarity.EPIC), ["paper", "safety", "chef"])
	assert_eq(_ids_of(Rarity.LEGENDARY), ["hacker", "alien"])


func test_poids_caches() -> void:
	assert_eq(Rarity.weight(Rarity.COMMON), 6)
	assert_eq(Rarity.weight(Rarity.RARE), 3)
	assert_eq(Rarity.weight(Rarity.EPIC), 2)
	assert_eq(Rarity.weight(Rarity.LEGENDARY), 1)
	assert_eq(Rarity.JOKE_WEIGHT, 3)


func test_noms_et_couleurs() -> void:
	for tier: String in Rarity.TIERS:
		assert_eq(Rarity.label(tier), tier.to_upper())
		assert_true(Rarity.COLORS.has(tier), tier + " doit avoir sa couleur")
	assert_eq(Rarity.label(""), "", "Pas d'etiquette sans rarete")


func test_les_effets_grandissent_avec_la_rarete() -> void:
	var previous := Rarity.effect_for("")
	assert_eq(previous["confetti"], 0, "Une blague n'a pas d'effet")
	for tier: String in Rarity.TIERS:
		var effect := Rarity.effect_for(tier)
		assert_gt(effect["duration"], previous["duration"], tier + " dure plus longtemps")
		assert_gt(effect["confetti"], previous["confetti"], tier + " a plus de confettis")
		previous = effect
	var legendary := Rarity.effect_for(Rarity.LEGENDARY)
	assert_true(legendary["rays"] and legendary["stamp"], "Legendary : rayons et tampon")
	for tier: String in [Rarity.COMMON, Rarity.RARE, Rarity.EPIC]:
		assert_false(Rarity.effect_for(tier)["stamp"], tier + " n'a pas de tampon")
		assert_false(Rarity.effect_for(tier)["rays"], tier + " n'a pas de rayons")
