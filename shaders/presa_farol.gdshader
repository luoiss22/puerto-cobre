shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// Charco de luz de los faroles de la corona. De día se encoge a nada y no pinta
global uniform float noche;

void vertex() {
	if (noche < 0.05) {
		VERTEX = vec3(0.0, -50.0, 0.0);
	}
}

void fragment() {
	float r = length(UV);
	ALBEDO = vec3(1.0, 0.52, 0.18) * (0.55 * exp(-r * r * 5.0) + 0.16 * (1.0 - smoothstep(0.2, 1.0, r)));
	ALPHA = noche * (1.0 - smoothstep(0.8, 1.0, r));
}
