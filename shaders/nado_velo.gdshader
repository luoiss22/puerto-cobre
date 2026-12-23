shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Vista bajo el agua: lo lejano se pierde en azul, rayos de sol y reflejos sobre el fondo.
// Solo pinta los pixeles sumergidos, así que la línea del agua cruza la pantalla al asomarse.
uniform sampler2D pantalla : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D hondura : hint_depth_texture, filter_nearest, repeat_disable;
uniform float nivel = 0.0;
uniform float luz = 1.0;
uniform vec3 claro : source_color = vec3(0.24, 0.78, 0.82);
uniform vec3 oscuro : source_color = vec3(0.03, 0.36, 0.50);
uniform float densidad = 0.026;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

vec3 punto(mat4 inversa, vec2 uv, float z) {
	vec4 v = inversa * vec4(vec3(uv, z) * 2.0 - 1.0, 1.0);
	return v.xyz / v.w;
}

float red(vec2 p) {
	// Tres ondas cruzadas: la malla de luz del fondo
	float t = TIME * 0.7;
	float s = sin(p.x * 1.7 + t + 1.3 * sin(p.y * 1.1 - t * 0.6));
	s += sin(p.y * 1.9 - t * 1.1 + 1.2 * sin(p.x * 1.3 + t * 0.5));
	s += sin((p.x + p.y) * 1.3 + t * 0.8);
	return pow(clamp(1.0 - abs(s) * 0.55, 0.0, 1.0), 3.0);
}

void fragment() {
	vec3 ojo = INV_VIEW_MATRIX[3].xyz;
	vec3 dir = normalize(mat3(INV_VIEW_MATRIX) * punto(INV_PROJECTION_MATRIX, SCREEN_UV, 0.5));
	float frente = max(0.05, dot(dir, -INV_VIEW_MATRIX[2].xyz));
	// El vidrio de la cámara, a 12 cm, decide si el pixel está sumergido
	float bajo = nivel + 0.0016 * sin(SCREEN_UV.x * 9.0 + TIME * 2.1) + 0.0007 * sin(SCREEN_UV.x * 23.0 - TIME * 3.3) - (ojo.y + dir.y * 0.12 / frente);
	if (bajo < 0.0) {
		discard;
	}
	vec2 uv = SCREEN_UV + vec2(sin(SCREEN_UV.y * 17.0 + TIME * 1.7), cos(SCREEN_UV.x * 15.0 + TIME * 1.4)) * 0.0016;
	vec3 fondo = textureLod(pantalla, uv, 0.0).rgb;
	float lejos = length(punto(INV_PROJECTION_MATRIX, uv, textureLod(hondura, uv, 0.0).r));
	// La superficie vista desde abajo: arriba se ve el cielo por una ventana redonda y alrededor es un espejo
	float techo = dir.y > 0.001 ? max(0.0, nivel - ojo.y) / dir.y : 1e6;
	if (techo < lejos) {
		lejos = techo;
		vec2 q = ojo.xz + dir.xz * techo;
		float t = TIME * 1.3;
		float cerca = exp(-techo * 0.05);
		float o = sin(q.x * 1.3 + 0.9 * sin(q.y * 0.8 + t * 0.5) + t) + sin(q.y * 1.7 - 1.1 * sin(q.x * 0.6) - t * 0.8) + 0.6 * sin((q.x - q.y) * 2.9 + t * 1.6) * cerca;
		float ventana = smoothstep(0.46, 0.78, dir.y + o * 0.07 * cerca);
		vec3 espejo = mix(oscuro, claro, 0.62 + 0.14 * o * cerca) * (0.12 + 0.9 * luz);
		vec3 cielo = mix(fondo, vec3(0.72, 0.95, 0.97) * (0.1 + 0.95 * luz), 0.45) * 1.15;
		fondo = mix(espejo, cielo, ventana) + vec3(0.5, 0.62, 0.6) * smoothstep(1.35, 2.3, o) * cerca * luz * 0.55;
	}
	vec3 toca = ojo + dir * lejos;
	float hondo = max(0.0, nivel - ojo.y);
	float sol = exp(-hondo * 0.06) * luz;
	// Reflejos sobre lo que está cerca de la superficie
	float bajo_toca = nivel - toca.y;
	fondo *= 1.0 + red(toca.xz) * 1.1 * luz * exp(-lejos * 0.07) * exp(-bajo_toca * 0.16) * smoothstep(0.15, 0.9, bajo_toca);
	vec3 agua = mix(oscuro, claro, clamp(0.45 + dir.y * 0.62, 0.0, 1.0)) * (0.1 + 0.95 * sol);
	// Rayos inclinados que bajan de la superficie
	float rayo = 0.0;
	for (int i = 0; i < 5; i++) {
		vec3 p = ojo + dir * min(lejos, 1.6 + float(i) * 2.2);
		vec2 s = p.xz + (nivel - p.y) * vec2(0.45, 0.3);
		float h = sin(s.x * 0.9 + TIME * 0.35) * sin(s.y * 0.8 - TIME * 0.28) + 0.5 * sin(s.x * 2.3 - s.y * 1.9 + TIME * 0.5);
		rayo += smoothstep(0.45, 1.25, h) * exp(-max(0.0, nivel - p.y) * 0.14);
	}
	agua += vec3(0.35, 0.62, 0.6) * rayo * 0.12 * sol;
	float niebla = 1.0 - exp(-lejos * densidad - 0.05);
	vec3 color = mix(fondo * vec3(0.80, 1.08, 1.10), agua, niebla);
	// Filo claro donde el agua toca la cámara
	color = mix(color, vec3(0.6, 0.82, 0.84) * (0.15 + 0.85 * luz), (1.0 - smoothstep(0.0, 0.0015, bajo)) * 0.6);
	ALBEDO = color;
}
