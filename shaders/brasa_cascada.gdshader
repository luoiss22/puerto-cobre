shader_type spatial;
render_mode unshaded, cull_disabled;

// Lava que baja por una pared: hilos incandescentes entre costra que se rompe al caer.
// UV.x corre a lo ancho y UV.y en contra de la caída, en unidades de dos metros.

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)),
		dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	vec2 p = vec2(UV.x * 1.9, UV.y * 0.55 + TIME * 0.62);
	p.x += 0.35 * sin(UV.y * 1.7 + TIME * 0.4);
	float n = ruido(p) * 0.6 + ruido(p * vec2(2.7, 1.9) + 7.3) * 0.4;
	float hilo = smoothstep(0.36, 0.72, n);
	vec3 costra = vec3(0.10, 0.022, 0.012);
	vec3 roja = vec3(1.0, 0.17, 0.015);
	vec3 clara = vec3(1.9, 1.05, 0.3);
	vec3 color = mix(costra, roja, smoothstep(0.22, 0.46, n));
	ALBEDO = mix(color, clara, hilo * hilo);
}
