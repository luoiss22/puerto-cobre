shader_type spatial;
render_mode cull_disabled;

uniform sampler2D plaster : source_color, repeat_enable, filter_linear_mipmap;
// Teja de barro de Poly Haven (CC0) para los techos inclinados
uniform sampler2D tiles : repeat_enable, filter_linear_mipmap;
uniform float tiles_luma = 0.37;
uniform vec3 paint_a : source_color;
uniform vec3 paint_b : source_color;
// 0 de día y 1 de noche; la cambia plata.gd
global uniform float noche;
varying vec2 surface_m;
varying vec3 room;
varying float tint;
varying float slope_y;

// El GLB usa color lineal con oclusión horneada. Las ventanas tienen
// coordenadas por panel en U [2, 3]. Los demás valores de U eligen acabado.
void vertex() {
	vec3 p = VERTEX * length(MODEL_MATRIX[0].xyz);
	vec3 n = abs(NORMAL);
	surface_m = n.y > 0.65 ? p.xz : vec2(n.x > n.z ? p.z : p.x, p.y);
	tint = fract(dot(MODEL_MATRIX[3].xz, vec2(0.127, 0.351)));
	slope_y = NORMAL.y;
	room = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float joint(float x, float width) {
	float aa = max(fwidth(x), 0.001);
	return (1.0 - smoothstep(width, width + aa, abs(fract(x + 0.5) - 0.5)))
		* (1.0 - smoothstep(0.12, 0.48, aa));
}

void fragment() {
	vec3 base = COLOR.rgb;
	float roughness = 0.86;
	vec3 glow = vec3(0.0);
	if (UV.x > 1.5) {
		vec2 pane = vec2(UV.x - 2.0, UV.y);
		float mullions = max(joint(pane.x * 2.0, 0.022), joint(pane.y, 0.042));
		mullions = max(mullions, joint(pane.y - 0.74, 0.014));
		float blinds = joint(surface_m.y * 7.0, 0.11);
		float glare = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		base *= (0.56 + 0.85 * pane.y) * (1.0 - 0.23 * blinds);
		base += vec3(0.16, 0.23, 0.26) * glare;
		base = mix(base, vec3(0.028, 0.032, 0.033), mullions);
		roughness = mix(0.18, 0.65, mullions);
		// Un cuarto cada tres metros; unos prendidos y otros no
		vec3 cell = floor(room / 3.0);
		float lit = step(0.52, fract(sin(dot(cell, vec3(12.99, 78.23, 37.72))) * 43758.55));
		glow = vec3(1.0, 0.72, 0.38) * lit * noche * (1.0 - mullions) * (1.0 - 0.3 * blinds);
	} else if (slope_y > 0.3 && slope_y < 0.97 && UV.x < 0.7) {
		// Techos inclinados: teja de barro con el tono del modelo
		vec3 tile = texture(tiles, surface_m * vec2(0.42, 0.38)).rgb;
		base *= clamp(dot(tile, vec3(0.333)) / tiles_luma, 0.35, 1.7);
		base = mix(base, base * tile / vec3(0.57, 0.313, 0.169) * 0.5, 0.35);
		roughness = 0.8;
	} else {
		vec3 grain = texture(plaster, surface_m * 0.27).rgb;
		base *= clamp(0.62 + dot(grain, vec3(0.28)), 0.68, 1.20);
		if (UV.x < 0.1) {
			vec3 paint = mix(paint_a, paint_b, tint);
			base *= mix(vec3(1.0), paint, smoothstep(0.18, 0.56, min(base.r, base.g)) * 0.8);
		} else if (UV.x < 0.3) {
			base *= 1.0 - 0.42 * joint(surface_m.x * 5.5, 0.016);
		} else if (UV.x < 0.5) {
			vec2 brick = surface_m * vec2(2.8, 6.0);
			brick.x += mod(floor(brick.y), 2.0) * 0.5;
			base = mix(base, vec3(0.36, 0.31, 0.25), max(joint(brick.x, 0.025), joint(brick.y, 0.045)));
		} else if (UV.x < 0.7) {
			base *= 0.90 + 0.10 * cos(surface_m.x * 31.4) - 0.25 * joint(surface_m.y * 3.0, 0.04);
		} else {
			roughness = 0.43;
		}
	}
	ALBEDO = OUTPUT_IS_SRGB ? sqrt(max(base, vec3(0.0))) : base;
	ROUGHNESS = roughness;
	EMISSION = glow;
}
