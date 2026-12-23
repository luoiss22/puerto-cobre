shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Rotor en movimiento: velo parejo, estelas de las palas y el aro que dejan las puntas pintadas
uniform float fuerza = 1.0;
uniform float palas = 4.0;
uniform vec2 punta = vec2(0.87, 0.95);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float estela = pow(0.5 + 0.5 * cos(atan(p.y, p.x) * palas + TIME * 9.0), 5.0);
	float aro = smoothstep(punta.x - 0.01, punta.x + 0.01, r) * (1.0 - smoothstep(punta.y - 0.01, punta.y + 0.01, r));
	ALBEDO = mix(vec3(0.05, 0.055, 0.06), vec3(0.5, 0.39, 0.13), aro);
	// De canto se junta mas pala en la misma linea de vista
	float canto = 1.0 / max(abs(dot(NORMAL, VIEW)), 0.35);
	ALPHA = min((0.09 + 0.27 * estela + 0.10 * aro) * canto, 0.8) * smoothstep(0.05, 0.12, r) * (1.0 - smoothstep(0.985, 1.0, r)) * fuerza;
}
