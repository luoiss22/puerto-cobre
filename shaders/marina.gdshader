shader_type spatial;

void fragment() {
	vec2 p = UV * vec2(69.0, 89.0);
	float a = sin(p.x * 1.9 + p.y * 0.86 + TIME * 1.7);
	float b = cos(p.x * 0.83 - p.y * 3.2 + TIME * 1.2);
	float wave = a + b;
	float depth_mix = smoothstep(0.0, 10.0, min(min(p.x, 69.0-p.x), min(p.y, 89.0-p.y)));
	vec3 tint = mix(vec3(0.065, 0.53, 0.51), vec3(0.016, 0.20, 0.29), depth_mix);
	float glint = smoothstep(1.68, 1.99, wave) * (1.0 - smoothstep(35.0, 110.0, length(VERTEX)));
	ALBEDO = tint * (1.0 + 0.09 * wave) + vec3(0.45, 0.58, 0.53) * glint;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(a * 0.08, 0.0, b * 0.09));
	ROUGHNESS = 0.32;
}
