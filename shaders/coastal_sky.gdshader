shader_type sky;

uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;

void sky() {
	vec3 light = texture(panorama, SKY_COORDS).rgb;
	// Comprimir reflejos del sol sin perder las nubes cercanas.
	vec3 exposed = light * 0.92;
	COLOR = exposed / (vec3(1.0) + exposed * 0.66);
}
