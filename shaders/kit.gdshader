shader_type spatial;
render_mode cull_back;

// Modelos horneados por tools/bake_kits.gd. El color de vértice va en sRGB.
// Los muros son cerrados, así que se descartan las caras traseras; las lonas y velas
// usan la copia de dos caras que arma KitCatalog.
// Alfa 0 marca los muros que toman la pintura de cada lote (INSTANCE_CUSTOM.rgb).
// Las texturas de aplanado y de teja (Poly Haven, CC0) se proyectan en el espacio
// del mundo: el aplanado en los muros y la teja en los techos inclinados, con el
// color del modelo encima para que cada casa conserve el suyo.

uniform sampler2D plaster : repeat_enable, filter_linear_mipmap;
uniform sampler2D tiles : repeat_enable, filter_linear_mipmap;
uniform sampler2D stone : repeat_enable, filter_linear_mipmap;
// Zócalos y muros de contención: mampostería de piedra con el color del lote
uniform bool masonry = false;
// Color medio de cada textura, para que el detalle no cambie el tono del modelo
uniform vec3 plaster_mean = vec3(0.449, 0.353, 0.234);
uniform vec3 tiles_mean = vec3(0.57, 0.313, 0.169);
uniform vec3 stone_mean = vec3(0.307, 0.275, 0.229);

// 0 de día y 1 de noche; la cambia plata.gd
global uniform float noche;

varying vec3 paint;
varying float height_m;
varying vec3 world_p;
varying vec3 world_n;
varying float wear;

void vertex() {
	paint = INSTANCE_CUSTOM.rgb;
	height_m = VERTEX.y * length(MODEL_MATRIX[1].xyz);
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	// Cada casa envejece distinto: unas más deslavadas que otras
	wear = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 43758.5453);
}

// Coordenadas sobre la cara: a lo largo de la cara y hacia abajo por la pendiente
vec2 face_uv(vec3 p, vec3 n) {
	vec3 along = cross(vec3(0.0, 1.0, 0.0), n);
	along = dot(along, along) < 0.0001 ? vec3(1.0, 0.0, 0.0) : normalize(along);
	vec3 down = cross(n, along);
	return vec2(dot(p, along), dot(p, down));
}

void fragment() {
	vec3 base = COLOR.rgb;
	vec3 n = normalize(world_n);
	vec2 uv = face_uv(world_p, n);
	float roughness = 0.88;
	// Los vidrios del kit vienen como caras azuladas sin pintura del lote; los tinacos, casi negros, no cuentan
	float dark = max(base.r, max(base.g, base.b));
	bool glass = noche > 0.0 && !masonry && COLOR.a > 0.5 && abs(n.y) < 0.2 && height_m > 0.8 && dark > 0.24 && dark < 0.72 && base.b > base.r * 1.08 && base.b > base.g * 0.98;
	bool painted = COLOR.a < 0.5 && dot(paint, paint) > 0.0001;
	bool reddish = base.r > base.g * 1.25 && base.r > base.b * 1.45;
	bool roof = n.y > 0.3 && n.y < 0.97 && reddish && !painted;
	if (masonry) {
		vec3 tint = dot(paint, paint) > 0.0001 ? paint : base;
		base = texture(stone, uv * 0.45).rgb * tint / stone_mean * 0.85;
		roughness = 0.92;
	} else if (roof) {
		// Teja de barro: unas 2.5 hileras por metro
		vec3 tile = texture(tiles, uv * vec2(0.42, 0.38)).rgb;
		base = tile * base / tiles_mean;
		roughness = 0.8;
	} else {
		if (painted) {
			base = paint * (0.86 + 0.14 * base.r);
			// Guardapolvo: la franja baja del muro lleva el mismo color más oscuro
			base *= height_m < 0.95 ? 0.7 : 1.0;
		}
		// Aplanado de cal en muros y pisos: grano fino y manchas grandes
		// Solo cuenta el claroscuro de la textura, no su tono de barro
		float grain = dot(texture(plaster, uv * 0.22).rgb / plaster_mean, vec3(0.333));
		float blotch = dot(texture(plaster, uv * 0.045 + vec2(0.37, 0.11)).rgb / plaster_mean, vec3(0.333));
		float amount = painted ? 0.4 : 0.25;
		base *= mix(1.0, grain, amount) * mix(1.0, blotch, 0.25 + 0.2 * wear);
	}
	// Salpicado de polvo al pie de los muros
	base *= mix(0.8, 1.0, smoothstep(0.0, 1.4, height_m));
	base = clamp(base, vec3(0.0), vec3(1.0));
	ALBEDO = OUTPUT_IS_SRGB ? base : pow(base, vec3(2.2));
	ROUGHNESS = roughness;
	if (glass) {
		vec3 cell = floor(world_p / 3.0);
		float lit = step(0.5, fract(sin(dot(cell, vec3(12.99, 78.23, 37.72))) * 43758.55));
		EMISSION = vec3(1.0, 0.72, 0.38) * lit * noche * 0.9;
	}
}
