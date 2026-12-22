shader_type spatial;
render_mode cull_disabled, depth_draw_never;

// Cortinas de agua del Patio de los Ausentes. UV = metros a lo ancho y a lo alto.
uniform float densidad = 0.55;
uniform float velocidad = 5.0;
global uniform float noche;

float hash(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	// glTF voltea V: crece hacia abajo
	vec2 q = vec2(UV.x, UV.y - TIME * velocidad);
	float hilos = ruido(vec2(q.x * 5.0, q.y * 0.45)) * 0.5 + ruido(vec2(q.x * 13.0, q.y * 0.9)) * 0.32 + ruido(vec2(q.x * 1.3, q.y * 0.22)) * 0.18;
	float agua = smoothstep(0.62 - densidad * 0.45, 0.80 - densidad * 0.25, hilos);
	ALBEDO = mix(vec3(0.50, 0.68, 0.70), vec3(0.93, 0.97, 0.97), agua);
	ALPHA = mix(0.22, 0.88, agua);
	ROUGHNESS = 0.35;
	EMISSION = vec3(0.30, 0.62, 0.72) * noche * 0.55 * agua;
}
