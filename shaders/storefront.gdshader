shader_type spatial;

varying vec3 local_position;
varying vec3 to_eye;

void vertex() {
	vec3 axis = normalize(MODEL_MATRIX[0].xyz);
	vec3 outward = -normalize(MODEL_MATRIX[2].xyz);
	vec3 eye = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	to_eye = vec3(dot(eye, axis), eye.y, dot(eye, outward));
	local_position = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), 2.94, 0.1);
}

void fragment() {
	// Proyectar la vista sobre repisas y lámparas situadas detrás del escaparate.
	vec2 slope = to_eye.xy / max(0.12, to_eye.z);
	vec2 back = local_position.xy - slope * 2.35;
	vec2 display = local_position.xy - slope * 0.62;
	float bay = fract(back.x / 2.9);
	float lit = 1.0 - smoothstep(0.3, 0.48, abs(bay - 0.5));
	float shelf = 1.0 - smoothstep(0.0, 0.045, abs(mod(display.y + 0.1, 0.47) - 0.23));
	float blinds = step(0.72, fract(back.y * 7.0));
	float lamp = 1.0 - smoothstep(0.0, 0.065, abs(back.y - 0.81));
	float fading = 1.0 - smoothstep(13.0, 44.0, length(to_eye));
	float front = smoothstep(0.04, 0.65, normalize(to_eye).z) * fading;
	vec3 room = vec3(0.11, 0.075, 0.045) * lit * (0.55 + 0.35 * blinds);
	room += vec3(0.85, 0.51, 0.18) * lamp * lit;
	room *= 1.0 - shelf * step(display.y, 0.42) * 0.84;
	ALBEDO = vec3(0.025, 0.061, 0.077);
	EMISSION = front * room;
	METALLIC = 0.47;
	ROUGHNESS = 0.19;
}
