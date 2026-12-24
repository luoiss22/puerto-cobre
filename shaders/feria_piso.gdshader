shader_type spatial;

// Piso pintado de la Feria del Mar: soles de rayos de colores sobre concreto gastado
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float azar(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), u.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = world_position.xz;
	vec2 celda = vec2(441.0, floor((p.y + 142.0) / 24.0) * 24.0 - 130.0);
	vec2 d = p - celda;
	float r = length(d);
	float rayo = fract((atan(d.y, d.x) / 6.2831853) * 12.0 + r * 0.02);
	float aa = clamp(fwidth(rayo), 0.004, 0.2);
	float par = smoothstep(0.5 - aa, 0.5 + aa, rayo) * (1.0 - smoothstep(1.0 - aa, 1.0, rayo));
	vec3 a = vec3(0.86, 0.76, 0.55);
	vec3 b = mix(vec3(0.75, 0.27, 0.20), vec3(0.16, 0.45, 0.47), step(0.5, fract(celda.y / 48.0 + 0.01)));
	vec3 tint = mix(a, b, par);
	tint = mix(vec3(0.90, 0.63, 0.20), tint, smoothstep(2.2, 2.3, r));
	tint = mix(tint, a * 0.92, smoothstep(11.4, 11.6, r));
	// La pintura se ha ido cayendo
	float gasto = ruido(p * 0.8) * 0.5 + ruido(p * 3.7) * 0.35 + ruido(p * 11.0) * 0.15;
	tint = mix(tint, vec3(0.55, 0.53, 0.49), smoothstep(0.55, 0.78, gasto) * 0.75);
	ALBEDO = tint * (0.86 + 0.2 * ruido(p * 7.0));
	ROUGHNESS = 0.88;
}
