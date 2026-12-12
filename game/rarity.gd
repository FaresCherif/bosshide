class_name Rarity
extends RefCounted

# Raretes des tenues de la roue : poids caches du tirage (toutes les cases ont la meme largeur),
# couleurs, etiquettes et effets du gain, qui grandissent avec la rarete.
# La rarete de chaque tenue est donnee par EmployeeProfile.ICONS ; les blagues n'en ont pas.

const COMMON := "common"
const RARE := "rare"
const EPIC := "epic"
const LEGENDARY := "legendary"
const TIERS := [COMMON, RARE, EPIC, LEGENDARY]
const WEIGHTS := {COMMON: 6, RARE: 3, EPIC: 2, LEGENDARY: 1}
const JOKE_WEIGHT := 3
const COLORS := {
	COMMON: Color(0.62, 0.7, 0.78, 1),
	RARE: Color(0.4, 0.63, 0.96, 1),
	EPIC: Color(0.69, 0.5, 0.93, 1),
	LEGENDARY: Color(1, 0.79, 0.24, 1),
}
# Effet du gain : des confettis de bureau qui tombent, plus nombreux selon la rarete ; pour une
# Legendary, des rayons dores derriere la carte et un tampon ; duration = temps de la revelation
# avant de pouvoir rejouer
const EFFECTS := {
	"": {"confetti": 0, "rays": false, "stamp": false, "duration": 0.6},
	COMMON: {"confetti": 40, "rays": false, "stamp": false, "duration": 1.2},
	RARE: {"confetti": 65, "rays": false, "stamp": false, "duration": 1.6},
	EPIC: {"confetti": 95, "rays": false, "stamp": false, "duration": 2.4},
	LEGENDARY: {"confetti": 140, "rays": true, "stamp": true, "duration": 3.2},
}
const STAMP_TEXT := "LEGENDARY!"


static func of(icon_id: String) -> String:
	for icon: Dictionary in EmployeeProfile.ICONS:
		if icon["id"] == icon_id:
			return icon.get("rarity", "")
	return ""


static func weight(tier: String) -> int:
	return WEIGHTS.get(tier, 0)


static func label(tier: String) -> String:
	return tier.to_upper() if TIERS.has(tier) else ""


static func color(tier: String) -> Color:
	return COLORS.get(tier, Color.WHITE)


static func effect_for(tier: String) -> Dictionary:
	return EFFECTS.get(tier, EFFECTS[""])


# Couleurs des confettis : la rarete, sa version claire, blanc et jaune post-it
static func colors_for(tier: String) -> Array:
	var base := color(tier)
	return [base, base.lightened(0.4), Color(1, 1, 0.96, 1), Color(1, 0.89, 0.48, 1)]
