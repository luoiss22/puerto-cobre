shader_type spatial;
render_mode unshaded, cull_disabled;

// Cartel en movimiento de Cine Luz. El mismo plano funciona en la marquesina y en la sala.
float rect(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return 1.0 - smoothstep(-0.002, 0.002, max(d.x, d.y));
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 1.9, 1.0 - UV.y);
	float t = TIME * 0.23;
	float sun_y = 0.57 + 0.13 * sin(t);
	vec3 orange = vec3(1.0, 0.25, 0.07);
	vec3 ink = vec3(0.009, 0.013, 0.049);
	vec3 col = mix(orange, vec3(0.084, 0.017, 0.18), smoothstep(0.32, 0.98, p.y));
	float sun = 1.0 - smoothstep(0.166, 0.171, length(p - vec2(0.24, sun_y)));
	col = mix(col, vec3(1.0, 0.77, 0.32), sun);
	for (int i = 0; i < 2; i++) {
		float f = float(i);
		float x = (p.x + t * (0.065 + 0.09 * f)) * (7.0 + f * 3.0);
		float h = 0.33 + fract(sin(floor(x) * 47.8) * 624.32) * (0.35 - f * 0.13);
		if (p.y < h && fract(x) < 0.91) {
			col = mix(vec3(0.22, 0.039, 0.097), ink, 0.48 + f * 0.51);
			col += orange * rect(vec2(fract(x * 4.0), fract(p.y * 32.0)) - 0.5, vec2(0.19, 0.16)) * 0.44;
		}
	}
	if (p.y < 0.32) {
		float wave = sin(p.y * 198.0 + t * 10.0 + sin(p.x * 21.0));
		col = mix(ink, vec3(0.018, 0.22, 0.36), p.y * 3.0);
		col += orange * (1.0 - smoothstep(0.01, 0.23, abs(p.x - 0.24 + wave * 0.09))) * max(0.0, wave);
	}
	vec2 boat = p - vec2(mod(t * 0.38, 2.5) - 1.25, 0.16 + sin(t * 11.0) * 0.009);
	col = mix(col, ink, rect(boat, vec2(0.18 + boat.y, 0.027)));
	col = mix(col, ink, rect(boat - vec2(0, 0.04), vec2(0.075, 0.028)));
	col += vec3(0.1, 0.96, 1.0) * rect(boat - vec2(0, 0.045), vec2(0.069, 0.008));
	ALBEDO = col * (0.96 + 0.04 * sin(p.y * 410.0));
}
