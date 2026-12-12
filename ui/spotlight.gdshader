shader_type canvas_item;

// Fond sombre de la roue des recompenses : tout est assombri sauf un faisceau de projecteur net qui
// tombe d'un point au-dessus de l'ecran (apex, en pixels du rectangle) et s'elargit vers le bas.

uniform vec2 apex = vec2(576.0, -80.0);
// Demi-largeur du faisceau par pixel de hauteur
uniform float spread = 0.6;
// Largeur du bord du faisceau, en pixels (bord net)
uniform float edge = 1.5;
// Part du noir gardee dans le faisceau
uniform float inside = 0.1;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float half_width = max(local.y - apex.y, 0.0) * spread;
	float outside = smoothstep(-edge, edge, abs(local.x - apex.x) - half_width);
	COLOR = vec4(COLOR.rgb, COLOR.a * mix(inside, 1.0, outside));
}
