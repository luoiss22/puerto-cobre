// Desde el vuelo lejano, conservar la familia de arcilla de cada lote.
// kind 0.10 identifica teja en las mallas reducidas.
vec3 teja_lejana(float semilla) {
	float lote = fract(semilla * 13.317);
	vec3 tono = mix(vec3(.70,.39,.245),vec3(.49,.246,.16),smoothstep(.0,.56,lote));
	tono = mix(tono,vec3(.682,.534,.40),smoothstep(.55,.78,lote));
	return mix(tono,vec3(.34,.41,.42),smoothstep(.78,.92,lote));
}
