shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D views : source_color, filter_linear_mipmap, repeat_disable;

void vertex() {
	// Dirección horizontal en los ejes de cada palmera, incluida su rotación original.
	vec3 eye = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec2 local_eye = vec2(dot(eye, MODEL_MATRIX[0].xyz), dot(eye, MODEL_MATRIX[2].xyz));
	vec2 front = normalize(local_eye);
	VERTEX.xz = vec2(front.y, -front.x) * VERTEX.x;
	float index = mod(floor(atan(front.x, front.y) * (16.0 / TAU) + 0.5), 16.0);
	vec2 tile = vec2(mod(index, 4.0), floor(index / 4.0));
	UV = (tile + UV) * 0.25;
}

void fragment() {
	vec4 palm = texture(views, UV);
	ALBEDO = palm.rgb;
	ALPHA = palm.a;
	ALPHA_SCISSOR_THRESHOLD = 0.36;
}
