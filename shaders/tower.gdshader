shader_type spatial;
render_mode fog_disabled;

// Torre Cobre. La malla solo trae la silueta: pisos, montantes y ventanas se dibujan aquí.
// UV.x son metros a lo largo de cada cara, medidos desde su centro. La altura sale del mundo.
// Arriba la torre se pierde en una bruma que avanza despacio, así nunca se ve la punta.

uniform int kind = 0; // 0 cristal, 1 cobre, 2 concreto, 3 podio
// La parte alta toma el color del cielo que tiene detrás, del horizonte al cenit
uniform vec3 horizon_color : source_color = vec3(0.68, 0.78, 0.86);
uniform vec3 zenith_color : source_color = vec3(0.3, 0.38, 0.5);
uniform float cloud_start = 95.0;
uniform float cloud_end = 300.0;
// Copia de la niebla del entorno, que MegaTower actualiza al iniciar
uniform vec3 fog_color : source_color = vec3(0.68, 0.78, 0.86);
uniform float fog_density = 0.0011;
// Brillo del cielo: de noche la bruma de la punta se apaga con él
uniform float sky_energy = 1.0;

varying vec3 world_position;
varying vec3 world_normal;

const float FLOOR = 4.0;
const float BAY = 1.6;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

// 1 sobre las líneas en cada valor entero de la coordenada. half_width va en fracción
// del intervalo y el borde se suaviza con el tamaño del píxel para no parpadear a lo lejos
float line(float coordinate, float half_width) {
	float distance_to_line = abs(fract(coordinate + 0.5) - 0.5);
	float soft = fwidth(coordinate) * 0.75;
	return 1.0 - smoothstep(half_width - soft, half_width + soft, distance_to_line);
}

void fragment() {
	float u = UV.x;
	float y = world_position.y;
	// Cada cara recibe una semilla distinta según hacia dónde mira
	vec2 face = round(world_normal.xz * 4.0);
	vec2 cell = vec2(floor(u / BAY), floor(y / FLOOR));
	float pick = hash(cell + face * 17.0);
	vec3 view = normalize(CAMERA_POSITION_WORLD - world_position);
	float fresnel = pow(1.0 - clamp(dot(view, world_normal), 0.0, 1.0), 3.0);
	vec3 sky = mix(vec3(0.78, 0.74, 0.66), vec3(0.42, 0.6, 0.78), clamp(reflect(-view, world_normal).y * 1.5 + 0.3, 0.0, 1.0));

	vec3 albedo;
	vec3 emission = vec3(0.0);
	float metallic = 0.0;
	float roughness = 0.8;

	if (kind == 0) {
		float slab = line(y / FLOOR, 0.11);
		float mullion = line(u / BAY, 0.05);
		vec3 glass = mix(vec3(0.045, 0.085, 0.105), vec3(0.08, 0.12, 0.13), pick);
		albedo = mix(glass, vec3(0.2, 0.15, 0.12), max(slab, mullion * 0.8));
		float lit = step(0.93, hash(cell * 1.37 + face)) * (1.0 - slab) * (1.0 - mullion);
		emission = sky * (0.12 + 0.5 * fresnel) * (1.0 - slab) + vec3(0.9, 0.6, 0.3) * lit * 0.35;
		metallic = mix(0.35, 0.1, slab);
		roughness = mix(0.12, 0.6, slab);
	} else if (kind == 1) {
		float seam = line(y / FLOOR, 0.03);
		albedo = mix(vec3(0.58, 0.31, 0.19), vec3(0.36, 0.2, 0.13), seam) * (0.9 + 0.2 * noise(vec2(u * 0.6, y * 0.05)));
		metallic = 0.7;
		roughness = 0.38;
	} else if (kind == 2) {
		// Pisos de máquinas: rejillas horizontales cada medio metro
		float louver = line(y * 2.0, 0.2);
		albedo = mix(vec3(0.7, 0.68, 0.63), vec3(0.42, 0.42, 0.4), louver * step(0.5, abs(world_normal.x) + abs(world_normal.z)));
		roughness = 0.85;
	} else {
		if (y < 5.5) {
			// Vestíbulo de doble altura con luz cálida detrás del cristal
			float mullion = line(u / 3.0, 0.04);
			float lamp = 1.0 - smoothstep(0.0, 0.5, abs(y - 4.4));
			albedo = mix(vec3(0.04, 0.07, 0.08), vec3(0.2, 0.17, 0.14), mullion);
			emission = (vec3(0.5, 0.33, 0.16) * (0.35 + lamp) + sky * fresnel * 0.4) * (1.0 - mullion);
			metallic = 0.3;
			roughness = 0.2;
		} else {
			float ribbon = step(0.42, fract(y / FLOOR)) * step(fract(y / FLOOR), 0.86) * (1.0 - line(u / BAY, 0.05));
			albedo = mix(vec3(0.78, 0.73, 0.64), vec3(0.06, 0.1, 0.12), ribbon);
			emission = sky * ribbon * (0.1 + 0.4 * fresnel);
			roughness = mix(0.75, 0.15, ribbon);
		}
	}

	// Bruma: el borde sube y baja con un ruido que se desliza alrededor de la torre
	float angle = atan(world_position.z, world_position.x);
	float drift = noise(vec2(angle * 3.0 + TIME * 0.03, y * 0.012)) * 0.6 + noise(vec2(angle * 9.0 - TIME * 0.05, y * 0.05)) * 0.4;
	float haze = smoothstep(cloud_start, cloud_end, y + (drift - 0.5) * 120.0);
	vec3 ray = normalize(world_position - CAMERA_POSITION_WORLD);
	vec3 backdrop = mix(horizon_color, zenith_color, smoothstep(0.0, 0.75, ray.y)) * sky_energy;
	ALBEDO = albedo * (1.0 - haze);
	EMISSION = mix(emission, backdrop, haze);
	METALLIC = metallic * (1.0 - haze);
	ROUGHNESS = mix(roughness, 1.0, haze);
	SPECULAR = 0.5 * (1.0 - haze);
	// La niebla de distancia solo cubre la parte baja; arriba ya manda el color del cielo
	float depth_fog = 1.0 - exp(-fog_density * length(world_position - CAMERA_POSITION_WORLD));
	FOG = vec4(fog_color, depth_fog * (1.0 - haze));
}
