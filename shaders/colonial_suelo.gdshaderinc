// Calles y banquetas de la isla grande. Lo incluye shaders/surface.gdshader.
// Capas de calle_color: 0 empedrado, 1 losa de cantera, 2 empedrado con hierba, 3 pasto, 4 terracería
uniform bool colonial = false;
uniform sampler2DArray calle_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray calle_relieve : filter_linear_mipmap_anisotropic, repeat_enable;

const float ISLA = 424.0;

float mota(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	const vec2 K = vec2(127.1, 311.7);
	float a = fract(sin(dot(i, K)) * 43758.5453);
	float b = fract(sin(dot(i + vec2(1.0, 0.0), K)) * 43758.5453);
	float c = fract(sin(dot(i + vec2(0.0, 1.0), K)) * 43758.5453);
	float d = fract(sin(dot(i + vec2(1.0, 1.0), K)) * 43758.5453);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Dos tomas giradas que se mezclan por manchas, para que no se note el mosaico
vec4 capa_color(vec2 p, float layer, float meters, float mancha) {
	vec2 b = vec2(p.x * 0.857 - p.y * 0.515, p.x * 0.515 + p.y * 0.857) / (meters * 1.13) + 0.37;
	return mix(texture(calle_color, vec3(p / meters, layer)), texture(calle_color, vec3(b, layer)), smoothstep(0.42, 0.58, mancha));
}

vec4 capa_relieve(vec2 p, float layer, float meters, float mancha) {
	vec2 b = vec2(p.x * 0.857 - p.y * 0.515, p.x * 0.515 + p.y * 0.857) / (meters * 1.13) + 0.37;
	return mix(texture(calle_relieve, vec3(p / meters, layer)), texture(calle_relieve, vec3(b, layer)), smoothstep(0.42, 0.58, mancha));
}

// Terreno de los patios y orillas: tierra apisonada, grava y manchones de pasto
vec3 terreno(vec2 p, int zone, out vec2 rel) {
	float g = mota(p * 0.16) * 0.6 + mota(p * 0.7) * 0.4;
	float verde = zone == 3 || zone == 7 || zone == 10 ? 0.30 : (zone == 5 ? 0.38 : (zone == 4 ? 0.62 : 0.52));
	vec3 tierra = capa_color(p, 4.0, 4.2, mota(p * 0.3)).rgb;
	vec3 pasto = capa_color(p, 3.0, 3.4, mota(p * 0.23 + 5.0)).rgb;
	tierra = mix(tierra, vec3(dot(tierra, vec3(0.3333))) * vec3(1.10, 1.0, 0.80), 0.55) * 0.52;
	pasto = mix(pasto, vec3(dot(pasto, vec3(0.3333))) * vec3(1.05, 1.08, 0.62), 0.55) * 0.75;
	float m = smoothstep(verde - 0.10, verde + 0.26, g + (mota(p * 3.1) - 0.5) * 0.22);
	rel = texture(calle_relieve, vec3(p / 3.4, 3.0)).xy * 2.0 - 1.0;
	return mix(tierra, pasto, m) * mix(0.82, 1.08, mota(p * 0.05 + 3.0));
}

// d: distancia al eje en metros de avenida (7 es la orilla). Devuelve el color y ajusta relieve y brillo
vec3 calle(vec2 p, float d, int zone, float dist, out vec2 rel, out float rough) {
	float cerca = 1.0 - smoothstep(30.0, 110.0, dist);
	float grande = mota(p * 0.11);
	float medio = mota(p * 0.63 + 17.0);
	float fino = mota(p * 2.7 + 3.0);
	vec3 base;
	// Asfalto solo en el norte industrial; el corte cae después de cada avenida para no partirla a la mitad
	bool piedra = !(p.x > -148.0 && ((p.x < 96.0 && p.y < -112.0) || (p.x >= 96.0 && p.y < -164.0)));
	float orilla = smoothstep(4.6, 7.0, d + (medio - 0.5) * 1.5);
	if (piedra) {
		vec4 c = capa_color(p, 0.0, 2.3, grande);
		vec4 r = capa_relieve(p, 0.0, 2.3, grande);
		rel = (r.xy * 2.0 - 1.0) * 0.9;
		rough = clamp(r.b, 0.5, 0.95);
		base = mix(c.rgb, vec3(dot(c.rgb, vec3(0.3333))) * vec3(1.06, 1.0, 0.92), 0.5) * 0.86;
		// Las llantas pulen dos franjas a cada lado
		float huella = 1.0 - smoothstep(0.25, 1.0, abs(d - 3.4));
		base *= 1.0 + 0.10 * huella;
		rough -= 0.10 * huella;
		// Hierba en las juntas, sobre todo junto a la guarnición
		float junta = 1.0 - smoothstep(0.05, 0.14, dot(c.rgb, vec3(0.3333)));
		float hierba = junta * smoothstep(0.45, 0.75, medio * 0.6 + orilla * 0.45 + fino * 0.12) * cerca;
		base = mix(base, vec3(0.055, 0.075, 0.025), hierba * 0.85);
		// Bacheado con cemento y con asfalto
		vec2 celda = floor((p + vec2(grande, medio) * 2.0) / vec2(3.7, 2.9));
		float azar_ = fract(sin(dot(celda, vec2(91.7, 47.3))) * 9173.13);
		vec2 q = abs(fract((p + vec2(grande, medio) * 2.0) / vec2(3.7, 2.9)) - 0.5);
		float parche = step(0.965, azar_) * (1.0 - smoothstep(0.24, 0.40, max(q.x, q.y) + (fino - 0.5) * 0.22));
		base = mix(base, vec3(0.20, 0.19, 0.17) * mix(0.8, 1.15, fino), parche * 0.6);
		rel *= 1.0 - parche;
	} else {
		vec3 c = texture(paving, p / 7.5).rgb;
		base = mix(c, vec3(dot(c, vec3(0.3333))) * vec3(1.05, 1.0, 0.94), 0.8) * mix(0.95, 1.45, grande);
		rel = (texture(relief, p / 7.5).xy * 2.0 - 1.0) * 0.5;
		rough = 0.9;
		// Remiendos y grietas rellenas
		float grieta = abs(mota(p * 0.9 + 40.0) + (fino - 0.5) * 0.3 - 0.5);
		base *= mix(0.72, 1.0, smoothstep(0.003, 0.012, grieta + 0.012 * step(0.42, mota(p * 0.13 + 7.0)) + 0.012 * (1.0 - cerca)));
		base = mix(base, base * 1.7, smoothstep(0.70, 0.74, mota(p * 0.21 + 80.0)) * 0.5);
		float gastada = smoothstep(0.35, 0.7, mota(p * 1.7 + 9.0));
		float centro_l = 1.0 - smoothstep(0.07, 0.11 + clamp(fwidth(d), 0.02, 0.3), d);
		base = mix(base, vec3(0.42, 0.33, 0.14), centro_l * gastada * 0.55 * (1.0 - smoothstep(45.0, 130.0, dist)));
	}
	base *= mix(0.86, 1.10, grande) * mix(0.94, 1.05, medio);
	// Tierra y hojarasca que se junta en la orilla
	float polvo = orilla * smoothstep(0.35, 0.8, fino * 0.45 + medio * 0.55 + 0.15);
	vec3 tierra = texture(calle_color, vec3(p / 3.1, 4.0)).rgb * vec3(0.62, 0.56, 0.46);
	base = mix(base, tierra, polvo * 0.72);
	base *= 1.0 - 0.28 * smoothstep(6.3, 7.0, d);
	return base;
}

vec3 banqueta(vec2 p, float guarnicion, float dist, out vec2 rel, out float rough) {
	float grande = mota(p * 0.17 + 60.0);
	float fino = mota(p * 2.1 + 8.0);
	vec4 c = texture(calle_color, vec3(p / 2.7, 1.0));
	vec4 r = texture(calle_relieve, vec3(p / 2.7, 1.0));
	rel = (r.xy * 2.0 - 1.0) * 0.6;
	rough = clamp(r.b, 0.55, 0.95);
	vec3 base = mix(c.rgb, vec3(dot(c.rgb, vec3(0.3333))) * vec3(1.06, 1.0, 0.91), 0.5) * 0.72;
	// Losas cambiadas y tramos resanados con cemento
	vec2 celda = floor(p / vec2(2.7, 2.7));
	float a = fract(sin(dot(celda, vec2(63.1, 27.9))) * 5317.7);
	float cemento = step(0.80, a) * smoothstep(0.33, 0.42, mota(p * 0.9 + 21.0));
	base = mix(base, vec3(0.235, 0.225, 0.205) * mix(0.85, 1.1, fino), cemento * 0.85);
	rel *= 1.0 - 0.8 * cemento;
	base *= mix(0.74, 1.12, grande) * mix(0.9, 1.06, fino);
	// Hierba en las juntas y mugre
	float junta = 1.0 - smoothstep(0.10, 0.22, dot(c.rgb, vec3(0.3333)));
	base = mix(base, vec3(0.06, 0.08, 0.03), junta * (1.0 - cemento) * smoothstep(0.58, 0.8, mota(p * 0.8 + 33.0)) * 0.8);
	base = mix(base, base * vec3(0.55, 0.52, 0.47), smoothstep(0.62, 0.9, mota(p * 0.45 + 12.0)) * 0.6);
	if (guarnicion > 0.5) {
		// Sillares de la guarnición, despostillados y oscuros hacia la calle
		float corte = abs(fract((p.x + p.y * 1.0) / 1.25) - 0.5);
		base = vec3(0.30, 0.28, 0.25) * mix(0.75, 1.1, fino) * mix(0.55, 1.0, smoothstep(0.0, 0.03, 0.5 - corte));
		base *= mix(0.8, 1.05, grande);
	}
	return base;
}
