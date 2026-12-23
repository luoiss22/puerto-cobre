shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;

// Versión lejana de los edificios (scripts/maqueta.gd). Cada triángulo recuerda el centro del
// edificio de verdad y la distancia a la que se apaga: más cerca que eso se encoge a un punto,
// así el cambio ocurre edificio por edificio aunque cientos compartan una sola malla.
//
// COLOR.a dice qué es: 0 piedra, árbol o fierro; 0.2 casa de barrio; 0.3 muro con cuartos; 0.6 vidrio; 1 luz propia.

// 0 de día y 1 de noche; la cambia plata.gd
global uniform float noche;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	if (distance(CUSTOM0.xyz, CAMERA_POSITION_WORLD) < CUSTOM0.w) {
		VERTEX = CUSTOM0.xyz;
	}
	world_position = VERTEX;
	world_normal = NORMAL;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

#include "res://shaders/teja_lejana.gdshaderinc"

void fragment() {
	vec3 color = COLOR.rgb;
	vec3 glow = vec3(0.0);
	float kind = COLOR.a;
	vec3 n = normalize(world_normal);
	if (kind > 0.09 && kind < 0.11) {
		color = teja_lejana(color.r);
	} else if (kind > 0.85) {
		glow = color * mix(0.25, 1.3, noche);
	} else if (kind > 0.15 && abs(n.y) < 0.4) {
		// Cuadrícula de ventanas sobre el muro: 3.2 m de ancho por piso de 3 m
		vec2 along = normalize(vec2(-n.z, n.x) + vec2(0.0001));
		vec2 cell = vec2(dot(world_position.xz, along) / 3.2, world_position.y / 3.0);
		vec2 id = floor(cell);
		vec2 f = fract(cell);
		vec2 aa = max(fwidth(cell), vec2(0.001));
		vec2 pane = smoothstep(vec2(0.24) - aa, vec2(0.24) + aa, f) * (1.0 - smoothstep(vec2(0.76) - aa, vec2(0.76) + aa, f));
		// Cuando la ventana ya no cubre un pixel, se queda en su promedio y no parpadea
		float soft = smoothstep(0.35, 1.0, max(aa.x, aa.y));
		float mask = mix(pane.x * pane.y, 0.27, soft);
		float r = hash(id + floor(vec2(n.x, n.z) * 3.0) * 17.0);
		float share = kind > 0.45 ? 0.45 : (kind > 0.25 ? 0.32 : 0.12);
		float lit = mix(step(1.0 - share, r), share, soft);
		vec3 lamp = mix(vec3(1.0, 0.72, 0.38), vec3(0.82, 0.92, 1.0), step(0.93, r) * (1.0 - soft));
		color = mix(color, color * 0.42 + vec3(0.03, 0.05, 0.07), mask * (kind > 0.45 ? 0.25 : 0.7));
		glow = lamp * mask * lit * noche * 1.8;
	}
	ALBEDO = color;
	EMISSION = glow;
	ROUGHNESS = 0.95;
}
