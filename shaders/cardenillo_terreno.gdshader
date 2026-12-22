shader_type spatial;

// Suelo de Isla Cardenillo. La textura suelo guarda, metro a metro, cuánto hay de
// roca (r), arena (g), camino de tierra (b) y orilla de laguna (a).
uniform sampler2D suelo : filter_linear, repeat_disable;
uniform sampler2D pasto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pasto_seco : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roca : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arena : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grava : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pasto_relieve : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 region = vec4(960.0, 580.0, 440.0, 440.0);
uniform float sea_level = -1.6;
varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 p = world_position;
	vec4 capa = texture(suelo, (p.xz - region.xy) / region.zw);
	// Dos escalas mezcladas para que el pasto no se vea repetido
	float mancha = texture(pasto, p.xz / 61.0).g + texture(pasto_seco, p.xz / 23.0).r;
	vec3 hierba = texture(pasto, p.xz / 7.0).rgb * mix(0.8, 1.25, texture(pasto, p.xz / 37.0).g * 2.0) * vec3(1.0, 1.18, 0.95);
	vec3 seca = texture(pasto_seco, p.xz / 3.1).rgb * vec3(0.86, 0.92, 0.62);
	vec3 tint = mix(hierba, seca, smoothstep(0.62, 0.95, mancha) * 0.75);
	// Roca proyectada por los tres lados: los muros del tajo y del cenote son casi verticales
	vec3 w = pow(abs(world_normal), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 piedra = texture(roca, p.zy / 9.0).rgb * w.x + texture(roca, p.xz / 9.0).rgb * w.y + texture(roca, p.xy / 9.0).rgb * w.z;
	float ladera = smoothstep(0.24, 0.42, 1.0 - clamp(world_normal.y, 0.0, 1.0));
	tint = mix(tint, piedra, max(capa.r, ladera));
	tint = mix(tint, texture(arena, p.xz / 2.6).rgb, capa.g * (1.0 - ladera));
	tint = mix(tint, texture(grava, p.xz / 2.6).rgb, capa.b);
	tint = mix(tint, tint * vec3(0.55, 0.5, 0.42), capa.a * (1.0 - capa.b));
	// Franja mojada junto al mar y fondo oscuro bajo el agua
	float mojado = 1.0 - smoothstep(sea_level + 0.15, sea_level + 0.9, p.y + 0.35 * mancha);
	tint = mix(tint, tint * vec3(0.42, 0.44, 0.34), mojado * 0.85);
	vec3 bump = texture(pasto_relieve, p.xz / 5.0).rgb * 2.0 - 1.0;
	float suave = (1.0 - ladera) * (1.0 - capa.r) * (1.0 - capa.b);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(bump.x, 0.0, -bump.y) * 0.4 * suave);
	ALBEDO = tint;
	ROUGHNESS = mix(0.95, 0.5, mojado);
}
