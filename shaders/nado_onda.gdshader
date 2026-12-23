shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;
// Ondas y espuma que deja el nadador. INSTANCE_CUSTOM: edad 0..1, tipo (0 onda, 1 espuma), semilla, fuerza
varying flat vec4 dato;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	dato = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float edad = dato.x;
	float a;
	if (dato.y < 0.5) {
		float roto = 0.65 + 0.35 * ruido(p * 3.0 + dato.z * 17.0);
		float ancho = mix(0.2, 0.07, edad);
		a = smoothstep(ancho, 0.0, abs(r - 0.84)) + 0.45 * smoothstep(ancho * 0.8, 0.0, abs(r - 0.56));
		a *= roto * pow(1.0 - edad, 1.6) * 0.55;
	} else {
		vec2 q = p * 2.6 + dato.z * 31.0;
		float n = ruido(q) * 0.5 + ruido(q * 2.3 + 4.0) * 0.32 + ruido(q * 5.1) * 0.18;
		// Al envejecer se abre en hilos y se deshace desde la orilla
		float corte = mix(0.3, 0.74, edad) + 0.34 * r * r;
		a = smoothstep(corte, corte + 0.16, n) * (1.0 - smoothstep(0.75, 1.0, r)) * (1.0 - edad * edad) * 0.9;
	}
	ALBEDO = vec3(0.86, 0.95, 0.96);
	ROUGHNESS = 1.0;
	ALPHA = clamp(a * dato.w, 0.0, 1.0);
}
