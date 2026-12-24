shader_type spatial;

// Piedra gris de la muralla. UV en metros: x a lo largo y y hacia arriba, medida sobre la curva.
// COLOR: r = piedra clara (costillas, cornisa y remate), g = calle de arriba, b = cara de adentro, a = altura sobre el suelo entre 400
uniform sampler2D grano : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float alto = 300.0;
varying float cota;
varying vec3 parejo;

float azar(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float nube(vec2 q) {
	vec2 i = floor(q);
	vec2 f = q - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	cota = COLOR.a * 400.0;
	// UV2: hacia dónde ve la cara sin contar la costilla. De lejos sus cantos miden menos que un punto y parpadean
	parejo = UV2 == vec2(0.0) ? vec3(0.0) : (MODELVIEW_MATRIX * vec4(normalize(vec3(UV2.x, NORMAL.y, UV2.y)), 0.0)).xyz;
}

void fragment() {
	vec2 p = UV;
	float dist = length(VERTEX);
	NORMAL = normalize(mix(NORMAL, parejo, dot(parejo, parejo) > 0.5 ? smoothstep(15.0, 130.0, dist) : 0.0));
	// Bloques de 16 × 7.5 m, a hueso
	float fila = floor(p.y / 7.5);
	vec2 q = vec2(p.x + 8.0 * mod(fila, 2.0), p.y);
	vec2 bloque = vec2(floor(q.x / 16.0), fila);
	vec2 orilla = min(fract(q / vec2(16.0, 7.5)), 1.0 - fract(q / vec2(16.0, 7.5))) * vec2(16.0, 7.5);
	vec2 aa = max(fwidth(p), vec2(0.02));
	vec2 linea = (1.0 - smoothstep(vec2(0.07), vec2(0.07) + aa * 1.2, orilla)) * clamp(0.16 / aa, 0.0, 1.0);
	float junta = max(linea.x, linea.y);
	float suerte = azar(bloque);
	vec3 piedra = mix(vec3(0.405, 0.413, 0.402), vec3(0.545, 0.553, 0.538), COLOR.r);
	piedra *= mix(0.94, 1.05, suerte);
	// Uno que otro bloque repuesto
	piedra *= suerte > 0.975 ? 1.18 : (suerte < 0.022 ? 0.80 : 1.0);
	float detalle = texture(grano, p / 6.0).g;
	piedra *= mix(1.0, 0.72 + 0.56 * detalle, 1.0 - smoothstep(120.0, 500.0, dist));
	// Manchas grandes y escurrimientos que bajan de la cornisa
	piedra *= mix(0.88, 1.08, nube(p / 47.0));
	float chorro = nube(vec2(p.x / 3.1, p.y / 74.0)) * 0.6 + nube(vec2(p.x / 9.0, p.y / 120.0)) * 0.4;
	piedra *= mix(1.0, 0.74, smoothstep(0.52, 0.80, chorro) * (1.0 - 0.6 * COLOR.r));
	piedra *= mix(1.0, 0.66, junta);
	// Humedad al pie
	float pie = 1.0 - smoothstep(1.0, 26.0 + 16.0 * nube(vec2(p.x / 11.0, 0.5)), cota);
	piedra = mix(piedra, vec3(0.135, 0.145, 0.095), pie * 0.55);
	// Ventanas de la galería, por dentro
	vec2 marco = vec2(0.85, 3.0) - vec2(abs(mod(p.x, 9.4) - 4.7), abs(cota - alto * 0.6933));
	marco = clamp(marco / aa + 0.5, 0.0, 1.0);
	float vano = marco.x * marco.y * COLOR.b * (1.0 - step(0.3, COLOR.r));
	float asfalto = smoothstep(0.4, 0.6, COLOR.g);
	vec3 via = texture(paving, p / 7.5).rgb;
	via = vec3(dot(via, vec3(0.3333))) * 1.05;
	// En la calle p.y es la distancia al centro: doble amarilla, orillas blancas y carriles
	float m = abs(p.y);
	float ancho_y = max(fwidth(p.y), 0.02);
	float amarilla = clamp((0.09 - abs(m - 0.22)) / ancho_y + 0.5, 0.0, 1.0);
	float blanca = clamp((0.09 - abs(m - 12.0)) / ancho_y + 0.5, 0.0, 1.0);
	blanca = max(blanca, clamp((0.08 - abs(m - 6.1)) / ancho_y + 0.5, 0.0, 1.0) * step(mod(p.x, 10.0), 4.0));
	float gasta = 0.75 + 0.25 * nube(p * 1.7);
	via = mix(mix(via, vec3(0.62, 0.40, 0.06), amarilla * gasta), vec3(0.62), blanca * gasta);
	ALBEDO = mix(mix(piedra, vec3(0.9, 0.62, 0.32), vano), via, asfalto);
	EMISSION = vec3(1.0, 0.62, 0.27) * vano * 1.3;
	ROUGHNESS = 0.92;
}
