shader_type spatial;

// Suelo de Isla Plata. UV2 = (distancia a la calle en "metros de avenida", barrio).
// La calzada mide 7 a cada lado del eje; la banqueta llega a 9.6.
uniform sampler2D asphalt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float sea_level = -1.6;
uniform vec3 district_x = vec3(850.0, 930.0, 1010.0);
uniform float district_z[6];
uniform vec4 district_rect = vec4(818.0, -172.0, 1050.0, 124.0);
varying vec3 world_position;
varying vec3 world_normal;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wp = world_position;
	float d = UV2.x;
	int zone = int(UV2.y + 0.5);
	float slope = 1.0 - clamp(world_normal.y, 0.0, 1.0);
	float fade = 1.0 - smoothstep(45.0, 140.0, length(VERTEX));
	// Pasto con dos escalas para que no se note la repetición
	vec3 lawn = texture(grass, wp.xz / 5.0).rgb * mix(0.85, 1.08, texture(grass, wp.xz / 37.0).g);
	if (zone == 14) {
		lawn *= vec3(0.86, 1.0, 0.82);
	} else if (zone == 15) {
		lawn *= vec3(1.08, 1.02, 0.84);
	}
	// Roca proyectada de lado en las laderas para que no se estire
	// de cada cara se toma el eje que corre a lo largo: con x + z salían rayas en las laderas diagonales
	float cara = smoothstep(0.4, 0.6, abs(world_normal.x) / max(0.001, abs(world_normal.x) + abs(world_normal.z)));
	vec3 side_rock = mix(texture(rock, wp.xy / 9.0).rgb, texture(rock, wp.zy / 9.0).rgb, cara);
	vec3 top_rock = texture(rock, wp.xz / 9.0).rgb;
	vec3 stone = mix(top_rock, side_rock, smoothstep(0.3, 0.7, slope)) * vec3(0.78, 0.76, 0.74);
	vec3 beach = texture(sand, wp.xz / 6.0).rgb * vec3(1.05, 0.98, 0.86);
	vec3 ground = mix(lawn, stone, smoothstep(0.28, 0.52, slope));
	ground = mix(beach, ground, smoothstep(sea_level + 1.2, sea_level + 3.0, wp.y));
	if (zone == 16) {
		// Parque: pasto aunque esté cerca del nivel de la playa
		ground = mix(lawn * vec3(0.9, 1.0, 0.86), stone, smoothstep(0.28, 0.52, slope));
	}
	// Bajo el agua la arena se oscurece
	ground = mix(ground, beach * vec3(0.55, 0.62, 0.6), 1.0 - smoothstep(sea_level - 0.6, sea_level + 0.2, wp.y));
	vec3 tint = ground;
	bool paved = zone == 11 || zone == 12;
	if (paved) {
		// Explanada del distrito y los muelles: losas de concreto con juntas
		vec2 slab = abs(fract(wp.xz / 3.0) - 0.5);
		float joint = smoothstep(0.46, 0.49, max(slab.x, slab.y)) * fade;
		tint = texture(concrete, wp.xz / 6.0).rgb * (0.9 - 0.22 * joint);
		if (zone == 12) {
			tint *= vec3(0.92, 0.88, 0.84);
		}
		tint = mix(tint, ground, 1.0 - smoothstep(sea_level + 1.0, sea_level + 2.2, wp.y));
	}
	if (zone >= 11 && d < 12.0) {
		float aa = clamp(fwidth(d), 0.03, 0.4);
		vec3 road = texture(asphalt, wp.xz / 7.0).rgb * vec3(0.82, 0.84, 0.88);
		road *= mix(0.92, 1.04, grain(floor(wp.xz * 0.5)));
		// Banqueta de concreto con guarnición clara en las calles con casas
		bool walk = zone == 11 || zone == 12 || zone == 13 || zone == 16;
		vec2 tile = abs(fract(wp.xz / 1.5) - 0.5);
		vec3 pavement = texture(concrete, wp.xz / 4.0).rgb * (0.97 - 0.2 * smoothstep(0.45, 0.49, max(tile.x, tile.y)) * fade);
		vec3 shoulder = walk ? pavement : mix(beach * 0.8, ground, 0.5);
		float side = smoothstep(6.92, 7.08, d);
		float outer = smoothstep(walk ? 9.45 : 8.3, walk ? 9.75 : 8.9, d);
		vec3 edge_mix = mix(shoulder, tint, outer);
		tint = mix(road, edge_mix, side);
		// Guarnición
		if (walk) {
			float curb = (1.0 - smoothstep(0.0, 0.2, abs(d - 7.12))) * fade;
			tint = mix(tint, vec3(0.83, 0.82, 0.78), curb);
		}
		// Doble línea amarilla al centro y raya blanca de orilla
		float center = (1.0 - smoothstep(0.06, 0.06 + aa, abs(d - 0.17))) * fade;
		float edge = (1.0 - smoothstep(0.07, 0.07 + aa, abs(d - 6.35))) * fade;
		// Pasos peatonales en los cruces del distrito
		float zebra = 0.0;
		if (zone == 11) {
			float dx = min(min(abs(wp.x - district_x.x), abs(wp.x - district_x.y)), abs(wp.x - district_x.z));
			float dz = 1e5;
			for (int i = 0; i < 6; i++) {
				dz = min(dz, abs(wp.z - district_z[i]));
			}
			float stripe_x = step(0.5, fract(wp.x * 0.85));
			float stripe_z = step(0.5, fract(wp.z * 0.85));
			if (dx < 6.6 && dz > 8.0 && dz < 11.0) {
				zebra = stripe_x;
				center = 0.0;
			}
			if (dz < 4.6 && dx > 8.0 && dx < 11.0) {
				zebra = max(zebra, stripe_z);
				center = 0.0;
			}
			if (dx < 7.5 && dz < 7.5) {
				center = 0.0;
				edge = 0.0;
			}
			zebra *= (1.0 - side) * fade;
		}
		tint = mix(tint, vec3(0.93, 0.74, 0.22), center * (1.0 - side) * 0.9);
		tint = mix(tint, vec3(0.9, 0.9, 0.86), max(edge, zebra) * (1.0 - side) * 0.85);
	}
	vec3 bump = texture(grass_relief, wp.xz / 5.0).rgb * 2.0 - 1.0;
	float on_grass = (1.0 - smoothstep(0.28, 0.5, slope)) * (paved ? 0.0 : 1.0) * smoothstep(9.0, 11.0, d);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(bump.x, 0.0, -bump.y) * 0.4 * on_grass);
	ALBEDO = tint;
	ROUGHNESS = 0.9;
}
