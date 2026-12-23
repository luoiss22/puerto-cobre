shader_type spatial;
render_mode cull_disabled, depth_draw_always;
#include "res://shaders/agua_clara.gdshaderinc"

// Lago, poza y río de la presa. COLOR.r = espuma, COLOR.g = agua somera, COLOR.b = agua de mar; UV corre con la corriente en el río
uniform vec3 hondo : source_color = vec3(0.02, 0.19, 0.24);
uniform vec3 somero : source_color = vec3(0.12, 0.40, 0.36);
uniform float corriente = 0.0;
varying vec3 mundo;
varying float caida;

float azar(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), u.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	caida = 1.0 - abs(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y);
}

void fragment() {
	// En la boca el río se deshace en manchones sobre el mar, sin una orilla recta
	if (corriente > 0.0 && ruido(mundo.xz * 0.16 + TIME * 0.05) * 0.6 + ruido(mundo.xz * 0.55 - TIME * 0.09) * 0.4 < smoothstep(0.5, 0.92, COLOR.b) * 0.9 - 0.08) {
		discard;
	}
	// El río trae las caras al revés: sin esto queda sin sol, gris y morado
	if (dot(NORMAL, VIEW_MATRIX[1].xyz) < 0.0) {
		NORMAL = -NORMAL;
	}
	float dist = length(VERTEX);
	float calma = 1.0 - smoothstep(60.0, 260.0, dist);
	// En el río el dibujo baja con el agua; en el lago solo se mece
	vec2 p = corriente > 0.0 ? vec2(UV.x, UV.y * 0.45 - TIME * corriente) : mundo.xz;
	float a = ruido(p * 0.9 + vec2(TIME * 0.35, TIME * 0.22));
	float b = ruido(p * 2.7 - vec2(TIME * 0.3, -TIME * 0.42));
	float mancha = ruido(mundo.xz * 0.045 + TIME * 0.02);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 agua = mix(hondo, somero, clamp(COLOR.g + mancha * 0.35, 0.0, 1.0)) * (0.86 + 0.28 * a * calma);
	// En la boca del río el color pasa al del mar de shaders/isla_mar.gdshader
	agua = mix(agua, vec3(0.16, 0.56, 0.55), COLOR.b);
	agua = mix(agua, vec3(0.30, 0.42, 0.48), fresnel * 0.45);
	float espuma = smoothstep(0.55, 1.0, COLOR.r * 0.95 + (a + b - 1.0) * 0.55 + smoothstep(0.004, 0.06, caida) * 0.75);
	ALBEDO = mix(agua, vec3(0.80, 0.87, 0.87), espuma);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(a - 0.5, 0.0, b - 0.5) * 0.14 * calma);
	ALPHA = clamp(max(agua_tapa(VERTEX, SCREEN_UV, INV_PROJECTION_MATRIX, 0.11), max(fresnel * 0.7, espuma)), 0.0, 1.0);
	ROUGHNESS = mix(0.10, 0.6, espuma);
	SPECULAR = 0.6;
}
