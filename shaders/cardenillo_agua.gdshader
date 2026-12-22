shader_type spatial;
render_mode cull_disabled;

// Agua dulce de la isla: aljibe, escalera de agua, acequia, arroyo y laguna. Donde la
// superficie se inclina el agua corre y hace espuma.
uniform vec3 color : source_color = vec3(0.05, 0.26, 0.24);
uniform float corriente = 1.0;
varying vec3 world_position;
varying float caida;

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
	caida = 1.0 - abs(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y);
}

void fragment() {
	vec3 p = world_position;
	float t = TIME * corriente;
	float a = ruido(p.xz * 2.3 + vec2(t * 0.7, t * 0.45) + vec2(0.0, p.y * 3.0 + t * 4.0 * caida));
	float b = ruido(p.xz * 5.1 - vec2(t * 0.5, -t * 0.8) + vec2(p.y * 5.0 + t * 6.0 * caida, 0.0));
	float espuma = smoothstep(0.72, 1.05, (a + b) * 0.5 + caida * 1.3) * corriente;
	ALBEDO = mix(color * (0.85 + 0.3 * a), vec3(0.82, 0.90, 0.90), clamp(espuma, 0.0, 1.0));
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(a - 0.5, 0.0, b - 0.5) * 0.12);
	ROUGHNESS = mix(0.1, 0.5, clamp(espuma, 0.0, 1.0));
	SPECULAR = 0.6;
}
