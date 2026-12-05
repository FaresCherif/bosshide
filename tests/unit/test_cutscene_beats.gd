extends GutTest

# Etapes des scenes animees (intro et fin) : des donnees jouables, des textes, des durees raisonnables


func test_chaque_etape_des_deux_scenes_est_valide() -> void:
	for scene_name in [CutsceneBeats.INTRO, CutsceneBeats.ENDING]:
		var beats := CutsceneBeats.beats(scene_name)
		assert_gt(beats.size(), 0, "La scene %s doit avoir des etapes" % scene_name)
		for i in beats.size():
			assert_true(CutsceneBeats.is_valid(beats[i]), "Etape %d de %s invalide : %s" % [i, scene_name, beats[i]])


func test_une_scene_inconnue_n_a_pas_d_etapes() -> void:
	assert_eq(CutsceneBeats.beats("inconnue"), [])


func test_une_etape_invalide_est_refusee() -> void:
	assert_false(CutsceneBeats.is_valid({"action": "danse", "duration": 1.0}), "Action inconnue")
	assert_false(CutsceneBeats.is_valid({"action": "say", "actor": "boss", "duration": 1.0}), "Texte manquant")
	assert_false(CutsceneBeats.is_valid({"action": "say", "actor": "boss", "text": "  ", "duration": 1.0}), "Texte vide")
	assert_false(CutsceneBeats.is_valid({"action": "say", "actor": "stagiaire", "text": "Hi", "duration": 1.0}), "Acteur inconnu")
	assert_false(CutsceneBeats.is_valid({"action": "wait", "duration": 0.0}), "Une etape doit durer")
	assert_false(CutsceneBeats.is_valid({"action": "walk", "actor": "boss", "from_x": 0.0, "to_x": 100.0}), "Le Boss ne marche pas")


func test_la_duree_d_une_marche_vient_de_la_distance() -> void:
	var beat := {"action": "walk", "actor": "player", "from_x": 100.0, "to_x": -300.0}
	assert_almost_eq(CutsceneBeats.duration(beat), 400.0 / CutsceneBeats.WALK_SPEEDS["player"], 0.001)


func test_chaque_scene_dure_entre_10_et_40_secondes() -> void:
	for scene_name in [CutsceneBeats.INTRO, CutsceneBeats.ENDING]:
		assert_between(CutsceneBeats.total_duration(CutsceneBeats.beats(scene_name)), 10.0, 40.0, "Duree de %s" % scene_name)


func test_l_intro_finit_par_le_titre_du_jeu() -> void:
	var last: Dictionary = CutsceneBeats.beats(CutsceneBeats.INTRO).back()
	assert_eq(last["action"], "title")
	assert_eq(last["text"], "BossHide")


# Le dernier jour, des le matin, les toilettes sont deja prises : personne n'en sort
func test_la_fin_garde_les_toilettes_occupees_jusqu_a_la_derniere_legende() -> void:
	var beats := CutsceneBeats.beats(CutsceneBeats.ENDING)
	assert_eq(beats.front()["action"], "caption", "La fin commence par une legende")
	assert_string_contains(beats.front()["text"], "Friday", "C'est le dernier jour")
	assert_string_contains(beats.front()["text"], "a.m.", "Le joueur arrive le matin, pour y passer la journee")
	assert_false(beats.any(func(beat: Dictionary) -> bool: return beat["action"] == "door"), "Le voyant reste OCCUPIED")
	assert_eq(beats.back()["action"], "caption", "La fin se termine sur une legende")


# Le joueur arrive, discute avec les deux collegues, puis repart en se demandant ce qu'il a fait
func test_le_joueur_se_demande_ce_qu_il_a_fait_avant_de_repartir() -> void:
	var beats := CutsceneBeats.beats(CutsceneBeats.ENDING)
	var last_walk := -1
	for i in beats.size():
		if beats[i]["action"] == "walk" and beats[i]["actor"] == "player":
			last_walk = i
	assert_gt(last_walk, 0, "Le joueur repart a pied")
	var thought: Dictionary = beats[last_walk - 1]
	assert_eq(thought["action"], "think", "Il pense avant de repartir")
	assert_eq(thought["text"], "What have I done.")


func test_l_etape_suivante() -> void:
	assert_eq(CutsceneBeats.next_index(-1, 3), 0, "On commence a la premiere etape")
	assert_eq(CutsceneBeats.next_index(1, 3), 2)
	assert_eq(CutsceneBeats.next_index(2, 3), -1, "Apres la derniere, il n'y a plus rien")


# faces : le visage de ceux qui ecoutent pendant l'etape
func test_les_visages_de_ceux_qui_ecoutent_sont_valides() -> void:
	var beat := {"action": "say", "actor": "door", "text": "March.", "duration": 1.0, "faces": {"player": "shocked", "colleague": "sneaky"}}
	assert_true(CutsceneBeats.is_valid(beat), "Des visages pour des acteurs connus")
	beat["faces"] = {"stagiaire": "shocked"}
	assert_false(CutsceneBeats.is_valid(beat), "Un acteur inconnu dans faces")
	beat["faces"] = "shocked"
	assert_false(CutsceneBeats.is_valid(beat), "faces doit etre un dictionnaire")


# Dans la fin, le joueur et la collegue changent souvent d'expression
func test_dans_la_fin_les_visages_changent_souvent() -> void:
	var changes := {"player": 0, "colleague": 0}
	for beat: Dictionary in CutsceneBeats.beats(CutsceneBeats.ENDING):
		if beat.has("frame") and changes.has(beat["actor"]):
			changes[beat["actor"]] += 1
		for actor: String in beat.get("faces", {}):
			if changes.has(actor):
				changes[actor] += 1
	assert_gte(changes["player"], 4, "Le joueur doit changer de visage")
	assert_gte(changes["colleague"], 4, "La collegue doit changer de visage")
