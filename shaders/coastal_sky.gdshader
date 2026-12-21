shader_type sky;

uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;

void sky() {
	// Sin mipmaps: donde se unen las orillas del panorama salía una raya punteada
	vec3 light = textureLod(panorama, SKY_COORDS, 0.0).rgb;
	// Comprimir reflejos del sol sin perder las nubes cercanas.
	vec3 exposed = light * 0.92;
	COLOR = exposed / (vec3(1.0) + exposed * 0.66);
}
