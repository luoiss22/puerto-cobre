shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform bool separate_lens = false;
uniform float rear_start = 1.5;
varying vec3 model_position;

void vertex() {
	model_position = VERTEX;
}

void fragment() {
	float lens = 1.0;
	if (!separate_lens) {
		// Los coches importados llevan las calaveras en la textura de la carrocería
		if (model_position.z < rear_start || abs(model_position.x) < 0.2 || model_position.y < 0.5) {
			discard;
		}
		vec3 pigment = texture(paint, UV).rgb;
		float red = pigment.r - 1.6 * max(pigment.g, pigment.b);
		lens = smoothstep(0.025, 0.12, red);
	}
	ALBEDO = vec3(1.0, 0.046, 0.012);
	ALPHA = 0.92 * lens;
}
