shader_type spatial;
render_mode cull_disabled;

uniform vec4 fabric_color : source_color = vec4(0.17, 0.25, 0.34, 1.0);
varying vec3 fabric_position;

void vertex() {
	fabric_position = VERTEX;
}

void fragment() {
	float thread = sin(fabric_position.y * 180.0 + fabric_position.x * 35.0)
		* sin(fabric_position.z * 150.0 + fabric_position.x * 90.0);
	ALBEDO = fabric_color.rgb * (1.0 + thread * 0.025);
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
}
