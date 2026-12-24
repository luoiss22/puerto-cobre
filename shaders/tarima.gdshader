shader_type spatial;

// Tarima de madera a la intemperie. UV en metros: x a lo ancho del andador, y a lo largo
varying vec2 metros;

void vertex() {
	metros = UV;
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
	float cerca = 1.0 - smoothstep(18.0, 60.0, length(VERTEX));
	float tabla = floor(metros.y / 0.22);
	float dentro = fract(metros.y / 0.22);
	float tono = azar(vec2(tabla, 3.0));
	vec3 madera = mix(vec3(0.47, 0.35, 0.24), vec3(0.62, 0.52, 0.40), tono);
	float veta = ruido(vec2(metros.x * 2.2 + tabla * 7.0, metros.y * 38.0));
	madera *= mix(1.0, 0.82 + 0.3 * veta, cerca);
	float junta = smoothstep(0.44, 0.49, abs(dentro - 0.5));
	madera *= 1.0 - 0.62 * junta * cerca - 0.12 * (1.0 - cerca);
	// Arena que el viento mete a las orillas
	float arena = ruido(metros * 0.7) * 0.6 + ruido(metros * 3.1) * 0.4;
	madera = mix(madera, vec3(0.78, 0.68, 0.52), smoothstep(0.62, 0.86, arena) * 0.55);
	ALBEDO = madera;
	ROUGHNESS = 0.9;
}
