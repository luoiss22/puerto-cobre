// La terracería se mezcla con grava y huellas irregulares en los acotamientos.
vec3 rodada(vec2 p, float d, vec3 via, vec3 seco, float medio) {
	float grava = mota(p * 3.4) * 0.48 + mota(p * 1.37) * 0.52;
	float desvio = (medio - 0.5) * 0.7 + (grava - 0.5) * 0.24;
	float rueda = abs(abs(d - 3.0 + desvio) - 1.02);
	float huella = 1.0 - smoothstep(0.07, 0.36, rueda);
	vec3 gastado = via * mix(0.73, 1.08, grava) * (1.0 - 0.14 * huella);
	float hierba = smoothstep(4.7, 6.95, d + desvio + grava) * smoothstep(0.31, 0.72, medio + grava * 0.24);
	return mix(gastado, seco * 0.81, hierba * 0.9);
}
