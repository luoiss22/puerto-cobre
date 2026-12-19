shader_type spatial;
render_mode unshaded, cull_back;

// Proyección panorámica de una carretera costera al atardecer.
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.1, 0.5 - UV.y);
	float t = TIME * 0.55;
	vec3 color = mix(vec3(1.0, 0.26, 0.07), vec3(0.12, 0.018, 0.23), smoothstep(0.0, 0.5, p.y));
	float sun = length(p - vec2(0.28 * sin(t * 0.4), 0.115));
	color = mix(color, vec3(1.0, 0.79, 0.32), 1.0 - smoothstep(0.152, 0.156, sun));
	for (int i = 0; i < 3; i++) {
		float n = float(i);
		float x = p.x + t * (0.035 + n * 0.08);
		float crest = 0.072 + sin(x * 6.0 + n) * 0.043 + cos(x * 13.0) * 0.022 - n * 0.04;
		if (p.y < crest) {
			color = vec3(0.21, 0.044, 0.19) * (1.0 - n * 0.31);
		}
	}
	if (p.y < -0.038) {
		float depth = -p.y - 0.035;
		float x = abs(p.x - 0.11 * sin(t + depth * 5.0));
		color = vec3(0.035, 0.13, 0.18);
		if (x < depth * 1.58) {
			color = vec3(0.032, 0.023, 0.064);
			if (x > depth * 1.52 || (x < depth * 0.035 && fract(0.38 / depth - t * 4.0) < 0.56)) {
				color = vec3(1.0, 0.72, 0.23);
			}
		}
	}
	ALBEDO = color * (0.93 + 0.07 * sin(UV.y * 420.0));
}
