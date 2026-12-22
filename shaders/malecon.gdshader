shader_type spatial;

// Mosaico del malecón: olas crema y turquesa a lo largo de la costa, hechas de piedra chica
uniform sampler2D piedra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float azar(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = world_position.xz;
	float lejos = length(VERTEX);
	float ola = p.x + 0.75 * sin(p.y * 0.62);
	float banda = abs(fract(ola / 3.0) - 0.5) * 2.0;
	float aa = clamp(fwidth(ola) * 0.7, 0.02, 0.4);
	float oscuro = smoothstep(0.5 - aa, 0.5 + aa, banda);
	vec3 crema = vec3(0.80, 0.74, 0.62);
	vec3 mar = vec3(0.17, 0.36, 0.37);
	vec3 tint = mix(crema, mar, oscuro);
	vec2 celda = p / 0.16;
	vec2 junta = abs(fract(celda) - 0.5);
	float cerca = 1.0 - smoothstep(10.0, 34.0, lejos);
	tint *= mix(1.0, 0.86 + 0.24 * azar(floor(celda)), cerca);
	tint *= 1.0 - 0.3 * smoothstep(0.41, 0.48, max(junta.x, junta.y)) * cerca;
	tint *= 0.72 + 0.62 * texture(piedra, p / 4.5).g;
	ALBEDO = tint;
	ROUGHNESS = mix(0.86, 0.68, oscuro);
}
