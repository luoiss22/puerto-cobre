shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

void fragment() {
	float radius = length(UV * 2.0 - 1.0);
	float glow = 1.0 - smoothstep(0.3, 1.0, radius);
	ALBEDO = vec3(1.0, 0.93, 0.68);
	ALPHA = glow * 0.28;
}
