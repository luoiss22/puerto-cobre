shader_type spatial;
render_mode cull_disabled;

void fragment() {
	// 25 franjas sobre la curva. El color de cada toldo viene del MultiMesh.
	float u = UV.x * 12.5;
	float width = clamp(fwidth(u) * 0.5, 0.001, 0.25);
	float stripe = abs(fract(u + 0.25) - 0.5);
	float cream = smoothstep(0.25 - width, 0.25 + width, stripe);
	ALBEDO = mix(COLOR.rgb, vec3(0.965, 0.906, 0.765), cream);
	ROUGHNESS = 0.94;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
