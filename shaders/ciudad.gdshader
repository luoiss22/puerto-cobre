shader_type spatial;
render_mode cull_disabled;

// Casas de la Isla Amurallada (ver tools/ciudad/kit.py). Todo un pedazo de ciudad va en una sola malla:
// CUSTOM0 = color del material, CUSTOM1 = capa de textura, aspereza, metal y clase, CUSTOM2 = tinte de la casa.

uniform sampler2DArray capas : repeat_enable, filter_linear_mipmap_anisotropic;
global uniform float noche;

varying flat vec3 tinta;
varying flat vec4 dato;
varying flat float casa;
varying vec3 mundo;

vec3 lineal(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	dato = floor(CUSTOM1 * 255.0 + 0.5);
	tinta = lineal(CUSTOM0.rgb);
	// Sólo los muros toman el tinte de su casa
	if (dato.w == 1.0) {
		tinta *= CUSTOM2.rgb * 1.25;
	}
	// Pintura vieja: un poco deslavada
	tinta = mix(vec3(dot(tinta, vec3(0.3, 0.55, 0.15))), tinta, 0.74) * 1.12 + 0.006;
	casa = CUSTOM2.a;
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (dato.w == 5.0 || dato.w == 6.0) {
		float k = dato.w == 6.0 ? 0.045 : 0.03;
		VERTEX.xz += k * vec2(sin(TIME * 1.3 + mundo.x * 0.7 + mundo.y), cos(TIME * 1.1 + mundo.z * 0.8 + mundo.y));
	}
}

void fragment() {
	vec3 nm = normalize(NORMAL);
	// Las piezas no cuidan para qué lado gira cada cara: la normal siempre mira a la cámara
	if (dot(nm, VIEW) < 0.0) {
		nm = -nm;
	}
	float t = texture(capas, vec3(UV, dato.x)).r * 2.0;
	if (dato.w == 6.0) {
		// Copas y matas: hacia la orilla se cala entre hoja y hoja, para que el borde no salga de bola lisa
		float filo = abs(dot(nm, VIEW));
		if (t < 1.3 * (1.0 - smoothstep(0.08, 0.62, filo))) {
			discard;
		}
	}
	vec3 c = tinta;
	// Manchas grandes y escurrimientos, en el mundo para que no se repitan de casa en casa
	float mancha = texture(capas, vec3((mundo.xz + mundo.yy * vec2(0.31, 0.17)) * 0.031, 1.0)).r * 2.0;
	float rug = dato.y / 255.0;
	if (dato.w == 4.0) {
		// Agua quieta de canal, con ondas que corren despacio
		vec2 p = mundo.xz;
		float s = TIME * 0.9;
		vec2 onda = vec2(cos(p.x * 1.7 + p.y * 0.6 + s) + 0.7 * cos(p.x * 2.9 - p.y * 2.1 - s * 1.3), cos(p.y * 1.9 - p.x * 0.8 + s * 1.1) + 0.7 * cos(p.y * 3.3 + p.x * 1.7 - s * 0.8));
		nm = normalize(nm + (VIEW_MATRIX * vec4(onda.x, 0.0, onda.y, 0.0)).xyz * 0.035 / (1.0 + length(VERTEX) * 0.03));
		// El cielo se refleja más mientras más al ras se mira; de noche queda azul oscuro, no negra
		float ras = pow(1.0 - clamp(dot(nm, VIEW), 0.0, 1.0), 3.0);
		c *= 0.85 + 0.3 * mancha;
		vec3 cielo = mix(vec3(0.30, 0.42, 0.52), vec3(0.055, 0.085, 0.16), noche);
		EMISSION = cielo * (mix(0.10, 0.30, noche) + 0.75 * ras);
		c *= 1.0 - 0.6 * ras;
		rug = 0.12;
		SPECULAR = 0.6;
	} else if (dato.w == 3.0 || dato.w == 2.0) {
		// Unas ventanas reflejan más cielo que otras
		float s = fract(sin(dot(floor(mundo * 0.55), vec3(12.9898, 78.233, 37.719))) * 43758.5);
		c *= 0.7 + 0.7 * s;
		float prende = dato.w == 2.0 ? 1.0 : step(0.45, s) * 0.8;
		EMISSION = vec3(1.0, 0.62, 0.28) * (dato.w == 2.0 ? 0.16 : 0.0) * (1.0 - noche) + vec3(1.0, 0.6, 0.27) * noche * prende * 0.95;
	} else {
		c *= t * mix(1.0, mancha, 0.45);
	}
	ALBEDO = c;
	NORMAL = nm;
	ROUGHNESS = rug;
	METALLIC = dato.z / 255.0;
}
