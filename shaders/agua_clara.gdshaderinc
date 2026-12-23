// Cuánta agua hay entre la superficie y lo que se ve detrás. De cerca deja ver el fondo;
// de lejos el agua queda sólida, como antes, y tapa lo que no tiene suelo dibujado.
uniform sampler2D hondura : hint_depth_texture, filter_nearest, repeat_disable;

float agua_tapa(vec3 v, vec2 uv, mat4 inversa, float turbia) {
	vec4 atras = inversa * vec4(vec3(uv, textureLod(hondura, uv, 0.0).r) * 2.0 - 1.0, 1.0);
	float grueso = max(0.0, length(atras.xyz / atras.w) - length(v));
	return max(1.0 - exp(-grueso * turbia), smoothstep(14.0, 44.0, length(v)));
}
