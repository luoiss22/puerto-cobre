shader_type spatial;
render_mode cull_disabled;

// Malla ciclónica (0), alambre de púas (1) y reja de barrotes (2), calados sobre un plano. UV en metros.
// El hilo se engruesa con la distancia para que no parpadee, y al fondo se va deshaciendo
uniform int tipo = 0;

void fragment() {
	float dist = length(VERTEX);
	float px = max(fwidth(UV.x), fwidth(UV.y));
	float tapa = 0.0;
	if (tipo == 0) {
		vec2 q = vec2(UV.x + UV.y, UV.x - UV.y) / 0.14;
		vec2 d = abs(fract(q) - 0.5) * 0.14;
		tapa = 1.0 - smoothstep(0.006, 0.006 + px * 1.2, 0.07 - max(d.x, d.y));
		tapa = mix(tapa, 0.16, smoothstep(0.03, 0.08, px));
		tapa = max(tapa, step(3.13, UV.y));
	} else if (tipo == 1) {
		float hilo = abs(fract(UV.y / 0.45 + 0.5) - 0.5) * 0.45;
		tapa = 1.0 - smoothstep(0.012, 0.012 + px, hilo);
		float pua = length(vec2(abs(fract(UV.x / 0.35) - 0.5) * 0.35, hilo));
		tapa = max(tapa, 1.0 - smoothstep(0.03, 0.03 + px, pua));
		tapa *= 1.0 - smoothstep(0.05, 0.16, px);
	} else {
		float barra = abs(fract(UV.x / 0.16) - 0.5) * 0.16;
		tapa = 1.0 - smoothstep(0.018, 0.018 + px, 0.08 - barra);
		tapa = mix(tapa, 0.35, smoothstep(0.05, 0.12, px));
		tapa = max(tapa, max(1.0 - smoothstep(0.03, 0.04, abs(UV.y - 1.75)), 1.0 - smoothstep(0.03, 0.04, abs(UV.y - 0.2))));
	}
	// Tramado en vez de transparencia: no hay que ordenar los planos
	float trama = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (tapa <= trama * 0.96 + 0.02) {
		discard;
	}
	ALBEDO = tipo == 2 ? vec3(0.02, 0.021, 0.024) : vec3(0.30, 0.31, 0.32);
	METALLIC = tipo == 2 ? 0.2 : 0.55;
	ROUGHNESS = 0.55;
}
