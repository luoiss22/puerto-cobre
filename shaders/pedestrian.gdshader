shader_type spatial;

instance uniform vec4 jacket_color : source_color = vec4(0.1, 0.2, 0.17, 1.0);
instance uniform vec4 shirt_color : source_color = vec4(0.65, 0.6, 0.5, 1.0);
instance uniform vec4 pants_color : source_color = vec4(0.04, 0.06, 0.09, 1.0);

void fragment() {
	vec3 fabric = COLOR.rgb;
	if (COLOR.a > 0.85) {
		fabric = pants_color.rgb;
	} else if (COLOR.a > 0.5) {
		fabric = shirt_color.rgb;
	} else if (COLOR.a > 0.2) {
		fabric = jacket_color.rgb;
	}
	ALBEDO = fabric;
	ROUGHNESS = 0.95;
}
