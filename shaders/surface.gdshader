shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform bool asphalt = false;
uniform bool sidewalk = false;
uniform sampler2D paving : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D matte : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_meters = 0.0;
uniform vec3 tono = vec3(1.0);
// Tiñe la textura: el pasto regado de los parques es más verde que el del campo
uniform vec3 tinte = vec3(1.0);
#include "res://shaders/colonial_suelo.gdshaderinc"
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

const vec2 DREN[5] = { vec2(118.0, -290.0), vec2(180.0, -292.0), vec2(260.0, -286.0), vec2(340.0, -292.0), vec2(410.0, -290.0) };

float hash2(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Distancia al eje del dren, sin los escalones de la malla de 2 m
float eje_dren(vec2 p) {
	float best = 1e6;
	for (int i = 0; i < 4; i++) {
		vec2 ab = DREN[i + 1] - DREN[i];
		float t = clamp(dot(p - DREN[i], ab) / dot(ab, ab), 0.0, 1.0);
		best = min(best, distance(p, DREN[i] + ab * t));
	}
	return best;
}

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
	vec3 llano = NORMAL;
	ROUGHNESS = 0.87;
	if (tile_meters > 0.0) {
		vec2 uv = world_position.xz / tile_meters;
		tint = texture(paving, uv).rgb * tono;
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
		if (zone == 9 && UV.y > 0.02) {
			// Dren del Cobre: todo el cauce es concreto colado, con el agua escurrida al centro
			vec2 q = world_position.xz;
			float e = eje_dren(q);
			float cerca = 1.0 - smoothstep(60.0, 160.0, length(VERTEX));
			float mancha = ruido(q * 0.22) * 0.55 + ruido(q * 0.9) * 0.3 + ruido(q * 5.0) * 0.15;
			vec3 colado = vec3(0.60, 0.585, 0.54) * mix(0.72, 1.12, mancha);
			float corte = abs(fract(q.x / 6.0) - 0.5) * 6.0;
			float largo = min(abs(e - 4.6), abs(e - 9.0));
			float junta = max(smoothstep(2.94, 2.98, corte), 1.0 - smoothstep(0.02, 0.07, largo));
			colado *= 1.0 - 0.38 * junta * cerca;
			// Escurrimientos en el talud y la marca de hasta donde subió la última crecida
			float talud = smoothstep(9.0, 9.8, e);
			colado *= 1.0 - 0.34 * talud * smoothstep(0.52, 0.85, ruido(vec2(q.x * 1.3, e * 0.12)));
			float nivel = world_position.y + (ruido(vec2(q.x * 0.5, 3.0)) - 0.5) * 0.35;
			colado = mix(colado, colado * vec3(0.60, 0.64, 0.52), (1.0 - smoothstep(-5.6, -5.2, nivel)) * talud);
			// Dos huellas de llanta a cada lado
			float huella = 1.0 - smoothstep(0.1, 0.5, abs(abs(e - 5.4) - 0.8));
			colado *= 1.0 - 0.16 * huella * ruido(vec2(q.x * 0.08, 7.0));
			float orilla = e + (ruido(q * 0.7) - 0.5) * 0.9;
			// En las rampas de los extremos el piso ya va seco
			float plano = smoothstep(5.2, 6.4, UV.y);
			float humedo = (1.0 - smoothstep(1.4, 3.2, orilla)) * plano;
			float agua = 1.0 - smoothstep(0.0, 0.25, orilla - 1.0 * plano + (1.0 - plano));
			colado *= 1.0 - 0.42 * humedo;
			colado = mix(colado, vec3(0.13, 0.20, 0.19), agua * 0.9);
			float dentro = smoothstep(0.25, 1.1, UV.y);
			float bajo = smoothstep(1.0, 3.0, UV.y);
			tint = mix(tint, colado, dentro);
			ROUGHNESS = mix(ROUGHNESS, mix(0.9, mix(0.55, 0.06, agua), humedo * bajo), dentro);
			SPECULAR = mix(0.5, 0.75, agua * bajo);
			if (agua > 0.0) {
				float onda = ruido(vec2(q.x * 1.1 + TIME * 1.6, q.y * 2.6)) - 0.5;
				NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(onda * 0.10, 0.0, onda * 0.07) * agua * bajo);
			}
		}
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
	if (colonial && (asphalt || sidewalk) && (max(abs(world_position.x), abs(world_position.z)) < ISLA || (world_position.z < -400.0 && world_position.x < 190.0) || (world_position.x < -400.0 && world_position.z < 460.0))) {
		// Empedrados, banquetas y patios de la isla grande (colonial_suelo.gdshaderinc)
		vec2 q = world_position.xz;
		vec2 rel = vec2(0.0);
		float rough = 0.9;
		float lejos = length(VERTEX);
		int zona = asphalt ? int(UV2.y + 0.5) : 0;
		bool dren = zona == 9 && UV.x > 0.01;
		if (sidewalk) {
			tint = banqueta(q, UV2.x, lejos, rel, rough);
		} else if (!dren) {
			float d = UV2.x;
			float cruce = 0.0;
			if (zona == 0) {
				vec2 aq = abs(q);
				vec2 al = abs(aq - min(round(aq / road_pitch) * road_pitch, vec2(city_limit)));
				d = min(al.x, al.y);
				float franja = abs(fract(d + 0.5) - 0.5);
				cruce = (1.0 - smoothstep(0.24, 0.28 + clamp(fwidth(d), 0.0, 0.2), franja)) * (1.0 - smoothstep(1.0, 1.08, abs(max(al.x, al.y) - crosswalk_offset))) * step(d, road_half - 0.4) * step(max(aq.x, aq.y), city_limit - road_half);
			}
			tint = calle(q, d, zona, lejos, rel, rough);
			tint = mix(tint, vec3(0.46, 0.44, 0.39), cruce * smoothstep(0.30, 0.62, mota(q * 2.3) * 0.6 + mota(q * 9.0) * 0.4) * 0.8 * (1.0 - smoothstep(60.0, 135.0, lejos)));
			if (zona > 0) {
				vec2 rt;
				vec3 patio = terreno(q, zona, rt);
				// Lejos la banqueta ya no se dibuja: aquí queda su color
				patio = mix(vec3(0.17, 0.16, 0.145), patio, smoothstep(9.0, 9.5, d));
				float borde = smoothstep(6.95, 7.5, d + (mota(q * 1.6) - 0.5) * 0.7);
				tint = mix(tint, patio, borde);
				rel = mix(rel, rt * 0.6, borde);
				rough = mix(rough, 0.95, borde);
			}
		}
		if (!dren) {
			NORMAL = normalize(llano + mat3(VIEW_MATRIX) * vec3(rel.x, 0.0, -rel.y) * (1.0 - smoothstep(20.0, 70.0, lejos)));
			ROUGHNESS = rough;
			SPECULAR = 0.35;
		}
	}
	ALBEDO = tint * tinte;
}
