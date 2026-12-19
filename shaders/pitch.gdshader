shader_type spatial;
render_mode cull_back;
varying vec2 field;
void vertex() {
	field = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz - vec2(0.0,260.0);
}
void fragment() {
	vec2 p = abs(field);
	float mark = min(p.x,abs(length(p)-8.0));
	mark = min(mark, abs(max(p.x-42.0,p.y-25.0)));
	mark = min(mark, abs(max(abs(p.x-35.0)-7.0,p.y-15.0)));
	mark = min(mark, abs(max(abs(p.x-39.0)-3.0,p.y-8.0)));
	// Punto penal, media luna, punto central y cuartos de círculo de esquina.
	float penalty = length(p - vec2(33.0, 0.0));
	mark = min(mark, max(abs(penalty - 7.5), p.x - 28.0));
	mark = min(mark, min(penalty, length(p)) - 0.18);
	mark = min(mark, abs(length(p - vec2(42.0, 25.0)) - 1.0));
	float stripe = step(0.5, fract(field.x / 12.0));
	float cross_cut = step(0.5, fract(field.y / 10.0));
	vec3 turf = mix(vec3(0.029, 0.22, 0.072), vec3(0.056, 0.33, 0.108), stripe);
	turf *= 0.94 + cross_cut * 0.06;
	float aa = clamp(fwidth(mark) * 0.65, 0.035, 0.32);
	float line = (1.0 - smoothstep(0.10 - aa, 0.10 + aa, mark)) * step(p.x, 42.2) * step(p.y, 25.2);
	float border = max(p.x - 42.0, p.y - 25.0);
	turf = mix(turf, vec3(0.016, 0.105, 0.067), smoothstep(1.6, 1.8, border));
	ALBEDO = mix(turf, vec3(0.92, 0.95, 0.83), line);
	ROUGHNESS = 0.92;
}
