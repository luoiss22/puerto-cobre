shader_type spatial;
render_mode cull_back;

// Edificios de tools/build_colonial.py. Un solo material para todo el edificio:
//   COLOR.rgb  tono propio del material (sRGB); COLOR.a = 0 en los muros que toman la pintura del lote
//   UV         metros sobre la cara, con V hacia arriba
//   UV2.x      nÃºmero de material + escurrimiento;  UV2.y = tono de pintura + luz que recibe
//   INSTANCE_CUSTOM  pintura del lote (rgb) y semilla (a)
// Las texturas son de Poly Haven (CC0); ver CREDITS.md.

uniform sampler2DArray color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray relieve_tex : filter_linear_mipmap_anisotropic, repeat_enable;
// Cales deslavadas para el segundo y tercer tono de un edificio
uniform vec3 cales[8] : source_color;
uniform vec3 maderas[6] : source_color;
// 0 de dÃ­a y 1 de noche; la cambia plata.gd
global uniform float noche;

varying vec3 tangente;
varying vec3 arriba;
varying vec3 pintura;
varying float semilla;
varying float alto;
varying vec3 mundo;

// Capa de textura, metros que cubre, fuerza del relieve y cuÃ¡nto manda la textura sobre el color
const vec4 FICHA[22] = {
	vec4(0.0, 2.6, 0.55, 0.0), vec4(0.0, 2.2, 0.45, 0.0), vec4(6.0, 1.9, 0.7, 0.0), vec4(2.0, 2.3, 0.9, 0.0), vec4(3.0, 2.4, 1.0, 0.0),
	vec4(1.0, 2.2, 1.0, 0.0), vec4(4.0, 1.3, 0.7, 0.0), vec4(7.0, 1.6, 0.8, 0.0), vec4(5.0, 2.1, 1.1, 0.0), vec4(5.0, 1.4, 0.9, 0.0),
	vec4(6.0, 2.8, 0.6, 0.0), vec4(-1.0, 1.0, 0.0, 0.0), vec4(-1.0, 1.0, 0.0, 0.0), vec4(-1.0, 1.0, 0.0, 0.0), vec4(0.0, 1.1, 0.25, 0.0),
	vec4(-1.0, 1.0, 0.0, 0.0), vec4(-1.0, 1.0, 0.0, 0.0), vec4(6.0, 1.2, 0.4, 0.0), vec4(-1.0, 1.0, 0.0, 0.0), vec4(6.0, 1.2, 0.4, 0.0),
	vec4(-1.0, 1.0, 0.0, 0.0), vec4(-1.0, 1.0, 0.0, 0.0)
};
// Medias lineales de cada capa (las imprime tools/bake_colonial.gd)
const vec3 MEDIA[8] = {
	vec3(0.206, 0.168, 0.099), vec3(0.238, 0.128, 0.063), vec3(0.260, 0.189, 0.121), vec3(0.284, 0.232, 0.175),
	vec3(0.220, 0.196, 0.141), vec3(0.305, 0.084, 0.026), vec3(0.092, 0.093, 0.088), vec3(0.082, 0.058, 0.044)
};

float azar(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 lineal(vec3 c) {
	return pow(c, vec3(2.2));
}

void vertex() {
	vec3 n = NORMAL;
	vec3 t = abs(n.y) > 0.94 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x));
	mat3 giro = mat3(MODELVIEW_MATRIX);
	tangente = normalize(giro * t);
	arriba = normalize(giro * cross(n, t));
	pintura = INSTANCE_CUSTOM.rgb;
	semilla = INSTANCE_CUSTOM.a;
	alto = VERTEX.y;
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	int id = int(floor(UV2.x));
	float mancha = clamp((fract(UV2.x) - 0.05) / 0.9, 0.0, 1.0);
	int tono = int(floor(UV2.y));
	float luz = clamp((fract(UV2.y) - 0.05) / 0.9, 0.0, 1.0);
	vec4 ficha = FICHA[id];
	vec3 base = lineal(COLOR.rgb);
	float dist = length(VERTEX);
	float cerca = 1.0 - smoothstep(25.0, 80.0, dist);
	float rugoso = 0.88;
	float metal = 0.0;
	vec3 brillo = vec3(0.0);
	vec2 uv = UV + vec2(semilla * 37.0, semilla * 11.0);
	vec2 tuv = vec2(uv.x, -uv.y) / ficha.y;
	vec3 rel = vec3(0.5, 0.5, 0.85);
	vec3 tex = vec3(1.0);
	int capa = int(ficha.x);
	if (capa >= 0) {
		tex = texture(color_tex, vec3(tuv, ficha.x)).rgb / MEDIA[capa];
		rel = texture(relieve_tex, vec3(tuv, ficha.x)).rgb;
		rugoso = clamp(rel.b, 0.45, 0.97);
	}
	float fuerza = ficha.z;

	if (id <= 1) {
		// Cal: color del lote, desteÃ±ido por zonas, con humedad abajo y chorreado bajo lo que sobresale
		vec3 cal = base;
		if (id == 0) {
			cal = tono == 0 ? pintura : cales[(int(semilla * 64.0) + tono * 3) % 8];
			cal = mix(vec3(dot(cal, vec3(0.3, 0.59, 0.11))) * vec3(1.05, 1.0, 0.90), cal, 0.74);
		} else {
			cal = mix(base, base * vec3(0.86, 0.82, 0.76), step(0.55, fract(semilla * 7.31 + float(tono) * 0.37)));
		}
		float grande = ruido(uv * 0.23) * 0.6 + ruido(uv * 0.71 + 9.0) * 0.4;
		float medio = ruido(uv * 1.9 + 31.0);
		float grano = dot(tex, vec3(0.3333));
		vec3 color = cal * mix(1.0, grano, 0.55);
		// Remiendo encalado sin igualar el color
		float parche = smoothstep(0.62, 0.66, ruido(floor(uv * vec2(0.42, 0.55)) + semilla * 50.0)) * smoothstep(0.42, 0.5, medio + 0.2 * grande);
		color = mix(color, color * 0.55 + vec3(0.30, 0.285, 0.25) * grano, parche * 0.45 + smoothstep(0.52, 0.85, grande) * 0.34);
		// Guardapolvo pintado en algunas casas
		if (id == 0 && fract(semilla * 5.17 + float(tono) * 0.41) > 0.5 && alto < 1.25) {
			color *= vec3(0.62, 0.58, 0.55);
		}
		// Humedad que sube del suelo
		float nivel = 0.75 + 1.5 * grande * grande + 0.5 * medio;
		float humedo = 1.0 - smoothstep(0.1, max(nivel, 0.2), alto);
		color = mix(color, color * vec3(0.47, 0.46, 0.40), humedo * 0.8);
		// Escurrimientos: vetas verticales que nacen arriba y se deshacen
		float veta = ruido(vec2(uv.x * 5.5, uv.y * 0.22)) * 0.65 + ruido(vec2(uv.x * 15.0, uv.y * 0.5 + 4.0)) * 0.35;
		float chorro = smoothstep(0.34, 0.8, veta) * mancha;
		color *= 1.0 - 0.70 * chorro * vec3(0.85, 0.95, 1.05);
		color *= 1.0 - 0.10 * smoothstep(0.55, 0.9, veta);
		rugoso = mix(0.93, 0.8, humedo);
		// Descarapelado: sale el ladrillo, con el canto del aplanado mÃ¡s claro
		if (id == 0) {
			// Unas casas casi no tienen y otras están muy dejadas
			float viejo = 0.68 + 0.22 * fract(semilla * 3.7 + float(tono) * 0.23);
			float roto = grande * 0.62 + ruido(uv * 1.15 + 70.0) * 0.26 + ruido(uv * 5.0) * 0.12 + humedo * 0.13 + mancha * 0.07;
			float hueco = smoothstep(viejo, viejo + 0.012, roto);
			float canto = smoothstep(viejo - 0.02, viejo, roto) * (1.0 - hueco);
			if (hueco > 0.0) {
				vec2 luv = vec2(uv.x, -uv.y) / FICHA[5].y;
				vec3 lad = texture(color_tex, vec3(luv, 1.0)).rgb * 1.5;
				lad = mix(lad, vec3(dot(lad, vec3(0.3333))) * vec3(1.12, 1.0, 0.88), 0.55);
				color = mix(color, lad * mix(1.0, 0.7, humedo), hueco);
				vec3 lrel = texture(relieve_tex, vec3(luv, 1.0)).rgb;
				rel = mix(rel, lrel, hueco);
				fuerza = mix(fuerza, 1.1, hueco);
			}
			color = mix(color, vec3(0.42, 0.39, 0.33), canto * 0.7);
			color *= 1.0 - 0.45 * hueco * (1.0 - smoothstep(viejo + 0.012, viejo + 0.035, roto));
		}
		base = color;
	} else if (id == 6) {
		vec3 madera = maderas[int(fract(semilla * 9.7 + float(tono) * 0.29) * 5.999)];
		// La pintura se levanta en las vetas y deja ver la tabla
		float gasto = smoothstep(0.45, 0.8, ruido(uv * vec2(9.0, 1.1)) * 0.6 + ruido(uv * vec2(2.0, 0.6)) * 0.4 + 0.12 * (1.0 - smoothstep(0.0, 1.2, alto)));
		base = mix(madera, vec3(0.17, 0.125, 0.09), gasto * 0.55) * mix(vec3(1.0), tex, 0.55);
		rugoso = 0.68;
	} else if (id == 8 || id == 9) {
		float teja = ruido(floor(uv * vec2(4.2, 2.6)));
		float moho = smoothstep(0.45, 0.8, ruido(uv * 0.55) * 0.7 + ruido(uv * 2.3) * 0.3);
		vec3 lum = vec3(dot(tex, vec3(0.3333)));
		base *= mix(lum, tex, 0.12) * mix(0.70, 1.12, teja);
		base = mix(base, base * vec3(0.50, 0.52, 0.46), moho * 0.75);
		rugoso = id == 9 ? 0.55 : 0.86;
	} else if (id == 11) {
		float reflejo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		// Cortina clara a media ventana en algunos cuartos
		vec3 cuarto = floor(mundo / vec3(2.6, 4.4, 2.6));
		float r = azar(cuarto.xz + cuarto.y * 3.7);
		base = mix(vec3(0.012, 0.016, 0.018), vec3(0.20, 0.185, 0.155), step(0.62, r) * (0.55 + 0.25 * sin(uv.x * 40.0)));
		base += vec3(0.10, 0.13, 0.15) * reflejo;
		rugoso = 0.12;
		brillo = vec3(1.0, 0.66, 0.32) * step(0.5, fract(r * 7.3)) * noche * 0.75;
	} else if (id == 12) {
		float oxido = smoothstep(0.55, 0.85, ruido(mundo.xz * 6.0 + mundo.y * 5.0));
		base = mix(base, vec3(0.10, 0.045, 0.022), oxido * 0.65);
		rugoso = 0.58;
		metal = 0.35;
	} else if (id == 14) {
		base *= mix(1.0, dot(tex, vec3(0.3333)), 0.35) * (0.86 + 0.14 * step(0.5, fract(uv.x / 0.6)));
		base *= 1.0 - 0.35 * smoothstep(0.5, 0.9, ruido(uv * 1.4));
	} else if (id == 15) {
		brillo = vec3(1.0, 0.70, 0.36) * mix(0.12, 2.2, noche);
	} else if (id == 16) {
		base *= mix(1.3, 2.6, azar(floor(mundo.xz * 3.0) + floor(mundo.y * 3.0)));
		luz = mix(0.55, 1.0, luz);
		rugoso = 0.8;
	} else if (id == 20) {
		// Lámina engargolada, con óxido en las juntas
		float junta = abs(fract(uv.x / 0.55) - 0.5);
		base *= mix(0.72, 1.0, smoothstep(0.0, 0.06, 0.5 - junta)) * mix(0.8, 1.1, ruido(uv * 0.8));
		base = mix(base, vec3(0.13, 0.06, 0.03), smoothstep(0.62, 0.85, ruido(uv * vec2(3.0, 0.7))) * 0.6);
		rugoso = 0.5;
		metal = 0.2;
	} else if (id == 21) {
		float onda = ruido(mundo.xz * 5.0 + TIME * 0.7) - ruido(mundo.zx * 6.0 - TIME * 0.6);
		base = vec3(0.035, 0.075, 0.07);
		rel.xy = vec2(0.5 + onda * 0.12, 0.5 - onda * 0.1);
		fuerza = 1.0;
		rugoso = 0.06;
	} else if (id != 13) {
		// Cantera, sillar, mamposterÃ­a, ladrillo, azotea y barro
		vec3 lum = vec3(dot(tex, vec3(0.3333)));
		base *= mix(lum, tex, id == 5 ? 0.6 : 0.3) * (id == 2 || id == 3 ? 0.62 : 1.0);
		float grande = ruido(uv * 0.35) * 0.6 + ruido(uv * 1.3) * 0.4;
		base *= mix(0.80, 1.14, grande);
		if (id <= 5) {
			float humedo = 1.0 - smoothstep(0.0, 0.7 + 1.3 * grande, alto);
			base = mix(base, base * vec3(0.48, 0.47, 0.44), humedo * 0.75);
			// Musgo y hollÃ­n en lo que mira al cielo
			float veta = ruido(vec2(uv.x * 6.0, uv.y * 0.3));
			base *= 1.0 - 0.45 * mancha * veta;
		}
		if (id == 10) {
			// Azotea enladrillada con charcos secos
			vec2 l = uv * vec2(3.6, 7.2);
			l.x += mod(floor(l.y), 2.0) * 0.5;
			vec2 j = abs(fract(l) - 0.5);
			base *= mix(1.0, 0.72, smoothstep(0.43, 0.48, max(j.x, j.y)) * cerca) * mix(0.9, 1.08, azar(floor(l)));
			base = mix(base, base * 0.55, smoothstep(0.55, 0.75, grande));
		}
	}
	vec2 pend = (rel.xy * 2.0 - 1.0) * fuerza * cerca;
	NORMAL = normalize(NORMAL + tangente * pend.x + arriba * pend.y);
	base *= mix(0.42, 1.0, luz);
	// El sol del juego es fuerte: con cales claras a tope las fachadas salían quemadas
	base *= (capa >= 0 ? 0.60 : 0.8) * vec3(1.02, 1.0, 0.95);
	// Se topa el brillo sin tocar el tono: recortar canal por canal ponía verde la cantera
	float tope = max(max(base.r, max(base.g, base.b)), 0.001);
	float suave = tope < 0.26 ? tope : 0.26 + 0.34 * (1.0 - exp(-(tope - 0.26) / 0.34));
	ALBEDO = max(base, vec3(0.0)) * suave / tope;
	AO = mix(0.35, 1.0, luz);
	ROUGHNESS = rugoso;
	METALLIC = metal;
	SPECULAR = id == 11 ? 0.6 : 0.35;
	EMISSION = brillo;
}
