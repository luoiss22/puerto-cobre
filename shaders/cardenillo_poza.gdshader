shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// Agua clara de la poza del patio: deja ver los escalones que bajan al fondo.
uniform vec3 color : source_color = vec3(0.10, 0.46, 0.46);
global uniform float noche;
varying vec3 world_position;

float hash(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	float a = ruido(p * 0.9 + vec2(TIME * 0.35, TIME * 0.22));
	float b = ruido(p * 2.1 - vec2(TIME * 0.4, -TIME * 0.3));
	// Red de luz que se mueve en el fondo
	float red = pow(1.0 - abs(a + b - 1.0), 9.0);
	float rasante = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.0);
	ALBEDO = color * (0.85 + 0.25 * a) + vec3(0.35, 0.42, 0.38) * red * 0.35 * (1.0 - noche);
	ALPHA = mix(0.50, 0.90, rasante);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(a - 0.5, 0.0, b - 0.5) * 0.16);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
