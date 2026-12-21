shader_type spatial;
render_mode unshaded;

// Lava de la poza de La Caldera: costra oscura que se parte en placas sobre roca fundida
varying vec3 world_position;
uniform vec2 impacto;
uniform float colada = 0.0;

vec2 cell(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz * 0.42;
	p += vec2(sin(TIME * 0.11 + p.y * 0.9), cos(TIME * 0.09 + p.x * 0.8)) * 0.35;
	vec2 base = floor(p);
	vec2 f = fract(p);
	float near = 8.0;
	float second = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 c = o + 0.5 + 0.42 * sin(TIME * 0.17 + 6.2831 * cell(base + o)) - f;
			float d = dot(c, c);
			if (d < near) {
				second = near;
				near = d;
			} else if (d < second) {
				second = d;
			}
		}
	}
	float seam = 1.0 - smoothstep(0.02, 0.32, sqrt(second) - sqrt(near));
	float pulse = 0.85 + 0.15 * sin(TIME * 1.3 + world_position.x * 0.3 + world_position.z * 0.2);
	vec3 crust = mix(vec3(0.05, 0.02, 0.015), vec3(0.42, 0.07, 0.01), 1.0 - smoothstep(0.0, 0.55, near));
	vec3 melt = mix(vec3(1.0, 0.22, 0.02), vec3(1.0, 0.78, 0.25), seam * seam);
	vec3 color = mix(crust, melt * 1.25, seam) * pulse;
	float d = distance(impacto, world_position.xz);
	float wave = 0.5 + 0.5 * cos(d * 4.5 - TIME * 8.0 + near * 1.9);
	float halo = (1.0 - smoothstep(0.4, 6.5, d)) * (0.28 + 0.7 * wave);
	float core = 1.0 - smoothstep(0.35, 1.25, d);
	ALBEDO = mix(color, vec3(2.2, 0.55 + core * 0.95, 0.08), max(core, halo) * colada);
}
