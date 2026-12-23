shader_type spatial;
render_mode cull_disabled;

// Las caídas de la presa. UV = metros a lo ancho y a lo alto. Son opacas y de vetas largas: a 300 m los hilos
// finos parpadean
uniform float velocidad = 9.0;
global uniform float noche;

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
	float cerca = 1.0 - smoothstep(40.0, 200.0, length(VERTEX));
	vec2 q = vec2(UV.x, UV.y - TIME * velocidad);
	float hilos = ruido(vec2(q.x * 0.75, q.y * 0.045)) * 0.55 + ruido(vec2(q.x * 0.3 + 5.0, q.y * 0.02)) * 0.45;
	hilos = mix(hilos, hilos * 0.6 + ruido(vec2(q.x * 3.2, q.y * 0.22)) * 0.25 + ruido(vec2(q.x * 9.0, q.y * 0.6)) * 0.15, cerca);
	// Arriba baja lisa; conforme cae se hace espuma
	float agua = smoothstep(0.24, 0.78, hilos + 0.10 * smoothstep(0.0, 70.0, UV.y));
	ALBEDO = mix(vec3(0.24, 0.38, 0.42), vec3(0.97, 0.97, 0.95), agua);
	EMISSION = ALBEDO * mix(vec3(0.42, 0.40, 0.37), vec3(0.20, 0.17, 0.13), noche);
	ROUGHNESS = 0.5;
}
