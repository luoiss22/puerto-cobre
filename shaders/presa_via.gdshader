shader_type spatial;

// Calzada de los puentes de la tierra nueva: el mismo asfalto y las mismas rayas que shaders/ensanche_terreno.gdshader.
// UV.x = distancia al eje con signo, en las medidas de StreetPlan.street_distance (7 en la orilla)
uniform sampler2D paving : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = abs(UV.x);
	float cerca = 1.0 - smoothstep(45.0, 150.0, length(VERTEX));
	float aa = clamp(fwidth(UV.x), 0.02, 0.4);
	vec3 c = texture(paving, mundo.xz / 7.5).rgb;
	vec3 via = mix(c, vec3(dot(c, vec3(0.3333))) * vec3(1.03, 1.0, 0.97), 0.8) * 1.08;
	via = mix(via, vec3(0.78, 0.55, 0.14), (1.0 - smoothstep(0.08, 0.08 + aa, abs(d - 0.22))) * cerca * 0.8);
	via = mix(via, vec3(0.80, 0.79, 0.74), (1.0 - smoothstep(0.08, 0.08 + aa, abs(d - 6.3))) * cerca * 0.7);
	ALBEDO = via;
	ROUGHNESS = 0.9;
}
