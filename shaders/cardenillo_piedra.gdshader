shader_type spatial;
render_mode cull_disabled;

// La misma proyección de isla_triplanar.gdshader, por los dos lados: los muros curvos y los pisos
// de Isla Cardenillo son láminas abiertas y de un solo lado quedaban huecos.
uniform sampler2D surface_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_meters = 3.0;
uniform float roughness_value = 0.85;
varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = abs(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz));
}

void fragment() {
	vec3 w = pow(world_normal, vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 p = world_position / tile_meters;
	vec3 tex = texture(surface_tex, p.zy).rgb * w.x + texture(surface_tex, p.xz).rgb * w.y + texture(surface_tex, p.xy).rgb * w.z;
	ALBEDO = tex * COLOR.rgb * 1.25;
	ROUGHNESS = roughness_value;
}
