class_name LevelSequence
extends RefCounted

var _paths: Array
var _index := 0
var _scores := {}
# Deblocages et meilleurs scores : SaveData les sauvegarde
var _unlocked := 1
var _best_scores := {}
# Meilleur total affiche sur le bilan annuel, a la fin des 10 niveaux
var _best_total := 0
# Niveaux (numeros a partir de 1) dont le placard de menage a ete trouve : sortie secrete
var _closets: Array[int] = []


func _init(paths: Array) -> void:
	_paths = paths


func current_path() -> String:
	return _paths[_index] if not is_finished() else ""


func level_number() -> int:
	return _index + 1


func level_count() -> int:
	return _paths.size()


func is_last() -> bool:
	return _index == _paths.size() - 1


func is_finished() -> bool:
	return _index >= _paths.size()


func unlocked_count() -> int:
	return _unlocked


func is_unlocked(number: int) -> bool:
	return number >= 1 and number <= _unlocked


# Choisit un niveau debloque (numero a partir de 1) comme niveau courant
func select(number: int) -> bool:
	if not is_unlocked(number):
		return false
	_index = number - 1
	return true


# Rejouer un niveau remplace son score ; une reussite debloque le niveau suivant.
# Renvoie vrai si c'est un nouveau record (premiere reussite ou meilleur score battu).
func record_score(score: int) -> bool:
	if is_finished():
		return false
	var is_new: bool = not _best_scores.has(_index) or score > _best_scores[_index]
	_scores[_index] = score
	if is_new:
		_best_scores[_index] = score
	_unlocked = clampi(_index + 2, _unlocked, _paths.size())
	return is_new


func has_best_score(number: int) -> bool:
	return _best_scores.has(number - 1)


func best_score(number: int) -> int:
	return _best_scores.get(number - 1, 0)


func total_score() -> int:
	var total := 0
	for score: int in _scores.values():
		total += score
	return total


# A la fin de la partie : garde le total s'il bat le record. Renvoie vrai si c'est un nouveau
# record (un premier total non nul, ou un total plus fort que le record).
func record_total() -> bool:
	var total := total_score()
	if total <= _best_total:
		return false
	_best_total = total
	return true


func best_total() -> int:
	return _best_total


# Le niveau courant a ete reussi par le placard de menage
func record_closet() -> void:
	if not is_finished() and not has_closet(level_number()):
		_closets.append(level_number())
		_closets.sort()


func has_closet(number: int) -> bool:
	return number in _closets


func closets() -> Array[int]:
	return _closets.duplicate()


# Placards lus dans la sauvegarde : seuls les numeros de niveau valides comptent
func restore_closets(numbers: Variant) -> void:
	_closets.clear()
	if not numbers is Array:
		return
	for number: Variant in numbers:
		if number is int and number >= 1 and number <= _paths.size() and not number in _closets:
			_closets.append(number)
	_closets.sort()


func advance() -> void:
	_index = mini(_index + 1, _paths.size())


# Revient au niveau 1 et efface les scores, mais garde les deblocages et les meilleurs scores
func restart_all() -> void:
	_index = 0
	_scores.clear()


# Remet les deblocages et meilleurs scores lus dans la sauvegarde, en ignorant les valeurs
# fausses. Un niveau qui a un meilleur score a ete reussi, donc le suivant est debloque.
func restore(unlocked: int, best_scores: Dictionary, best_total: Variant = 0) -> void:
	_best_scores.clear()
	_best_total = best_total if best_total is int and best_total >= 0 else 0
	_unlocked = clampi(unlocked, 1, _paths.size())
	for number: Variant in best_scores:
		var score: Variant = best_scores[number]
		if number is int and number >= 1 and number <= _paths.size() and score is int and score >= 0:
			_best_scores[number - 1] = score
			_unlocked = clampi(number + 1, _unlocked, _paths.size())


# Meilleurs scores ranges par numero de niveau (a partir de 1), pour la sauvegarde
func best_scores_by_number() -> Dictionary:
	var by_number := {}
	for index: int in _best_scores:
		by_number[index + 1] = _best_scores[index]
	return by_number


# Efface toute la progression : retour au niveau 1, seul debloque, sans aucun score
func reset_progress() -> void:
	restart_all()
	_unlocked = 1
	_best_scores.clear()
	_best_total = 0
	_closets.clear()
