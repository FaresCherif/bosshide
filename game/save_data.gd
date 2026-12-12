class_name SaveData
extends RefCounted

# Sauvegarde de la progression dans un ConfigFile : niveaux debloques, meilleurs scores,
# placards de menage trouves, meilleur total du bilan annuel, icone du badge, tenues gagnees et pieces. Les scores de la partie en cours ne sont pas sauves.
# Un fichier absent ou illisible donne les valeurs par defaut ; les valeurs fausses
# sont ignorees une a une par LevelSequence.restore et EmployeeProfile.select.

const DEFAULT_PATH := "user://save.cfg"

# Les tests le detournent vers un autre fichier (tests/pre_run_hook.gd)
static var path := DEFAULT_PATH


static func load_into(sequence: LevelSequence, profile: EmployeeProfile, file_path := "") -> void:
	var config := ConfigFile.new()
	if config.load(_resolve(file_path)) != OK:
		return
	var unlocked: Variant = config.get_value("progress", "unlocked", 1)
	var best_scores: Variant = config.get_value("progress", "best_scores", {})
	var best_total: Variant = config.get_value("progress", "best_total", 0)
	sequence.restore(unlocked if unlocked is int else 1, best_scores if best_scores is Dictionary else {}, best_total)
	sequence.restore_closets(config.get_value("progress", "closets", []))
	var icon: Variant = config.get_value("profile", "icon", EmployeeProfile.DEFAULT_ICON)
	var owned: Variant = config.get_value("profile", "owned", [])
	# Ancienne sauvegarde, d'avant la roue : la photo deja choisie reste au joueur
	if not config.has_section_key("profile", "owned"):
		owned = [icon]
	# Les tenues avant l'icone, sinon select refuserait une tenue gagnee
	profile.restore(config.get_value("profile", "coins", 0), owned)
	if icon is String:
		profile.select(icon)


static func save(sequence: LevelSequence, profile: EmployeeProfile, file_path := "") -> Error:
	var config := ConfigFile.new()
	config.set_value("progress", "unlocked", sequence.unlocked_count())
	config.set_value("progress", "best_scores", sequence.best_scores_by_number())
	config.set_value("progress", "best_total", sequence.best_total())
	config.set_value("progress", "closets", sequence.closets())
	config.set_value("profile", "icon", profile.icon_id())
	config.set_value("profile", "owned", profile.owned())
	config.set_value("profile", "coins", profile.coins())
	return config.save(_resolve(file_path))


static func erase(file_path := "") -> void:
	var target := _resolve(file_path)
	if FileAccess.file_exists(target):
		DirAccess.remove_absolute(target)


static func _resolve(file_path: String) -> String:
	return file_path if file_path != "" else path
