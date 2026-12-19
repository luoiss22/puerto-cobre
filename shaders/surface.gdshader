shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform bool asphalt = false;
uniform bool sidewalk = false;
uniform sampler2D paving : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D matte : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_meters = 0.0;
uniform float road_pitch = 52.0;
uniform float city_limit = 208.0;
uniform float road_half = 7.0;
uniform float crosswalk_offset = 8.8;
uniform vec4 lane_paint : source_color = vec4(0.902, 0.780, 0.525, 1.0);
uniform vec4 crossing_paint : source_color = vec4(0.875, 0.856, 0.789, 1.0);
varying vec3 world_position;
// Color del terreno fuera de la calzada en cada barrio de StreetPlan; el 11 es el concreto del dren
const vec3 DISTRICTS[12] = {
	vec3(0.5), vec3(0.54, 0.25, 0.13), vec3(0.35, 0.32, 0.29), vec3(0.20, 0.32, 0.12),
	vec3(0.82, 0.61, 0.32), vec3(0.12, 0.30, 0.18), vec3(0.80, 0.76, 0.68), vec3(0.40, 0.41, 0.20),
	vec3(0.58, 0.45, 0.34), vec3(0.42, 0.41, 0.39), vec3(0.20, 0.40, 0.15), vec3(0.62, 0.61, 0.57)
};

float grain(vec3 point) {
	return fract(sin(dot(point, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float paint_fade(vec3 view_vertex) {
	return 1.0 - smoothstep(35.0, 90.0, length(view_vertex));
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 tint = base_color.rgb;
	ROUGHNESS = 0.87;
	if (tile_meters > 0.0) {
		vec2 uv = world_position.xz / tile_meters;
		tint = texture(paving, uv).rgb;
		vec2 slope = texture(relief, uv).xy * 2.0 - 1.0;
		NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(slope.x, 0.0, -slope.y) * 0.52);
		ROUGHNESS = clamp(texture(matte, uv).r, 0.46, 0.96);
	} else {
		float fine = grain(floor(world_position * 7.0));
		float broad = grain(floor(world_position * 2.0));
		tint *= mix(0.97, 1.03, fine) * mix(0.98, 1.02, broad);
	}
	if (sidewalk) {
		// El borde inclinado de la banqueta lleva UV2.x = 1 (CityTerrain.sidewalk)
		if (UV2.x > 0.5) {
			tint *= vec3(0.81, 0.62, 0.30);
		}
	}
	if (asphalt && UV2.y > 0.01) {
		// La distancia al eje de cada curva se calcula al construir la ciudad.
		float d = UV2.x;
		float aa = clamp(fwidth(d), 0.035, 0.38);
		int zone = clamp(int(UV2.y + 0.5), 0, 11);
		vec3 district = DISTRICTS[zone];
		if (zone == 9 && UV.x > 0.01) {
			// Taludes del dren: concreto con juntas cada 4 m
			float slab = abs(fract(world_position.x / 4.0 + 0.5) - 0.5);
			vec3 concrete = DISTRICTS[11] * (1.0 - 0.25 * (1.0 - smoothstep(0.0, 0.02, slab)));
			district = mix(district, concrete, clamp(UV.x, 0.0, 1.0));
		}
		vec3 shoulder = mix(vec3(0.65, 0.56, 0.39), district, smoothstep(8.85, 9.15, d));
		vec3 road = tint * vec3(0.68, 0.76, 0.82);
		if (zone == 6) {
			// Empedrado del centro histórico: hileras de piedra con juntas oscuras
			vec2 stone = world_position.xz * vec2(2.4, 3.2);
			stone.x += mod(floor(stone.y), 2.0) * 0.5;
			vec2 joint = abs(fract(stone) - 0.5);
			float gap = smoothstep(0.40, 0.47, max(joint.x, joint.y));
			float shade = grain(floor(vec3(stone, 0.0)));
			road = mix(vec3(0.46, 0.41, 0.36) * (0.82 + 0.3 * shade), vec3(0.22, 0.19, 0.17), gap * paint_fade(VERTEX));
		}
		float outside = smoothstep(6.85, 7.15, d);
		tint = mix(road, shoulder * (0.55 + 0.95 * tint.r), outside);
		float edge = 1.0 - smoothstep(0.08, 0.08 + aa, abs(d - 6.3));
		float center = 1.0 - smoothstep(0.11, 0.11 + aa, d);
		float paint = (1.0 - smoothstep(45.0, 130.0, length(VERTEX))) * (zone == 6 ? 0.0 : 1.0);
		tint = mix(tint, crossing_paint.rgb, edge * paint * 0.85);
		tint = mix(tint, lane_paint.rgb, center * paint * 0.82);
	} else if (asphalt) {
		// Coordenadas de la calzada, comunes a calles horizontales y verticales
		vec2 p = abs(world_position.xz);
		vec2 grid = min(round(p / road_pitch) * road_pitch, vec2(city_limit));
		vec2 delta = abs(p - grid);
		float across = min(delta.x, delta.y);
		float along = max(delta.x, delta.y);
		float gutter = smoothstep(road_half - 0.45, road_half + 0.12, across);
		float tracks = 1.0 - smoothstep(0.06, 0.46, abs(abs(across - 3.1) - 0.81));
		tint *= (1.0 - gutter * 0.42 - tracks * 0.13) * vec3(0.69, 0.77, 0.84);
		vec2 pixel = fwidth(world_position.xz);
		float aa = clamp(max(pixel.x, pixel.y) * 0.45, 0.005, 0.24);
		// El ruido de la pintura solo se necesita dentro de las franjas.
		float line = 0.0;
		float crossing = 0.0;
		if (across < 0.075 + aa && along > crosswalk_offset + 2.5 - aa) {
			float period = road_pitch / 7.0;
			float dash = abs(mod(along + period * 0.5, period) - period * 0.5) - 1.55;
			float edge = max(max(across - 0.075, dash), crosswalk_offset + 2.5 - along);
			line = 1.0 - smoothstep(-aa, aa, edge);
		} else if (abs(along - crosswalk_offset) < 1.04 + aa && max(p.x, p.y) < city_limit - road_half) {
			float stripe = abs(fract(across + 0.5) - 0.5) - 0.27;
			float edge = max(abs(along - crosswalk_offset) - 1.04, across - (road_half - 0.3));
			crossing = 1.0 - smoothstep(-aa, aa, max(stripe, edge));
		}
		if (line + crossing > 0.0) {
			float fine = grain(floor(world_position * 24.0));
			float paint = (0.77 + 0.19 * fine) * (1.0 - smoothstep(58.0, 135.0, length(VERTEX)));
			tint = mix(tint, lane_paint.rgb, paint * line);
			tint = mix(tint, crossing_paint.rgb, paint * crossing);
		}
	}
	ALBEDO = tint;
}
