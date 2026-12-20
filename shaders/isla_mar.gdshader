shader_type spatial;
render_mode cull_disabled;

// Mar abierto alrededor de Puerto Cobre y de Isla Plata.
// shore guarda la profundidad (0 en la orilla, 1 a diez metros o más) en el rectángulo region.
uniform sampler2D shore : filter_linear, repeat_disable;
uniform vec4 region = vec4(-560.0, -560.0, 2120.0, 1120.0);
uniform vec3 shallow : source_color = vec3(0.16, 0.56, 0.55);
uniform vec3 deep : source_color = vec3(0.02, 0.17, 0.27);
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	vec2 uv = (p - region.xy) / region.zw;
	float depth = 1.0;
	if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
		depth = texture(shore, uv).r;
	}
	float a = sin(p.x * 0.11 + p.y * 0.05 + TIME * 1.1);
	float b = cos(p.x * 0.047 - p.y * 0.13 + TIME * 0.8);
	float c = sin(p.x * 0.31 - p.y * 0.27 + TIME * 2.3);
	float wave = a + b + c * 0.4;
	vec3 tint = mix(shallow, deep, smoothstep(0.0, 0.7, depth));
	// Espuma en la línea de la orilla, que avanza y retrocede
	float surf = 1.0 - smoothstep(0.0, 0.07 + 0.03 * sin(TIME * 0.9 + p.x * 0.05), depth);
	float far = 1.0 - smoothstep(60.0, 220.0, length(VERTEX));
	tint = mix(tint, vec3(0.86, 0.92, 0.9), surf * (0.55 + 0.25 * c) * far);
	float glint = smoothstep(1.75, 2.2, wave) * (1.0 - smoothstep(30.0, 160.0, length(VERTEX)));
	ALBEDO = tint * (1.0 + 0.06 * wave) + vec3(0.35, 0.45, 0.45) * glint;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(a * 0.06 + c * 0.03, 0.0, b * 0.07));
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
}
