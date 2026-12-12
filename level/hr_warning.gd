class_name HrWarning
extends RefCounted

# Textes de l'avertissement des RH affiche au game over, calcules sans l'arbre

# TIME_UP : personne n'a repere le joueur, la limite de temps du niveau est depassee ;
# HR : la RH postee (seulement dans les niveaux qui en ont une)
enum Spotter { WATCHING, PATROLLING, TIME_UP, HR }

# Une sanction fixe par niveau, reprise depuis le debut apres la derniere
const SANCTIONS := [
	"Mandatory team-building weekend.",
	"Unpaid overtime until further notice.",
	"Desk moved next to the boss.",
	"Weekly 8 a.m. synergy meeting.",
	"Toilet access now requires a badge.",
	"Write a 40-page report explaining yourself.",
	"Bathroom breaks now logged in a shared spreadsheet.",
	"Your chair is replaced by a standing desk. Forever.",
	"Coffee machine access revoked for the quarter.",
	"Mandatory motivational seminar, Saturday, 7 a.m.",
	"Whistling now requires a written request, in triplicate.",
]


static func checkbox(checked: bool, text: String) -> String:
	return ("[X] " if checked else "[  ] ") + text


# with_hr : le niveau a une RH, sa case s'ajoute
static func spotted_by(spotter: Spotter, with_hr := false) -> Array:
	var lines := [
		checkbox(spotter == Spotter.WATCHING, "The boss (watching)"),
		checkbox(spotter == Spotter.PATROLLING, "The boss (patrolling)"),
	]
	if with_hr:
		lines.append(checkbox(spotter == Spotter.HR, "HR (in person)"))
	return lines


static func reasons(has_key: bool, knows_code: bool) -> Array:
	return [
		checkbox(true, "Not at desk"),
		checkbox(has_key, "In possession of a stolen key"),
		checkbox(knows_code, "Knows confidential codes"),
	]


static func stats(time_text: String, wrong_codes: int, wrong_answers: int) -> String:
	return "Time: %s - Wrong codes: %d - Wrong answers: %d" % [time_text, wrong_codes, wrong_answers]


# Un niveau lance seul (numero 0) prend la premiere sanction
static func sanction(level_number: int) -> String:
	return SANCTIONS[maxi(level_number - 1, 0) % SANCTIONS.size()]


static func stamp_text(spotter: Spotter) -> String:
	return "TOO LATE!" if spotter == Spotter.TIME_UP else "BUSTED!"


static func form_text(spotter: Spotter, has_key: bool, knows_code: bool, level_number: int, with_hr := false) -> String:
	var lines := []
	if spotter == Spotter.TIME_UP:
		lines.append("Shift over, still not at desk.")
	else:
		lines.append("Spotted by:")
		lines.append_array(spotted_by(spotter, with_hr))
	lines.append("Reason:")
	lines.append_array(reasons(has_key, knows_code))
	lines.append("Sanction: " + sanction(level_number))
	return "\n".join(lines)
