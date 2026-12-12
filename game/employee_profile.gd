class_name EmployeeProfile
extends RefCounted

# Profil de l'employe : l'icone choisie pour sa photo de badge, les tenues qu'il possede
# et ses pieces pour la roue des recompenses (sauvegardes par SaveData).

const DEFAULT_ICON := "classic"
# Les tenues a gagner ont une rarete (voir Rarity)
const ICONS := [
	{"id": "classic", "name": "The Classic"},
	{"id": "tie", "name": "Middle Manager", "rarity": "common"},
	{"id": "glasses", "name": "The Accountant", "rarity": "common"},
	{"id": "bun", "name": "Team Lead", "rarity": "common"},
	{"id": "cap", "name": "The Intern", "rarity": "common"},
	{"id": "shades", "name": "Undercover", "rarity": "rare"},
	{"id": "mug", "name": "Coffee Addict", "rarity": "rare"},
	{"id": "plant", "name": "Office Plant", "rarity": "rare"},
	{"id": "stapler", "name": "The Stapler", "rarity": "rare"},
	{"id": "paper", "name": "Toilet Roll", "rarity": "epic"},
	{"id": "safety", "name": "Safety Officer", "rarity": "epic"},
	{"id": "chef", "name": "Night Shift Chef", "rarity": "epic"},
	{"id": "hacker", "name": "The Hacker", "rarity": "legendary"},
	{"id": "alien", "name": "Alien Intern", "rarity": "legendary"},
]
# Tenues possedees des le depart, les autres se gagnent a la roue
const FREE_ICONS := ["classic"]

var _icon_id := DEFAULT_ICON
var _owned: Array[String] = []
var _coins := 0


func _init() -> void:
	_owned.assign(FREE_ICONS)


func icon_id() -> String:
	return _icon_id


# Refuse une icone inconnue ou pas encore gagnee et garde alors le choix precedent
func select(id: String) -> bool:
	if not owns(id):
		return false
	_icon_id = id
	return true


func owns(id: String) -> bool:
	return _owned.has(id)


func owned() -> Array[String]:
	return _owned.duplicate()


# Renvoie vrai si la tenue vient d'etre gagnee
func unlock(id: String) -> bool:
	if icon_name(id) == "" or owns(id):
		return false
	_owned.append(id)
	return true


func coins() -> int:
	return _coins


func earn(amount: int) -> void:
	_coins += maxi(amount, 0)


# Refuse une depense plus grande que le solde
func spend(amount: int) -> bool:
	if amount < 0 or amount > _coins:
		return false
	_coins -= amount
	return true


# Un tour de roue : les pieces sont debitees, la tenue gagnee ou le remboursement donne tout de suite.
# Renvoie la case gagnee, son index et le nombre de cases de la roue avant le tour (vide si impossible).
func spin(rng: RandomNumberGenerator) -> Dictionary:
	if not RewardWheel.can_spin(_coins, _owned):
		return {}
	var list := RewardWheel.segments(_owned)
	var index := RewardWheel.pick(list, rng)
	var segment: Dictionary = list[index]
	spend(RewardWheel.COST)
	if segment["kind"] == RewardWheel.OUTFIT:
		unlock(segment["id"])
	else:
		earn(segment["refund"])
	return {"index": index, "count": list.size(), "segment": segment}


# Pieces et tenues lues dans la sauvegarde, valeurs fausses ignorees une a une
func restore(coins_value: Variant, owned_value: Variant) -> void:
	_coins = coins_value if coins_value is int and coins_value >= 0 else 0
	_owned.assign(FREE_ICONS)
	if owned_value is Array:
		for id: Variant in owned_value:
			if id is String:
				unlock(id)


func reset() -> void:
	_icon_id = DEFAULT_ICON
	_owned.assign(FREE_ICONS)
	_coins = 0


static func icon_name(id: String) -> String:
	for icon in ICONS:
		if icon["id"] == id:
			return icon["name"]
	return ""
