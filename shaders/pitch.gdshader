shader_type spatial;
render_mode cull_back;
varying vec2 field;
void vertex() {
	field = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz - vec2(0.0,260.0);
}
void fragment() {
	vec2 p = abs(field);
	float mark = min(p.x,abs(length(p)-8.0));
	mark = min(mark, abs(max(p.x-42.0,p.y-25.0)));
	mark = min(mark, abs(max(abs(p.x-35.0)-7.0,p.y-15.0)));
	mark = min(mark, abs(max(abs(p.x-39.0)-3.0,p.y-8.0)));
	float stripe = step(0.5, fract(field.x/12.0));
	vec3 turf = mix(vec3(0.045,0.27,0.102),vec3(0.058,0.34,0.13),stripe);
	float line = (1.0-smoothstep(0.085,0.14+min(fwidth(mark),0.10),mark)) * step(p.x,42.15) * step(p.y,25.15);
	ALBEDO = mix(turf,vec3(0.85,0.88,0.76),line);
	ROUGHNESS = 0.92;
}
