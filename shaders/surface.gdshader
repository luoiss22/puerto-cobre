shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform bool asphalt = false;
varying vec3 world_position;

float grain(vec3 point) {
	return fract(sin(dot(point, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fine = grain(floor(world_position * (asphalt ? 110.0 : 42.0)));
	float broad = grain(floor(world_position * 2.0));
	float variation = mix(0.87, 1.07, fine) * mix(0.94, 1.02, broad);
	if (asphalt) {
		float seam = step(0.985, fract(world_position.x * 0.17 + sin(world_position.z * 0.19) * 0.02));
		variation *= 1.0 - seam * 0.13;
	}
	ALBEDO = base_color.rgb * variation;
	ROUGHNESS = asphalt ? 0.97 : 0.87;
}
