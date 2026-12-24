shader_type spatial;

// Suelo de la tierra nueva de Puerto Cobre. COLOR: r = playa, g = campo del valle, b = borde de roca, a = jardín regado
uniform sampler2D paving : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D losa : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D strata : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// Por pixel: r = distancia a la calle, g = la misma con signo, b = piso (0 asfalto, 1 tierra, 2 empedrado, 3 losa)
uniform sampler2D road_map : filter_linear, repeat_disable;
uniform vec4 road_rect = vec4(0.0, 0.0, 1.0, 1.0);
// Metros por punto de road_map
uniform float road_step = 1.0;
uniform float sea_level = -1.6;
varying vec3 world_position;
varying vec3 world_normal;

#include "res://shaders/colonial_suelo.gdshaderinc"

#include "res://shaders/rodada.gdshaderinc"

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wp = world_position;
	vec2 p = wp.xz;
	float dist = length(VERTEX);
	float slope = 1.0 - clamp(world_normal.y, 0.0, 1.0);
	float ancho = mota(p / 58.0) * 0.6 + mota(p / 15.0) * 0.4;
	float medio = mota(p / 5.0 + 7.0);

	// Pasto de costa: verde apagado con manchones secos y de tierra
	vec3 verde = texture(grass, p / 5.0).rgb * mix(0.72, 1.02, texture(grass, p / 43.0).g);
	vec3 seco = vec3(dot(verde, vec3(0.3333))) * vec3(1.30, 1.10, 0.66);
	vec3 tierra = texture(sand, p / 5.5).rgb;
	tierra = mix(tierra, vec3(dot(tierra, vec3(0.3333))), 0.5) * vec3(0.60, 0.53, 0.43);
	vec3 suelo = mix(verde * vec3(0.80, 0.94, 0.66), seco * 0.92, smoothstep(0.46, 0.82, ancho) * 0.75);
	suelo = mix(suelo, tierra, smoothstep(0.66, 0.84, ancho * 0.6 + medio * 0.4) * 0.8);

	// Césped cortado de las casas, con las franjas de la podadora
	float barrio = smoothstep(0.40, 0.60, min(COLOR.g, COLOR.a) + (medio - 0.5) * 0.3);
	float regado = smoothstep(0.35, 0.65, COLOR.a + (medio - 0.5) * 0.25) * (1.0 - barrio);
	// En las huertas del pueblo el pasto crece sin podadora: manchado, no a rayas
	float pueblo = 1.0 - smoothstep(0.0, 6.0, max(abs(p.x + 511.0) - 60.0, abs(p.y - 145.0) - 88.0));
	float corte = mix(mix(0.90, 1.06, step(0.5, fract((p.x + p.y) / 3.6)) * (1.0 - smoothstep(50.0, 140.0, dist))), mix(0.72, 1.18, medio), pueblo);
	vec3 cesped = mix(verde * vec3(0.62, 0.95, 0.42), seco * 0.9, pueblo * smoothstep(0.45, 0.75, ancho) * 0.6) * corte;
	suelo = mix(suelo, cesped, regado * (1.0 - COLOR.b * 0.6));

	// Campo del valle: parcelas con distinto cultivo y sus surcos
	vec2 giro = vec2(p.x * 0.94 - p.y * 0.34, p.x * 0.34 + p.y * 0.94);
	vec2 lote = floor(giro / vec2(58.0, 42.0));
	// La misma cuenta está en scripts/campo_valle.gd, para que las matas caigan en su parcela
	float suerte = fract(lote.x * 0.37 + lote.y * 0.61 + lote.x * lote.y * 0.23);
	vec2 q = abs(fract(giro / vec2(58.0, 42.0)) - 0.5) * vec2(58.0, 42.0);
	float lindero = 1.0 - smoothstep(0.8, 2.2, min(29.0 - q.x, 21.0 - q.y));
	float surco = abs(fract((suerte > 0.5 ? giro.x : giro.y) / 2.6) - 0.5) * 2.0;
	vec3 siembra = suerte < 0.34 ? mix(tierra * vec3(1.12, 1.0, 0.84), seco, 0.35) : (suerte < 0.68 ? mix(tierra, verde, 0.45) * vec3(0.92, 0.94, 0.66) : tierra * vec3(1.18, 0.88, 0.70));
	siembra *= mix(1.0, mix(0.80, 1.06, smoothstep(0.25, 0.65, surco)), 1.0 - smoothstep(60.0, 190.0, dist));
	siembra = mix(siembra, verde * 0.62, lindero);
	suelo = mix(suelo, siembra, smoothstep(0.35, 0.65, COLOR.g + (medio - 0.5) * 0.2) * (1.0 - smoothstep(0.03, 0.09, slope)) * (1.0 - barrio));

	// Las últimas parcelas se deshacen antes de las posadas de la playa.
	suelo = mix(suelo, mix(tierra, seco, medio), smoothstep(307.0, 337.0, p.y + 9.0 * medio) * (1.0 - smoothstep(-622.0, -585.0, p.x)));

	// Barrio: tierra barrida con laja suelta, y pasto pisado donde nadie camina
	vec3 lajas = texture(losa, p / 6.4).rgb;
	lajas = mix(vec3(dot(lajas, vec3(0.3333))), lajas, 0.5) * vec3(0.98, 0.92, 0.80);
	vec3 pisado = tierra * mix(1.18, 1.42, medio);
	pisado = mix(pisado, lajas, smoothstep(0.50, 0.60, mota(p / 9.0 + 31.0)) * 0.8);
	pisado = mix(pisado, verde * vec3(0.70, 0.86, 0.50), smoothstep(0.55, 0.72, mota(p / 7.0 + 90.0)) * 0.85);
	suelo = mix(suelo, pisado, barrio);

	// Roca en capas donde el terreno se para: arenisca clara con vetas
	vec3 lado = mix(texture(strata, vec2(p.x + 1.7, -wp.y * 1.25) / 7.5).rgb, texture(strata, vec2(p.y, -wp.y * 1.25) / 7.5).rgb, smoothstep(0.3, 0.7, abs(world_normal.x) / max(0.001, abs(world_normal.x) + abs(world_normal.z))));
	vec3 bloque = texture(rock, vec2(p.x + p.y, wp.y) / 11.0).rgb;
	vec3 pena = mix(vec3(dot(lado, vec3(0.3333))), vec3(dot(bloque, vec3(0.3333))), 0.35) * vec3(1.22, 1.06, 0.86);
	float capa = wp.y / 3.1 + mota(p / 19.0) * 1.4;
	pena *= mix(0.80, 1.12, fract(sin(floor(capa) * 91.7) * 437.5)) * mix(0.80, 1.0, smoothstep(0.0, 0.18, abs(fract(capa) - 0.5) * 2.0));
	pena = mix(pena, pena * vec3(1.02, 0.80, 0.62), smoothstep(0.5, 0.8, mota(vec2(p.x + p.y, wp.y) / 13.0)) * 0.6);
	// Escurrimientos oscuros y la franja mojada junto al agua
	pena *= mix(0.42, 1.0, smoothstep(sea_level + 0.3, sea_level + 3.4 + medio * 1.6, wp.y));
	float a_plomo = smoothstep(0.20, 0.36, slope + (medio - 0.5) * 0.08);
	suelo = mix(suelo, mix(tierra, pena, 0.45), COLOR.b * (1.0 - COLOR.r) * smoothstep(0.3, 0.7, medio) * 0.7);
	suelo = mix(suelo, pena, a_plomo);

	// Playa: arena clara, mojada en la orilla
	vec3 arena = texture(sand, p / 4.4).rgb;
	arena = mix(arena, vec3(dot(arena, vec3(0.3333))), 0.35) * vec3(1.34, 1.20, 0.96) * mix(0.92, 1.06, medio);
	arena *= mix(0.58, 1.0, smoothstep(sea_level + 0.1, sea_level + 1.0, wp.y));
	float orilla = smoothstep(0.38, 0.52, COLOR.r + (medio - 0.5) * 0.5 + (mota(p * 1.3) - 0.5) * 0.12);
	orilla = max(orilla, 1.0 - smoothstep(sea_level + 0.5, sea_level + 1.8, wp.y + (medio - 0.5)));
	suelo = mix(suelo, arena, orilla * (1.0 - a_plomo));
	suelo = mix(suelo, arena * vec3(0.62, 0.78, 0.80), 1.0 - smoothstep(sea_level - 0.8, sea_level + 0.1, wp.y));

	vec3 tint = suelo;
	float rough = 0.94;
	vec2 rel = texture(relief, p / 5.0).xy * 2.0 - 1.0;
	rel *= (1.0 - a_plomo) * (1.0 - orilla) * 0.8;
	vec3 road = texture(road_map, ((p - road_rect.xy) / road_step + 0.5) / road_rect.zw).rgb;
	float d = road.r;
	// El tipo de piso no se mezcla: entre asfalto (0) y empedrado (2) saldría una orilla de tierra (1)
	vec2 tq = (p - road_rect.xy) / road_step;
	ivec2 t0 = ivec2(floor(tq));
	vec2 tf = tq - vec2(t0);
	ivec2 tope = textureSize(road_map, 0) - 1;
	vec2 e0 = texelFetch(road_map, clamp(t0, ivec2(0), tope), 0).gb;
	vec2 e1 = texelFetch(road_map, clamp(t0 + ivec2(1, 0), ivec2(0), tope), 0).gb;
	vec2 e2 = texelFetch(road_map, clamp(t0 + ivec2(0, 1), ivec2(0), tope), 0).gb;
	vec2 e3 = texelFetch(road_map, clamp(t0 + ivec2(1, 1), ivec2(0), tope), 0).gb;
	vec4 pisos = vec4(e0.y, e1.y, e2.y, e3.y);
	// En los cruces grandes el mapa trae 9 en lugar de la distancia: sin raya amarilla
	float con_raya = step(max(max(e0.x, e1.x), max(e2.x, e3.x)), 5.0);
	vec4 peso = vec4((1.0 - tf.x) * (1.0 - tf.y), tf.x * (1.0 - tf.y), (1.0 - tf.x) * tf.y, tf.x * tf.y);
	vec4 suma = vec4(dot(peso, step(abs(pisos), vec4(0.5))), dot(peso, step(abs(pisos - 1.0), vec4(0.5))), dot(peso, step(abs(pisos - 2.0), vec4(0.5))), dot(peso, step(abs(pisos - 3.0), vec4(0.5))));
	if (max(max(pisos.x, pisos.y), max(pisos.z, pisos.w)) - min(min(pisos.x, pisos.y), min(pisos.z, pisos.w)) > 0.5) {
		// En la unión se promedian dieciséis puntos, para que la orilla salga curva y no en escalones
		vec2 f2 = tf * tf;
		vec2 f3 = f2 * tf;
		vec4 wx = vec4(1.0 - 3.0 * tf.x + 3.0 * f2.x - f3.x, 4.0 - 6.0 * f2.x + 3.0 * f3.x, 1.0 + 3.0 * tf.x + 3.0 * f2.x - 3.0 * f3.x, f3.x) / 6.0;
		vec4 wy = vec4(1.0 - 3.0 * tf.y + 3.0 * f2.y - f3.y, 4.0 - 6.0 * f2.y + 3.0 * f3.y, 1.0 + 3.0 * tf.y + 3.0 * f2.y - 3.0 * f3.y, f3.y) / 6.0;
		suma = vec4(0.0);
		for (int fy = 0; fy < 4; fy++) {
			for (int fx = 0; fx < 4; fx++) {
				float piso = texelFetch(road_map, clamp(t0 + ivec2(fx - 1, fy - 1), ivec2(0), tope), 0).b;
				suma += wx[fx] * wy[fy] * step(abs(vec4(piso) - vec4(0.0, 1.0, 2.0, 3.0)), vec4(0.5));
			}
		}
	}
	road.b = suma.x >= max(suma.y, max(suma.z, suma.w)) ? 0.0 : (suma.y >= max(suma.z, suma.w) ? 1.0 : (suma.z >= suma.w ? 2.0 : 3.0));
	if (d < 12.0) {
		float cerca = 1.0 - smoothstep(45.0, 150.0, dist);
		float aa = clamp(fwidth(d), 0.02, 0.4);
		vec3 via;
		vec2 via_rel = vec2(0.0);
		float via_rough = 0.9;
		if (road.b > 2.5) {
			vec3 c = texture(losa, p / 4.8).rgb;
			via = mix(vec3(dot(c, vec3(0.3333))), c, 0.6) * vec3(1.12, 1.07, 0.98) * mix(0.88, 1.05, medio);
			via *= mix(1.0, 0.7, smoothstep(6.2, 6.5, d));
		} else if (road.b > 1.5) {
			// El desfase evita la zona norte que colonial_suelo pinta de asfalto
			via = calle(p - vec2(1000.0, 1000.0), min(d, 7.0), 6, dist, via_rel, via_rough);
		} else if (road.b > 0.5) {
			float huella = 1.0 - smoothstep(0.5, 1.5, abs(d - 3.0));
			via = texture(sand, p / 4.0).rgb * vec3(0.86, 0.72, 0.54) * mix(0.86, 1.10, huella) * mix(0.88, 1.06, medio);
			via = rodada(p, d, via, seco, medio);
			via = mix(via, seco * 0.9, (1.0 - smoothstep(0.3, 1.3, d)) * smoothstep(0.4, 0.7, medio) * 0.7);
		} else {
			vec3 c = texture(paving, p / 7.5).rgb;
			via = mix(c, vec3(dot(c, vec3(0.3333))) * vec3(1.03, 1.0, 0.97), 0.8) * mix(1.0, 1.12, ancho);
			float centro = (1.0 - smoothstep(0.08, 0.08 + aa, abs(abs(road.g) - 0.22))) * step(d, 0.2 + road_step) * cerca * con_raya;
			float raya = (1.0 - smoothstep(0.08, 0.08 + aa, abs(d - 6.3))) * cerca;
			// En las bocacalles se interrumpe la raya de la orilla
			if (raya > 0.01) {
				for (int k = 0; k < 4; k++) {
					vec2 paso = vec2(k < 2 ? (k == 0 ? 2.4 : -2.4) : 0.0, k < 2 ? 0.0 : (k == 2 ? 2.4 : -2.4));
					vec3 junto = texture(road_map, ((p + paso - road_rect.xy) / road_step + 0.5) / road_rect.zw).rgb;
					raya *= junto.b > 0.4 && junto.r < 7.0 ? 0.0 : 1.0;
				}
			}
			via = mix(via, vec3(0.78, 0.55, 0.14), centro * 0.8);
			via = mix(via, vec3(0.80, 0.79, 0.74), raya * 0.7);
		}
		float borde = road.b > 0.5 && road.b < 1.5 ? smoothstep(5.6, 7.6, d + (medio - 0.5) * 1.6) : smoothstep(6.92, 7.1, d);
		vec3 hombro = mix(tierra * 1.1, suelo, smoothstep(8.0, 9.8, d + (medio - 0.5) * 1.4));
		tint = mix(via, hombro, borde);
		rel = mix(via_rel, rel * smoothstep(8.0, 10.0, d), borde);
		rough = mix(via_rough, rough, borde);
	}
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(rel.x, 0.0, -rel.y) * 0.4 * (1.0 - smoothstep(60.0, 160.0, dist)));
	ALBEDO = tint;
	ROUGHNESS = rough;
}
