shader_type spatial;
render_mode cull_back;

// Modelos horneados por tools/bake_kits.gd. El color de vértice va en sRGB.
// Los muros son cerrados, así que se descartan las caras traseras; las lonas y velas
// usan la copia de dos caras que arma KitCatalog.
// Alfa 0 marca los muros que toman la pintura de cada lote (INSTANCE_CUSTOM.rgb).
varying vec3 paint;
varying float height_m;

void vertex() {
	paint = INSTANCE_CUSTOM.rgb;
	height_m = VERTEX.y * length(MODEL_MATRIX[1].xyz);
}

void fragment() {
	vec3 base = COLOR.rgb;
	if (COLOR.a < 0.5 && dot(paint, paint) > 0.0001) {
		base = paint * (0.86 + 0.14 * base.r);
		// Guardapolvo: la franja baja del muro lleva el mismo color más oscuro
		base *= height_m < 0.95 ? 0.7 : 1.0;
	}
	// Salpicado de polvo al pie de los muros
	base *= mix(0.8, 1.0, smoothstep(0.0, 1.4, height_m));
	ALBEDO = OUTPUT_IS_SRGB ? base : pow(base, vec3(2.2));
	ROUGHNESS = 0.88;
}
