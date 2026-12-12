shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never;

uniform bool chassis = false;

void fragment() {
	vec2 d = abs(UV * 2.0 - 1.0);
	// Más ancho bajo el chasis y redondo a los pies del personaje.
	float r = chassis ? length(pow(d, vec2(3.0))) : length(d);
	ALBEDO = vec3(0.012, 0.009, 0.016);
	ALPHA = 0.62 * (1.0 - smoothstep(0.04, 1.0, r));
}
