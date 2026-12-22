shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float alcance;
uniform float desnivel;
uniform float edad;
uniform float grueso = 1.0;
uniform vec2 tramo;
varying float avance;
varying float lado;

void vertex() {
	// Cada anillo del cilindro representa un instante de caída libre.
	float t = mix(tramo.x, tramo.y, 0.5 - VERTEX.y);
	float r = grueso * mix(0.44, 0.23, sqrt(t)) * (1.0 + 0.09 * sin(t * 42.0 - edad * 26.0));
	vec3 normal = normalize(vec3(0.0, alcance, 2.0 * desnivel * t));
	lado = VERTEX.x;
	avance = t;
	VERTEX = vec3(VERTEX.x * r, -desnivel * t * t, alcance * t) + normal * VERTEX.z * r;
}

void fragment() {
	float streak = sin(lado * 13.0 + avance * 17.0 - edad * 11.0);
	float hot = clamp(0.83 - abs(lado) * 0.45 + 0.15 * streak, 0.0, 1.0);
	ALBEDO = mix(vec3(1.6, 0.13, 0.01), vec3(2.6, 1.64, 0.51), hot);
}
