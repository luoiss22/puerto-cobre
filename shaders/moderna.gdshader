shader_type spatial;
render_mode cull_back;

// Casas de tools/build_modernas.py. Mismo formato que colonial.gdshader:
//   COLOR.rgb tono del material (sRGB); UV metros sobre la cara
//   UV2.x número de material; UV2.y luz que recibe
//   INSTANCE_CUSTOM.a semilla de la casa
// 0 blanco 1 concreto 2 piedra 3 basalto 4 duela 5 piso 6 mármol 7 vidrio 8 metal 9 cobre 10 agua
// 11 pasto 12 luz 13 negro 14 tela 15 hoja 16 azotea
// Edificios de la ciudad (tools/build_urbanas.py): 17 pintura del lote 18 ladrillo 19 muro cortina
// 20 acento 21 cantera 22 teja 23 lámina 24 cristal corrido 25 y 27 balcones y marcos vistos de lejos
// 26 baranda de cristal 28 segunda pintura 29 escaparate
// 31 cortina de la presa. 30 pantalla encendida. En ellos INSTANCE_CUSTOM.rgb es la pintura del lote

uniform sampler2D hormigon : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piedra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D basalto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D basalto_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D duela : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D losa : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D marmol : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cobre : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pasto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float noche;
// Solo la presa: su cara ve al oriente y el sol del juego nunca le pega. De día la aclara el rebote del agua y
// del cielo, y de noche los reflectores del patio
uniform float relleno = 0.0;
uniform vec3 relleno_hacia = vec3(1.0, 0.0, 0.0);

varying vec3 tangente;
varying vec3 arriba;
varying vec3 mundo;
varying float semilla;
varying vec3 pintura;

const vec3 ACENTOS[8] = { vec3(0.42, 0.11, 0.06), vec3(0.56, 0.31, 0.06), vec3(0.04, 0.17, 0.18), vec3(0.03, 0.06, 0.12),
	vec3(0.17, 0.20, 0.07), vec3(0.55, 0.17, 0.09), vec3(0.05, 0.053, 0.058), vec3(0.50, 0.42, 0.28) };
const vec3 SEGUNDAS[8] = { vec3(0.72, 0.46, 0.17), vec3(0.58, 0.23, 0.14), vec3(0.24, 0.41, 0.36), vec3(0.72, 0.38, 0.27),
	vec3(0.33, 0.47, 0.56), vec3(0.78, 0.67, 0.48), vec3(0.50, 0.17, 0.13), vec3(0.50, 0.34, 0.41) };
const vec3 CRISTALES[4] = { vec3(0.85, 1.0, 1.15), vec3(0.80, 1.05, 0.98), vec3(1.12, 0.98, 0.82), vec3(1.0, 1.02, 1.05) };

float azar(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

float gris(vec3 c) {
	return dot(c, vec3(0.3333));
}

void vertex() {
	vec3 n = NORMAL;
	vec3 t = abs(n.y) > 0.94 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x));
	mat3 giro = mat3(MODELVIEW_MATRIX);
	tangente = normalize(giro * t);
	arriba = normalize(giro * cross(n, t));
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	semilla = INSTANCE_CUSTOM.a;
	pintura = INSTANCE_CUSTOM.rgb;
}

// Un cuarto detrás del cristal: se sigue la mirada hasta la pared, el piso o el techo que toca
vec3 cuarto(vec2 uv, vec3 ojo, out float lampara) {
	const vec3 TAM = vec3(5.2, 3.9, 5.4);
	vec2 c = vec2(uv.x / TAM.x, uv.y / TAM.y);
	vec2 id = floor(c);
	vec3 p = vec3(fract(c) * TAM.xy, 0.0);
	vec3 d = vec3(ojo.xy, max(ojo.z, 0.05));
	d.x = abs(d.x) < 0.0005 ? 0.0005 : d.x;
	d.y = abs(d.y) < 0.0005 ? 0.0005 : d.y;
	vec3 lejos = vec3(d.x > 0.0 ? TAM.x - p.x : -p.x, d.y > 0.0 ? TAM.y - p.y : -p.y, TAM.z);
	vec3 t = lejos / d;
	float k = min(t.x, min(t.y, t.z));
	bool plano = t.y < t.x && t.y < t.z;
	bool fondo = !plano && t.z <= t.x;
	vec3 q = p + d * k;
	float r = azar(id + floor(semilla * 97.0 + 0.5));
	float r2 = azar(id + 17.0);
	vec3 muro = mix(vec3(0.62, 0.58, 0.52), vec3(0.42, 0.30, 0.20), step(0.62, r2));
	vec3 color;
	if (plano) {
		color = d.y > 0.0 ? vec3(0.66, 0.64, 0.60) : mix(vec3(0.34, 0.24, 0.16), vec3(0.52, 0.49, 0.44), step(0.5, r)) * (0.85 + 0.15 * step(0.06, fract(q.x * 1.6)));
		// Tapete
		vec2 m = abs(q.xz - vec2(TAM.x * 0.5, 2.6)) - vec2(1.5, 1.0);
		color = d.y < 0.0 && max(m.x, m.y) < 0.0 ? mix(vec3(0.55, 0.50, 0.42), vec3(0.24, 0.30, 0.34), step(0.5, r2)) : color;
	} else if (fondo) {
		color = muro;
		// Sofá, cuadro y lámpara al fondo
		vec2 s = q.xy - vec2(TAM.x * 0.5, 0.0);
		color = abs(s.x) < 1.35 && s.y < 0.85 ? mix(vec3(0.62, 0.58, 0.50), vec3(0.20, 0.22, 0.24), step(0.45, r)) * (s.y < 0.42 ? 0.8 : 1.0) : color;
		vec2 a = abs(s - vec2(0.0, 2.05)) - vec2(0.85, 0.5);
		color = max(a.x, a.y) < 0.0 ? mix(vec3(0.30, 0.42, 0.46), vec3(0.62, 0.34, 0.20), ruido(s * 2.4 + r * 40.0)) : color;
	} else {
		color = muro * 0.82;
	}
	color *= mix(1.0, 0.55, clamp(q.z / TAM.z, 0.0, 1.0));
	// Lámpara de techo: aclara el fondo a media altura
	color *= 0.8 + 0.6 * exp(-dot(q - vec3(TAM.x * 0.5, 3.0, 3.6), q - vec3(TAM.x * 0.5, 3.0, 3.6)) * 0.22);
	lampara = step(0.34, r) * mix(0.55, 1.0, r2);
	return pow(max(color, vec3(0.0)), vec3(1.7));
}

// Raya de ancho `w` metros cada `paso`, suavizada según lo que mide un píxel
float raya(float u, float paso, float w, float px) {
	float d = abs(fract(u / paso + 0.5) - 0.5) * paso;
	return (1.0 - smoothstep(w * 0.5 - px * 0.5, w * 0.5 + px, d)) * clamp(w * 2.5 / max(px, 0.0001), 0.0, 1.0);
}

void fragment() {
	int id = int(floor(UV2.x));
	float luz = clamp((fract(UV2.y) - 0.05) / 0.9, 0.0, 1.0);
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float dist = length(VERTEX);
	float cerca = 1.0 - smoothstep(35.0, 120.0, dist);
	vec2 uv = UV + floor(semilla * 97.0 + 0.5) * 0.37;
	vec2 tuv = vec2(uv.x, -uv.y);
	float rugoso = 0.85;
	float metal = 0.0;
	float espejo = 0.4;
	vec3 brillo = vec3(0.0);
	vec2 pend = vec2(0.0);
	float grande = ruido(uv * 0.21) * 0.6 + ruido(uv * 0.8 + 9.0) * 0.4;
	float veta = ruido(vec2(uv.x * 4.0, uv.y * 0.25));

	if (id == 0) {
		// Aplanado fino: casi parejo, con apenas polvo y escurrimientos
		base *= mix(0.94, 1.03, grande) * (1.0 - 0.07 * smoothstep(0.55, 0.9, veta));
		pend = (vec2(ruido(uv * 26.0), ruido(uv * 26.0 + 40.0)) - 0.5) * 0.05;
	} else if (id == 1) {
		vec3 t = texture(hormigon, tuv / 3.4).rgb;
		base *= mix(1.0, gris(t) / 0.27, 0.8) * mix(0.88, 1.08, grande);
		// Juntas de cimbra y los hoyos de los separadores
		vec2 q = fract(uv / vec2(2.4, 1.2));
		vec2 j = min(q, 1.0 - q) * vec2(2.4, 1.2);
		base *= mix(1.0, 0.72, (1.0 - smoothstep(0.008, 0.02, min(j.x, j.y))) * cerca);
		base *= mix(1.0, 0.45, (1.0 - smoothstep(0.018, 0.028, length(j - vec2(0.3)))) * cerca);
		base *= 1.0 - 0.16 * smoothstep(0.6, 0.95, veta);
		rugoso = 0.78;
	} else if (id == 31) {
		// Concreto de la presa: colados de 12 m y escurrimientos largos. La textura se apaga a lo lejos, o su
		// repetición se ve como ventanas
		float detalle = 1.0 - smoothstep(30.0, 150.0, dist);
		vec3 t = texture(hormigon, tuv / 3.4).rgb;
		base *= mix(1.0, mix(1.0, gris(t) / 0.27, 0.8), detalle);
		vec2 colado = vec2(UV.x / 12.0, UV.y / 6.0);
		base *= mix(0.95, 1.04, azar(floor(colado)));
		base *= mix(0.86, 1.06, ruido(UV * vec2(0.035, 0.022)) * 0.6 + ruido(UV * vec2(0.11, 0.05) + 7.0) * 0.4);
		float escurre = ruido(vec2(UV.x * 0.55, UV.y * 0.018)) * 0.65 + ruido(vec2(UV.x * 1.7, UV.y * 0.05)) * 0.35 * detalle;
		base *= mix(vec3(1.0), vec3(0.74, 0.70, 0.63), smoothstep(0.46, 0.85, escurre) * (0.35 + 0.65 * fract(UV2.x)));
		vec2 j = (0.5 - abs(fract(colado) - 0.5)) * vec2(12.0, 6.0);
		base *= mix(1.0, 0.72, (1.0 - smoothstep(0.03, 0.07, min(j.x, j.y))) * detalle);
		rugoso = 0.85;
	} else if (id == 2) {
		vec3 t = texture(piedra, tuv / 2.6).rgb;
		base = mix(vec3(gris(t)), t, 0.65) * vec3(1.02, 0.97, 0.90) * mix(0.85, 1.1, grande);
	} else if (id == 3) {
		vec3 t = texture(basalto, tuv / 2.4).rgb;
		base = mix(vec3(gris(t)), t, 0.6) * 1.35;
		pend = texture(basalto_nor, tuv / 2.4).xy * 2.0 - 1.0;
		rugoso = 0.7;
	} else if (id == 4) {
		// Duela tratada: la veta de la madera con un barniz cálido y tono distinto en cada tabla
		float tabla = floor(uv.x / 0.14);
		vec3 t = texture(duela, tuv / 1.7).rgb;
		base *= mix(0.55, 1.5, gris(t) / 0.42) * mix(0.78, 1.16, azar(vec2(tabla, floor(semilla * 97.0 + 0.5))));
		base *= mix(1.0, 0.45, (1.0 - smoothstep(0.004, 0.010, min(fract(uv.x / 0.14), 1.0 - fract(uv.x / 0.14)) * 0.14)) * cerca);
		rugoso = 0.55;
	} else if (id == 5) {
		vec3 t = texture(losa, tuv / 4.8).rgb;
		base *= mix(1.0, gris(t) / 0.27, 0.7) * mix(0.92, 1.05, grande);
		rugoso = 0.7;
	} else if (id == 6) {
		vec3 t = texture(marmol, tuv / 3.2).rgb;
		base = mix(base, t, 0.75) * vec3(1.0, 0.99, 0.96);
		rugoso = 0.35;
	} else if (id == 7) {
		float encendido;
		vec3 dentro = cuarto(UV, normalize(vec3(dot(-VIEW, tangente), dot(-VIEW, arriba), dot(VIEW, NORMAL))), encendido);
		float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		// De día el cristal refleja cielo y mar; de noche se ve la sala prendida
		vec3 cielo = mix(vec3(0.13, 0.19, 0.24), vec3(0.34, 0.45, 0.55), clamp(arriba.y * 0.5 + reflect(-VIEW, NORMAL).y * 0.5 + 0.5, 0.0, 1.0));
		// En la ciudad las ventanas dan a la sombra: de día casi no se ve el cuarto
		dentro *= pintura.r > 0.99 && pintura.b > 0.99 ? 1.0 : mix(0.16, 1.0, noche);
		base = mix(dentro * 0.95, cielo * (1.0 - noche * 0.92), 0.16 + 0.66 * fresnel);
		brillo = dentro * vec3(1.0, 0.76, 0.48) * encendido * noche * 3.4 * (1.0 - 0.7 * fresnel);
		rugoso = 0.06;
		espejo = pintura.r > 0.99 && pintura.b > 0.99 ? 0.7 : 0.4;
	} else if (id == 8) {
		rugoso = 0.42;
		metal = 0.5;
	} else if (id == 9) {
		// Cobre en charolas: juntas alzadas cada 60 cm, con pátina que escurre
		vec3 t = texture(cobre, tuv / 5.2).rgb;
		base = mix(t, base, 0.35) * mix(0.85, 1.2, grande);
		float junta = abs(fract(uv.x / 0.6) - 0.5) * 0.6;
		base *= mix(1.0, 0.6, smoothstep(0.285, 0.296, junta) * cerca);
		base = mix(base, vec3(0.10, 0.22, 0.18), smoothstep(0.62, 0.92, veta * 0.7 + grande * 0.4) * 0.45);
		rugoso = 0.45;
		metal = 0.45;
	} else if (id == 10) {
		vec2 w = mundo.xz;
		float a = ruido(w * 1.9 + TIME * 0.5) + ruido(w * 3.1 - TIME * 0.6);
		float b = ruido(w.yx * 2.1 - TIME * 0.45) + ruido(w.yx * 3.3 + TIME * 0.55);
		pend = vec2(a - 1.0, b - 1.0) * 0.10;
		// Mosaico claro al fondo y las líneas de luz que hace el agua
		float caustica = pow(1.0 - abs(ruido(w * 2.4 + TIME * 0.35) - ruido(w * 2.4 - TIME * 0.3 + 11.0)), 9.0);
		caustica = mix(0.30, caustica, cerca);
		base = mix(vec3(0.03, 0.31, 0.37), vec3(0.08, 0.44, 0.48), caustica);
		brillo = vec3(0.05, 0.42, 0.46) * noche * (0.55 + 0.5 * caustica);
		rugoso = 0.05;
		espejo = 0.65;
	} else if (id == 11) {
		vec3 t = texture(pasto, uv / 3.4).rgb;
		base = mix(vec3(gris(t)) * vec3(0.82, 1.05, 0.52), t, 0.5) * mix(0.62, 0.95, grande);
		rugoso = 0.95;
	} else if (id == 12) {
		brillo = vec3(1.0, 0.78, 0.50) * mix(0.10, 2.4, noche);
	} else if (id == 14) {
		rugoso = 0.95;
	} else if (id == 15) {
		base *= mix(0.9, 2.1, azar(floor(mundo.xz * 3.0) + floor(mundo.y * 3.0)));
		luz = mix(0.55, 1.0, luz);
	} else if (id == 16) {
		base *= mix(0.82, 1.05, grande);
	} else if (id == 17 || id == 20 || id == 28) {
		int k = int(floor(semilla * 7.999));
		base = id == 17 ? pintura : (id == 20 ? ACENTOS[k] : SEGUNDAS[(k * 3 + 2) % 8]);
		// La cal come color: sin esto los tonos salen de plástico
		base = mix(vec3(dot(base, vec3(0.30, 0.55, 0.15))) * vec3(1.05, 1.0, 0.92), base, id == 20 ? 0.85 : 0.66) * (id == 20 ? 1.0 : 1.18);
		base *= mix(0.88, 1.06, grande) * (1.0 - 0.07 * smoothstep(0.55, 0.92, veta)) * (1.0 - 0.12 * fract(UV2.x) * veta);
		pend = (vec2(ruido(uv * 22.0), ruido(uv * 22.0 + 40.0)) - 0.5) * 0.07;
	} else if (id == 18) {
		// Ladrillo a soga con juntas claras; cada pieza con su tono
		vec2 q = vec2(uv.x / 0.24, uv.y / 0.075);
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 f = abs(fract(q) - 0.5) * vec2(0.24, 0.075);
		float junta = max(smoothstep(0.108, 0.114, f.x), smoothstep(0.0295, 0.034, f.y)) * (1.0 - smoothstep(14.0, 45.0, dist));
		float pieza = mix(azar(floor(q)), 0.5, smoothstep(30.0, 90.0, dist));
		base = mix(base, base * vec3(0.72, 0.66, 0.66), semilla * 0.7) * mix(0.70, 1.28, pieza) * mix(0.85, 1.1, grande);
		base = mix(base, vec3(0.36, 0.33, 0.29), junta * 0.75);
		base *= 1.0 - 0.15 * smoothstep(0.55, 0.9, veta);
		rugoso = 0.92;
	} else if (id == 19 || id == 24 || id == 25 || id == 27) {
		vec2 q = UV;
		vec2 px = max(fwidth(q), vec2(0.0001));
		float fy = fract(q.y / 3.9);
		float encendido;
		vec3 mira = normalize(vec3(dot(-VIEW, tangente), dot(-VIEW, arriba), dot(VIEW, NORMAL)));
		float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		vec2 panel = floor(q / vec2(1.3, 3.9));
		float tono = azar(panel + floor(semilla * 97.0));
		vec3 tinte = id == 19 ? CRISTALES[int(floor(fract(semilla * 5.3) * 3.999))] : vec3(1.0);
		vec3 cielo = mix(vec3(0.10, 0.15, 0.19), vec3(0.36, 0.47, 0.57), clamp(arriba.y * 0.5 + reflect(-VIEW, NORMAL).y * 0.5 + 0.5, 0.0, 1.0)) * tinte * mix(0.86, 1.10, tono);
		float interior = 1.0 - smoothstep(45.0, 90.0, dist);
		vec3 dentro = vec3(0.075, 0.075, 0.072);
		if (interior > 0.0) {
			dentro = mix(dentro, cuarto(q, mira, encendido) * mix(0.28, 1.0, noche), interior);
		}
		vec2 celda = floor(q / vec2(id == 19 ? 3.9 : 5.2, 3.9));
		float luz_c = step(id == 19 ? 0.62 : 0.55, azar(celda + floor(semilla * 97.0 + 0.5)));
		float refleja = id == 19 ? 0.52 + 0.4 * fresnel : 0.24 + 0.6 * fresnel;
		base = mix(dentro, cielo * (1.0 - noche * 0.92), refleja);
		vec3 calida = mix(vec3(1.0, 0.72, 0.42), vec3(0.95, 0.93, 0.86), step(0.6, azar(celda + 5.0)) * (id == 19 ? 1.0 : 0.3));
		brillo = mix(vec3(0.30), dentro * 2.6 + 0.05, interior) * calida * luz_c * noche * (1.0 - 0.6 * fresnel) * mix(0.7, 1.25, tono);
		rugoso = 0.07;
		espejo = 0.7;
		float marco = 0.0;
		if (id == 19) {
			// Antepecho opaco en cada losa y perfilería fina
			float ante = smoothstep(0.80 - px.y / 3.9, 0.80, fy);
			base = mix(base, cielo * (1.0 - noche * 0.92) * 0.42 + 0.02, ante * 0.75);
			brillo *= 1.0 - ante;
			marco = max(raya(q.x, 1.3, 0.05, px.x), max(raya(q.y, 3.9, 0.07, px.y), raya(q.y + 0.78, 3.9, 0.05, px.y)));
			base = mix(base, vec3(0.05, 0.053, 0.056), marco * 0.85);
		} else if (id == 24) {
			marco = max(raya(q.x, 1.6, 0.06, px.x), raya(q.y, 3.9, 0.16, px.y));
			base = mix(base, vec3(0.028), marco * 0.9);
		} else {
			// Desde lejos basta el dibujo: antepecho claro y sombra bajo la losa
			float franja = 1.0 - smoothstep(0.34 - px.y / 3.9, 0.34 + px.y / 3.9, fy);
			marco = id == 25 ? franja : max(raya(q.y, 3.9, 0.55, px.y), raya(q.x, 3.5, 0.5, px.x));
			base = mix(base * mix(0.55, 1.0, 1.0 - fy), vec3(0.60, 0.59, 0.56), marco * 0.92);
		}
		brillo *= 1.0 - marco;
		rugoso = mix(rugoso, 0.7, marco);
		espejo = mix(espejo, 0.35, marco);
	} else if (id == 29) {
		// Tienda: repisas con mercancía al fondo, piso claro y luz propia también de día
		float encendido;
		vec3 mira = normalize(vec3(dot(-VIEW, tangente), dot(-VIEW, arriba), dot(VIEW, NORMAL)));
		vec3 d3 = vec3(mira.xy, max(mira.z, 0.06));
		float hondo = 2.6 + 1.2 * azar(vec2(floor(UV.x / 6.3), floor(semilla * 97.0)));
		vec2 q = UV + d3.xy / d3.z * hondo;
		float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		vec3 dentro = vec3(0.10, 0.095, 0.085);
		if (q.y < 0.1) {
			dentro = vec3(0.20, 0.19, 0.17) * (0.7 + 0.3 * step(0.04, fract((UV.x + d3.x / d3.z * (UV.y / max(-d3.y / d3.z, 0.01))) * 1.2)));
		} else if (q.y < 3.1) {
			vec2 rep = vec2(q.x / 0.42, q.y / 0.52);
			vec2 f = fract(rep);
			float s = azar(floor(rep) + floor(semilla * 97.0));
			vec3 cosa = mix(mix(vec3(0.42, 0.12, 0.07), vec3(0.55, 0.40, 0.12), step(0.3, s)), mix(vec3(0.07, 0.19, 0.24), vec3(0.50, 0.48, 0.43), step(0.75, s)), step(0.52, s));
			dentro = f.y < 0.10 ? vec3(0.17, 0.12, 0.08) : (f.x > 0.12 && f.x < 0.92 && f.y < 0.35 + 0.5 * fract(s * 7.3) ? mix(vec3(gris(cosa)), cosa, 0.7) * 0.6 : vec3(0.07, 0.065, 0.06));
			dentro *= 1.0 - 0.35 * step(0.86, fract(q.x / 2.5));
		}
		vec3 cielo = mix(vec3(0.10, 0.13, 0.16), vec3(0.30, 0.38, 0.45), clamp(arriba.y * 0.5 + reflect(-VIEW, NORMAL).y * 0.5 + 0.5, 0.0, 1.0));
		base = mix(dentro * mix(0.55, 1.0, noche), cielo * (1.0 - noche * 0.92), 0.08 + 0.62 * fresnel);
		brillo = dentro * vec3(1.0, 0.84, 0.62) * mix(0.55, 2.1, noche) * step(0.25, azar(vec2(semilla, floor(UV.x / 6.3)))) * (1.0 - 0.7 * fresnel);
		rugoso = 0.08;
		espejo = 0.35;
	} else if (id == 21) {
		vec3 t = texture(hormigon, tuv / 2.9).rgb;
		vec2 q = vec2(uv.x / 0.9, uv.y / 0.45);
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 f = (0.5 - abs(fract(q) - 0.5)) * vec2(0.9, 0.45);
		base *= mix(1.0, gris(t) / 0.27, 0.65) * mix(0.86, 1.1, mix(azar(floor(q)), 0.5, 1.0 - cerca)) * mix(0.9, 1.06, grande);
		base *= mix(1.0, 0.6, (1.0 - smoothstep(0.004, 0.012, min(f.x, f.y))) * cerca);
	} else if (id == 22) {
		float canal = abs(fract(uv.x / 0.235) - 0.5) * 2.0;
		float hilera = fract(uv.y / 0.36);
		base *= mix(0.55, 1.12, canal) * mix(0.75, 1.0, smoothstep(0.0, 0.18, hilera)) * mix(0.72, 1.2, azar(floor(vec2(uv.x / 0.235, uv.y / 0.36))));
		pend = vec2(cos(uv.x / 0.235 * 6.2832) * 0.5, 0.0);
		rugoso = 0.95;
	} else if (id == 23) {
		// Lámina acanalada
		float onda = sin(uv.x / 0.2 * 6.2832);
		base *= mix(0.72, 1.12, onda * 0.5 + 0.5) * mix(0.85, 1.1, grande);
		pend = vec2(cos(uv.x / 0.2 * 6.2832) * 0.45, 0.0);
		base = mix(base, vec3(0.16, 0.07, 0.035), smoothstep(0.72, 0.95, veta * 0.6 + grande * 0.45) * 0.5);
		rugoso = 0.5;
		metal = 0.35;
	} else if (id == 30) {
		vec2 q = floor(UV * vec2(9.0, 14.0));
		brillo = mix(vec3(0.02, 0.09, 0.12), vec3(0.12, 0.42, 0.50), step(0.62, azar(q + floor(TIME * 0.7)))) * 0.9;
		rugoso = 0.2;
	} else if (id == 26) {
		float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		base = mix(base * 0.62, vec3(0.42, 0.52, 0.58), 0.35 + 0.5 * fresnel) * (1.0 - noche * 0.75);
		rugoso = 0.1;
		espejo = 0.7;
	}
	if (id == 0) {
		// Los blancos de la ciudad toman un poco del tono del lote; en Los Riscos la pintura es blanca
		base *= mix(vec3(1.0), pintura / max(max(pintura.r, max(pintura.g, pintura.b)), 0.05), 0.28) * mix(1.0, 0.86, step(pintura.r, 0.99) * fract(semilla * 3.7));
	}
	NORMAL = normalize(NORMAL + (tangente * pend.x + arriba * pend.y) * (id == 10 ? 1.0 : cerca));
	base *= mix(0.42, 1.0, luz) * (id == 0 ? 0.92 : 0.74);
	float tope = max(max(base.r, max(base.g, base.b)), 0.001);
	float suave = tope < 0.34 ? tope : 0.34 + 0.30 * (1.0 - exp(-(tope - 0.34) / 0.30));
	ALBEDO = max(base, vec3(0.0)) * suave / tope;
	AO = mix(0.35, 1.0, luz);
	ROUGHNESS = rugoso;
	METALLIC = metal;
	SPECULAR = espejo;
	if (relleno > 0.0) {
		vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		float cara = clamp(dot(n, relleno_hacia) * 0.75 + 0.25, 0.0, 1.0);
		brillo += ALBEDO * mix(0.45, 1.0, luz) * cara * (relleno * vec3(1.0, 0.94, 0.84) * (1.0 - noche)
			+ vec3(1.0, 0.70, 0.40) * noche * 0.62 * exp(-max(mundo.y - 34.0, 0.0) / 120.0));
	}
	EMISSION = brillo;
}
