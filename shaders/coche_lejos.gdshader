shader_type spatial;
// Coche entero en una sola pieza. El color va en los vértices; con alfa 0 es la pintura.
uniform vec3 pintura : source_color = vec3(0.5);
varying flat float es_pintura;

void vertex() {
	es_pintura = 1.0 - COLOR.a;
}

void fragment() {
	ALBEDO = mix(COLOR.rgb, pintura, step(0.5, es_pintura));
	ROUGHNESS = mix(0.55, 0.3, step(0.5, es_pintura));
	METALLIC = mix(0.0, 0.25, step(0.5, es_pintura));
}
