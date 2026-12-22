shader_type spatial;
render_mode cull_disabled, depth_draw_never;

// Escalones del Órgano de Mar bajo el agua. El mar del juego es opaco, así que esta lámina va
// pegada a la superficie y pinta lo que se vería abajo: sigue la mirada dentro del agua hasta
// tocar un escalón y lo apaga con la profundidad.
uniform vec2 centro;
uniform float radio = 34.0;
uniform float huella = 1.6;
uniform float peralte = 0.42;
// Profundidad del escalón que queda a flor de agua
uniform float primero = 0.08;
uniform sampler2D piedra : source_color, filter_linear_mipmap, repeat_enable;
global uniform float noche;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float fondo(float r) {
	return primero + peralte * max(0.0, ceil((radio - r) / huella));
}

void fragment() {
	vec3 ojo = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 mira = normalize(world_position - ojo);
	// Al entrar al agua el rayo se endereza
	vec2 avance = mira.xz * 0.75 / max(0.45, -mira.y);
	vec2 onda = vec2(sin(world_position.x * 1.7 + TIME * 1.3), cos(world_position.z * 1.9 + TIME * 1.1)) * 0.05;
	float hondo = 0.0;
	vec2 q = world_position.xz;
	for (int i = 0; i < 40; i++) {
		hondo += 0.1;
		q = world_position.xz + avance * hondo + onda;
		if (hondo >= fondo(length(q - centro))) {
			break;
		}
	}
	float r = length(q - centro);
	float parte = fract((radio - r) / huella);
	vec3 losa = texture(piedra, q / 3.2).rgb;
	// Canto claro de cada escalón y sombra al pie del siguiente
	losa *= mix(1.18, 0.62, smoothstep(0.0, 0.10, parte) * (1.0 - smoothstep(0.10, 0.45, parte)));
	float claro = exp(-hondo * 0.62);
	ALBEDO = losa * mix(vec3(0.16, 0.52, 0.52), vec3(0.95), claro) * mix(1.0, 0.35, noche);
	ALPHA = 0.92 * exp(-hondo * 0.42) * smoothstep(3.9, 2.2, hondo);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}
