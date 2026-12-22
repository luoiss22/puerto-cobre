shader_type spatial;
render_mode cull_back;

// Casas de tools/build_modernas.py. Mismo formato que colonial.gdshader:
//   COLOR.rgb tono del material (sRGB); UV metros sobre la cara
//   UV2.x número de material; UV2.y luz que recibe
//   INSTANCE_CUSTOM.a semilla de la casa
// 0 blanco 1 concreto 2 piedra 3 basalto 4 duela 5 piso 6 mármol 7 vidrio 8 metal 9 cobre 10 agua
// 11 pasto 12 luz 13 negro 14 tela 15 hoja 16 azotea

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

varying vec3 tangente;
varying vec3 arriba;
varying vec3 mundo;
varying float semilla;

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
		base = mix(dentro * 0.95, cielo * (1.0 - noche * 0.92), 0.16 + 0.66 * fresnel);
		brillo = dentro * vec3(1.0, 0.76, 0.48) * encendido * noche * 3.4 * (1.0 - 0.7 * fresnel);
		rugoso = 0.06;
		espejo = 0.7;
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
	EMISSION = brillo;
}
