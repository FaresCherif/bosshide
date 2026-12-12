shader_type canvas_item;

// Fond sombre de la roue des recompenses : tout est assombri sauf un faisceau de projecteur net qui
// tombe d'un point au-dessus de l'ecran (apex, en pixels du rectangle) et epouse la roue : un cone
// tangent a son bord jusqu'aux points de contact (tangent_y), puis la silhouette de la roue inclinee
// (l'ellipse de sa face et celle du dos, qui fait la tranche), un peu agrandie de margin.

uniform vec2 apex = vec2(576.0, -90.0);
// Demi-largeur du cone par pixel de hauteur
uniform float spread = 0.6;
// Hauteur des points ou le cone touche la roue : en dessous, seule la roue est eclairee
uniform float tangent_y = 300.0;
// Centres de la face et du dos de la roue, et demi-axes de l'ellipse (bord compris)
uniform vec2 face_center = vec2(576.0, 624.0);
uniform vec2 back_center = vec2(576.0, 602.0);
uniform vec2 radii = vec2(435.0, 348.0);
// Largeur du bord du faisceau, en pixels (bord net)
uniform float edge = 1.5;
// Part du noir gardee dans le faisceau
uniform float inside = 0.1;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

// Distance (approchee, en pixels) au bord d'une ellipse : negative dedans
float ellipse_distance(vec2 point, vec2 center, vec2 axes) {
	return (length((point - center) / axes) - 1.0) * min(axes.x, axes.y);
}

void fragment() {
	float cone = 10000.0;
	if (local.y <= tangent_y) {
		cone = abs(local.x - apex.x) - max(local.y - apex.y, 0.0) * spread;
	}
	float wheel = min(ellipse_distance(local, face_center, radii), ellipse_distance(local, back_center, radii));
	float outside = smoothstep(-edge, edge, min(cone, wheel));
	COLOR = vec4(COLOR.rgb, COLOR.a * mix(inside, 1.0, outside));
}
