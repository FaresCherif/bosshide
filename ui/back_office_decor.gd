class_name BackOfficeDecor
extends Node2D

# Mobilier decoratif derriere la cloison basse des niveaux sans couloir 2 (affichage seulement) :
# armoires et bureaux de collegues (ecran allume, sans plaque), au plan du couloir 2 (echelle, teinte,
# parallaxe), une armoire sous chaque Boss. items vient de DepthRules.back_decor.

const CABINET_SIZE := Vector2(80, 96)
const DESK_SIZE := Vector2(80, 96)
const SHADOW_WIDTH_RATIO := 0.9

var items: Array[Dictionary] = []
# Dessins poses, avec leur x de base dans le niveau
var _visuals: Array[Dictionary] = []


func _ready() -> void:
	z_index = LaneRules.LANE_2_Z_INDEX
	for item: Dictionary in items:
		var visual: Control = FilingCabinetVisual.new() if item["kind"] == DepthRules.BACK_CABINET else HomeDeskVisual.new()
		if visual is HomeDeskVisual:
			visual.plate_text = ""
		visual.name = "%s%d" % [String(item["kind"]).capitalize(), _visuals.size() + 1]
		visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var visual_size := CABINET_SIZE if item["kind"] == DepthRules.BACK_CABINET else DESK_SIZE
		visual.size = visual_size
		# Pose sur le sol du couloir 2, retreci autour de son pied
		visual.position = Vector2(item["x"] - visual_size.x / 2.0, LaneRules.LANE_2_Y + Corridor2Visual.FLOOR_Y - visual_size.y)
		add_child(visual)
		# Ombre attachee avant de retrecir, comme une armoire du couloir 2 (desk.gd)
		ContactShadow.attach(visual, Vector2(visual_size.x / 2.0, visual_size.y), visual_size.x * SHADOW_WIDTH_RATIO)
		visual.pivot_offset = Vector2(visual_size.x / 2.0, visual_size.y)
		visual.scale = Vector2.ONE * LaneRules.LANE_2_SCALE
		visual.modulate = LaneRules.LANE_2_TINT
		_visuals.append({"visual": visual, "x": item["x"], "base_x": visual.position.x})


# Appele par le niveau a chaque image : au plan du couloir 2, le fond defile moins vite
func set_view_x(ref_x: float) -> void:
	for entry: Dictionary in _visuals:
		entry["visual"].position.x = entry["base_x"] + DepthRules.offset(entry["x"], ref_x, DepthRules.LANE_2_PARALLAX)
