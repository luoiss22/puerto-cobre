shader_type spatial;
render_mode cull_disabled, depth_draw_always;
#include "res://shaders/agua_clara.gdshaderinc"

// Mar abierto alrededor de Puerto Cobre y de Isla Plata.
// shore guarda la profundidad (0 en la orilla, 1 a diez metros o más) en el rectángulo region.
uniform sampler2D shore : filter_linear, repeat_disable;
uniform vec4 region = vec4(-560.0, -560.0, 2120.0, 1120.0);
// Rectángulo (x, z, ancho, alto) bajo el nivel del mar que está seco: el Dren del Cobre
uniform vec4 seco = vec4(0.0);
// Boca del río (x, z, radio claro, radio donde ya es mar): el agua turquesa del río se abre en abanico
uniform vec4 boca = vec4(0.0);
uniform vec3 shallow : source_color = vec3(0.13, 0.62, 0.60);
uniform vec3 deep : source_color = vec3(0.02, 0.25, 0.36);
varying vec3 world_position;

float hash(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

// Ruido de valor suave, para que los destellos no salgan en retícula
float noise(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	vec2 dentro = p - seco.xy;
	if (dentro.x > 0.0 && dentro.y > 0.0 && dentro.x < seco.z && dentro.y < seco.w) {
		discard;
	}
	vec2 uv = (p - region.xy) / region.zw;
	float depth = 1.0;
	if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
		depth = texture(shore, uv).r;
	}
	float abanico = 1.0;
	if (boca.w > 0.0) {
		float lejos = distance(p, boca.xy);
		if (lejos < boca.w * 1.4) {
			abanico = smoothstep(boca.z, boca.w, lejos + (noise(p * 0.021 + TIME * 0.01) - 0.5) * 90.0 + (noise(p * 0.09 - TIME * 0.03) - 0.5) * 26.0);
		}
	}
	float a = sin(p.x * 0.11 + p.y * 0.05 + TIME * 1.1);
	float b = cos(p.x * 0.047 - p.y * 0.13 + TIME * 0.8);
	float c = sin(p.x * 0.31 - p.y * 0.27 + TIME * 2.3);
	float wave = a + b + c * 0.4;
	vec3 tint = mix(shallow, deep, smoothstep(0.0, 0.7, depth) * abanico);
	if (boca.w > 0.0) {
		tint *= mix(0.74, 1.0, smoothstep(boca.z * 0.4, boca.w * 0.8, distance(p, boca.xy)));
	}
	// Espuma en la línea de la orilla, que avanza y retrocede
	float surf = 1.0 - smoothstep(0.0, 0.07 + 0.03 * sin(TIME * 0.9 + p.x * 0.05), depth);
	float far = 1.0 - smoothstep(60.0, 220.0, length(VERTEX));
	tint = mix(tint, vec3(0.86, 0.92, 0.9), surf * (0.55 + 0.25 * c) * far);
	// Destellos chicos y muchos; con las ondas grandes salían manchas claras repartidas en retícula
	float sparkle = noise(p * 0.7 + vec2(TIME * 0.9, TIME * 0.4)) * noise(p * 1.3 - vec2(TIME * 0.5, -TIME * 0.8));
	float glint = smoothstep(0.55, 0.8, sparkle) * (1.0 - smoothstep(15.0, 70.0, length(VERTEX))) * 0.45;
	// A lo lejos las olas caben varias en un pixel y formaban rayas: se calman y queda una mancha amplia
	float calm = 1.0 - smoothstep(60.0, 620.0, length(VERTEX));
	float drift = noise(p * 0.011 + vec2(TIME * 0.02, TIME * 0.013)) - 0.5;
	wave *= calm;
	a *= mix(0.12, 1.0, calm);
	b *= mix(0.12, 1.0, calm);
	c *= calm;
	tint *= 1.0 + drift * 0.22 * (1.0 - calm);
	ALBEDO = tint * (1.0 + 0.06 * wave) + vec3(0.35, 0.45, 0.45) * glint;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(a * 0.06 + c * 0.03, 0.0, b * 0.07));
	float roce = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALPHA = clamp(max(agua_tapa(VERTEX, SCREEN_UV, INV_PROJECTION_MATRIX, 0.095), max(roce * 0.7, max(surf * 0.6, glint * 1.5))), 0.0, 1.0);
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
}
