shader_type canvas_item;
// Flou de profondeur : l'image de la vue floue (couleurs deja multipliees par l'alpha)
render_mode blend_premul_alpha;

uniform float radius = 0.0;

void fragment() {
	if (radius <= 0.01) {
		COLOR = texture(TEXTURE, UV);
	} else {
		vec4 sum = vec4(0.0);
		float total = 0.0;
		// Deux anneaux de 8 echantillons et le centre, ponderes en cloche
		for (int ring = 0; ring <= 2; ring++) {
			float r = radius * float(ring) / 2.0;
			float w = exp(-float(ring * ring) / 2.0);
			int count = ring == 0 ? 1 : 8;
			for (int i = 0; i < count; i++) {
				float a = 6.2831853 * (float(i) + 0.5 * float(ring)) / 8.0;
				vec2 uv = UV + vec2(cos(a), sin(a)) * r * TEXTURE_PIXEL_SIZE;
				sum += texture(TEXTURE, uv) * w;
				total += w;
			}
		}
		COLOR = sum / total;
	}
}
