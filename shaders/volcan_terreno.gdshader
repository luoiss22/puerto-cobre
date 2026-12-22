shader_type spatial;

// Suelo de Isla Brasa. UV2.x = distancia a la carretera en "metros de avenida" (la calzada
// llega a 7). COLOR: r = colada de lava, g = cafetal, b = explanada de Los Hervideros,
// a = cala de arena negra.
uniform sampler2D asphalt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// Suelos de la ladera: ceniza negra gruesa, escoria roja, pedregal seco y corte de roca
uniform sampler2D picon : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D escoria : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pedregal : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D corte : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float sea_level = -1.6;
uniform vec2 vent = vec2(150.0, 1285.0);
// El Cerrito: centro (x, z) y radio. Es un cono de escoria, rojizo y casi sin pasto
// La Caldera: radio donde empieza la pared por dentro, radio del piso y nivel del piso
uniform vec3 caldera = vec3(143.0, 106.0, 111.6);
uniform sampler2D paving : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 cinder = vec3(324.0, 1606.0, 88.0);
// Distancia a la calle por pixel: textura de 1 m que cubre road_rect (origen x, z, ancho, largo)
uniform sampler2D road_map : filter_linear, repeat_disable;
uniform vec4 road_rect = vec4(0.0, 0.0, 1.0, 1.0);
varying vec3 world_position;
varying vec3 world_normal;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(i + vec2(1.0, 0.0)), u.x), mix(grain(i + vec2(0.0, 1.0)), grain(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wp = world_position;
	vec2 road_uv = (wp.xz - road_rect.xy + 0.5) / road_rect.zw;
	// Distancia con signo: el eje queda en medio y las rayas no se rompen entre texel y texel
	vec2 road_sample = texture(road_map, road_uv).rg;
	float d = road_sample.r;
	float signed_d = road_sample.g;
	float lava = COLOR.r;
	float coffee = COLOR.g;
	float pad = COLOR.b;
	float cove = COLOR.a;
	float slope = 1.0 - clamp(world_normal.y, 0.0, 1.0);
	float fade = 1.0 - smoothstep(45.0, 140.0, length(VERTEX));
	// Manchas grandes para que ninguna textura se repita a la vista
	float patch = noise(wp.xz / 47.0) * 0.6 + noise(wp.xz / 13.0) * 0.4;

	// Monte bajo de la falda: verde tropical más oscuro que el pasto de la ciudad
	vec3 lawn = texture(grass, wp.xz / 5.0).rgb * mix(0.78, 1.05, texture(grass, wp.xz / 41.0).g);
	lawn *= mix(vec3(0.78, 0.98, 0.7), vec3(0.95, 0.92, 0.66), smoothstep(0.55, 0.85, patch));
	// Conforme sube, el pasto deja ver el pedregal y se abre en manchones de ceniza negra
	float seco = smoothstep(14.0, 78.0, wp.y + (patch - 0.5) * 46.0);
	vec3 stony = mix(texture(pedregal, wp.xz / 4.6).rgb, texture(pedregal, wp.xz / 19.0).rgb, 0.4) * vec3(0.62, 0.55, 0.47);
	lawn = mix(lawn, lawn * vec3(1.05, 0.86, 0.58), seco * 0.7);
	lawn = mix(lawn, stony, seco * mix(0.45, 0.95, smoothstep(0.35, 0.62, noise(wp.xz / 7.0 + 41.0))));
	vec3 cinders = mix(texture(picon, wp.xz / 3.4).rgb, texture(picon, wp.xz / 15.0).rgb, 0.35) * vec3(0.72, 0.7, 0.74);
	float drift = noise(wp.xz / 34.0 + 9.0) * 0.62 + noise(wp.xz / 8.5 + 3.0) * 0.38;
	lawn = mix(lawn, cinders, smoothstep(0.58, 0.68, drift + seco * 0.14) * smoothstep(12.0, 34.0, wp.y));

	// Basalto: roca proyectada de lado en las laderas, gris casi negro
	vec3 side_rock = texture(rock, vec2(wp.x + wp.z, wp.y) / 9.0).rgb;
	vec3 top_rock = texture(rock, wp.xz / 9.0).rgb;
	vec3 basalt = mix(top_rock, side_rock, smoothstep(0.3, 0.7, slope));
	basalt = vec3(dot(basalt, vec3(0.33))) * vec3(0.46, 0.44, 0.45);

	// Escoria y ceniza de la cima: café rojizo sin vegetación
	vec3 scoria = mix(texture(escoria, wp.xz / 4.2).rgb, texture(escoria, wp.xz / 23.0).rgb, 0.4) * vec3(1.02, 0.94, 0.9);
	scoria = mix(scoria, cinders, smoothstep(0.6, 0.72, drift) * 0.85);
	// La pared del cráter sigue siendo escoria rojiza, con poca roca a la vista
	scoria = mix(scoria, basalt * 1.25, smoothstep(0.5, 0.85, slope) * 0.55);

	vec3 ground = mix(lawn, basalt, smoothstep(0.42, 0.68, slope));
	// Barrancas: el pasto se pierde más arriba en las laderas que miran al viento
	float ash = smoothstep(80.0, 122.0, wp.y + (patch - 0.5) * 22.0);
	ground = mix(ground, scoria, ash);
	// Adentro del cráter: pared de basalto en capas, con vetas de óxido y azufre, y piso de
	// adoquín negro que se vuelve ceniza al pie de la pared
	float from_vent = length(wp.xz - vent);
	float inside = 1.0 - smoothstep(caldera.x - 3.0, caldera.x + 5.0, from_vent + (patch - 0.5) * 5.0);
	if (inside > 0.0) {
		float layer = wp.y / 3.4 + noise(wp.xz / 11.0) * 1.3;
		vec3 wall = basalt * mix(0.82, 1.3, grain(vec2(floor(layer), 3.0)));
		wall *= mix(0.6, 1.0, smoothstep(0.0, 0.14, abs(fract(layer) - 0.5) * 2.0));
		wall = mix(wall, vec3(0.34, 0.16, 0.1), smoothstep(0.6, 0.85, noise(vec2(atan(wp.z - vent.y, wp.x - vent.x) * 9.0, wp.y / 26.0))) * 0.5);
		wall = mix(wall, vec3(0.62, 0.54, 0.2), smoothstep(0.8, 0.95, noise(vec2(atan(wp.z - vent.y, wp.x - vent.x) * 13.0, wp.y / 12.0) + 31.0)) * 0.4);
		vec3 dust = vec3(dot(texture(sand, wp.xz / 5.0).rgb, vec3(0.33))) * vec3(0.5, 0.45, 0.42);
		vec3 stones = texture(paving, wp.xz / 3.4).rgb * vec3(1.35, 1.3, 1.28) * mix(0.85, 1.1, noise(wp.xz / 7.0));
		vec3 plaza = mix(stones, dust, smoothstep(caldera.y - 9.0, caldera.y - 1.0, from_vent + (patch - 0.5) * 8.0));
		vec3 inner = mix(plaza, wall, smoothstep(0.12, 0.35, slope));
		// La repisa de arriba, bajo el filo, sigue siendo escoria
		inner = mix(inner, scoria, smoothstep(caldera.y + 8.0, caldera.y + 16.0, from_vent) * (1.0 - smoothstep(0.12, 0.35, slope)));
		ground = mix(ground, inner, inside);
	}
	float cone_scoria = 1.0 - smoothstep(cinder.z * 0.55, cinder.z * 0.95, length(wp.xz - cinder.xy) + (patch - 0.5) * 18.0);
	ground = mix(ground, scoria * vec3(1.15, 0.95, 0.88), cone_scoria);

	// Cafetal: hileras de matas que siguen las curvas de nivel, con tierra rojiza entre ellas
	float row_phase = length(wp.xz - vent) / 2.4 + noise(wp.xz / 9.0) * 0.6;
	float rows = smoothstep(0.25, 0.5, abs(fract(row_phase) - 0.5) * 2.0);
	vec3 bush = texture(grass, wp.xz / 2.3).rgb * vec3(0.48, 0.74, 0.36);
	vec3 soil = texture(sand, wp.xz / 4.0).rgb * vec3(0.55, 0.36, 0.26);
	vec3 farm = mix(bush, soil, rows * 0.75);
	farm = mix(farm, basalt * 1.3, smoothstep(0.45, 0.7, slope));
	ground = mix(ground, farm, smoothstep(0.15, 0.6, coffee));

	// Malpaís: lava vieja, negra, en bloques, con óxido rojizo y algún liquen
	vec3 flow = texture(rock, wp.xz / 4.3).rgb * 0.5 + texture(rock, wp.xz / 17.0).rgb * 0.5;
	flow = vec3(dot(flow, vec3(0.33))) * vec3(0.27, 0.25, 0.26);
	float crack = smoothstep(0.03, 0.0, abs(noise(wp.xz / 2.1) - 0.5));
	flow *= 1.0 - 0.45 * crack;
	flow = mix(flow, vec3(0.32, 0.19, 0.14), smoothstep(0.62, 0.8, noise(wp.xz / 6.0)) * 0.6);
	flow = mix(flow, vec3(0.38, 0.42, 0.3), smoothstep(0.7, 0.9, noise(wp.xz / 3.3 + 17.0)) * 0.35);
	ground = mix(ground, flow, smoothstep(0.25, 0.7, lava));

	// Explanada de Los Hervideros: grava compactada clara, a la espera de la planta
	vec3 gravel = texture(sand, wp.xz / 5.0).rgb * vec3(0.72, 0.68, 0.62);
	gravel *= mix(0.92, 1.04, grain(floor(wp.xz * 0.7)));
	ground = mix(ground, gravel, smoothstep(0.3, 0.8, pad) * (1.0 - smoothstep(0.35, 0.55, slope)));

	// Arena negra en toda la orilla baja, más ancha en las calas
	// Arena negra: gris carbón con grano y algo de café, más clara que el asfalto para no confundirse
	vec3 black_sand = vec3(dot(texture(sand, wp.xz / 4.0).rgb, vec3(0.33))) * vec3(0.44, 0.41, 0.39);
	black_sand *= mix(0.82, 1.18, noise(wp.xz * 2.3)) * mix(0.9, 1.08, noise(wp.xz / 9.0));
	// Franja mojada junto al agua
	black_sand *= mix(0.72, 1.0, smoothstep(sea_level + 0.1, sea_level + 0.9, wp.y));
	// La orilla de la arena ondula con el ruido para que no quede un renglón parejo
	float shore_top = mix(sea_level + 1.9, sea_level + 3.0, cove) + (noise(wp.xz / 6.0) - 0.5) * 0.8;
	// La Caleta: la arena sube hasta el malecón
	float bearing = atan(wp.z - 1270.0, wp.x - 170.0);
	shore_top += 2.7 * smoothstep(2.09, 2.15, bearing) * (1.0 - smoothstep(2.37, 2.44, bearing));
	ground = mix(black_sand, ground, smoothstep(shore_top - 1.0, shore_top + 0.8, wp.y));
	// Bajo el agua la arena se oscurece todavía más
	ground = mix(ground, black_sand * vec3(0.6, 0.72, 0.74), 1.0 - smoothstep(sea_level - 0.6, sea_level + 0.2, wp.y));

	// Donde el camino muerde el cerro queda a la vista la roca en capas
	float cut = smoothstep(9.3, 10.4, d) * (1.0 - smoothstep(12.2, 13.8, d)) * smoothstep(0.05, 0.11, slope) * smoothstep(12.0, 24.0, wp.y) * (1.0 - inside);
	vec3 strata = texture(corte, vec2((wp.x + wp.z) / 6.0, -wp.y / 4.4)).rgb;
	strata = mix(strata, vec3(dot(strata, vec3(0.33))), 0.45) * vec3(0.6, 0.54, 0.52);
	ground = mix(ground, strata, cut * smoothstep(0.25, 0.5, noise(wp.xz / 5.0 + 7.0) + 0.12));

	vec3 tint = ground;
	if (d < 12.0) {
		float aa = clamp(fwidth(d), 0.02, 0.4);
		vec3 road = texture(asphalt, wp.xz / 7.0).rgb * vec3(0.62, 0.63, 0.67);
		road *= mix(0.92, 1.04, grain(floor(wp.xz * 0.5)));
		// Acotamiento de grava volcánica, sin banqueta
		vec3 shoulder = mix(black_sand * 1.25, ground, 0.35);
		float side = smoothstep(6.92, 7.08, d);
		float outer = smoothstep(8.4, 9.4, d);
		tint = mix(road, mix(shoulder, ground, outer), side);
		// Doble línea amarilla continua: en el volcán no se rebasa
		float center = (1.0 - smoothstep(0.07, 0.07 + aa, abs(abs(signed_d) - 0.2))) * fade * step(d, 1.2);
		float edge = (1.0 - smoothstep(0.07, 0.07 + aa, abs(d - 6.35))) * fade;
		tint = mix(tint, vec3(0.93, 0.74, 0.22), center * (1.0 - side) * 0.9);
		tint = mix(tint, vec3(0.9, 0.9, 0.86), edge * (1.0 - side) * 0.85);
	}
	vec3 bump = texture(grass_relief, wp.xz / 5.0).rgb * 2.0 - 1.0;
	float on_grass = (1.0 - smoothstep(0.3, 0.55, slope)) * (1.0 - ash) * (1.0 - seco * 0.7) * (1.0 - lava) * smoothstep(9.0, 11.0, d);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(bump.x, 0.0, -bump.y) * 0.4 * on_grass);
	ALBEDO = tint;
	ROUGHNESS = mix(0.92, 0.75, lava);
}
