shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled;
// Fondo del mar cerca del buzo. `parte`: 0 arena, 1 algas, 2 peces
uniform int parte = 0;
varying vec3 mundo;
varying float alto;
varying flat vec4 dato;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	dato = INSTANCE_CUSTOM;
	alto = 1.0 - UV.y;
	if (parte == 1) {
		vec3 raiz = MODEL_MATRIX[3].xyz;
		float m = alto * alto;
		VERTEX.x += m * 0.35 * sin(TIME * 1.1 + raiz.x * 0.35 + alto * 2.0);
		VERTEX.z += m * 0.22 * sin(TIME * 0.8 + raiz.z * 0.4 + alto * 1.6);
	} else if (parte == 2) {
		// Cada pez da vueltas con su banco; coletea más hacia la cola
		VERTEX.x += 0.12 * sin(TIME * 9.0 + dato.x * 40.0 + VERTEX.z * 9.0) * smoothstep(-0.1, 0.3, VERTEX.z);
		float w = TIME * (0.16 + 0.05 * dato.w) + dato.x * TAU;
		float radio = 3.2 + 2.6 * dato.y;
		mat3 gira = mat3(vec3(cos(w), 0, -sin(w)), vec3(0, 1, 0), vec3(sin(w), 0, cos(w)));
		VERTEX = gira * (VERTEX + vec3(radio, 0.35 * sin(TIME * 0.7 + dato.z * 20.0), 0.0));
		NORMAL = gira * NORMAL;
	}
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ROUGHNESS = 1.0;
	if (parte == 0) {
		vec2 p = mundo.xz;
		float surco = sin(p.x * 3.1 + p.y * 1.2 + 3.0 * ruido(p * 0.35)) * 0.5 + 0.5;
		float mancha = ruido(p * 0.16) * 0.6 + ruido(p * 0.7) * 0.4;
		vec3 arena = mix(vec3(0.62, 0.55, 0.40), vec3(0.78, 0.71, 0.54), mancha);
		arena *= 0.86 + 0.14 * surco;
		vec3 roca = mix(vec3(0.20, 0.24, 0.21), vec3(0.34, 0.35, 0.28), ruido(p * 2.3));
		ALBEDO = mix(arena, roca, smoothstep(0.62, 0.72, mancha));
	} else if (parte == 1) {
		ALBEDO = mix(vec3(0.05, 0.16, 0.08), vec3(0.32, 0.46, 0.14), alto) * (0.75 + 0.5 * dato.x);
	} else {
		vec3 lomo = mix(vec3(0.95, 0.62, 0.12), vec3(0.24, 0.52, 0.72), step(0.5, dato.w));
		ALBEDO = mix(vec3(0.85, 0.87, 0.82), lomo, smoothstep(0.3, 0.6, UV.y));
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
