// La arcilla, la sal y la cocción cambian de una casa a otra.
// Reducir el contraste subpíxel evita bandas negras al sobrevolar.
vec3 esmalte(vec3 base, float horno_id, vec2 uv, float dist, float veta) {
	float lote = fract(horno_id * 13.317);
	vec3 tono = mix(vec3(0.59,0.175,0.074),vec3(0.29,0.088,0.047),smoothstep(0.0,0.56,lote));
	tono = mix(tono,vec3(0.47,0.28,0.145),smoothstep(0.55,0.78,lote));
	tono = mix(tono,vec3(0.16,0.205,0.207),smoothstep(0.78,0.92,lote));
	vec2 t = uv / vec2(0.235,0.36);
	float canal = abs(fract(t.x)-0.5)*2.0;
	float detalle = mix(0.62,1.14,canal)*mix(0.68,1.0,smoothstep(0.0,0.17,fract(t.y)));
	detalle *= mix(0.79,1.16,azar(floor(t)));
	return mix(base,tono,0.85)*mix(detalle,0.85,smoothstep(19.0,72.0,dist))*mix(0.86,1.11,veta);
}
