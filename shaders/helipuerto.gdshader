shader_type spatial;
// Losa de helipuerto: concreto con juntas, aro amarillo, H y luces en la orilla. La cara de arriba se dibuja en metros
uniform float lado = 16.0;
varying vec3 sitio;
varying vec3 cara;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float nube(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

float dentro(float d) {
	float w = fwidth(d) + 0.004;
	return 1.0 - smoothstep(-w, w, d);
}

float caja(vec2 p, vec2 medio) {
	vec2 q = abs(p) - medio;
	return max(q.x, q.y);
}

void vertex() {
	sitio = VERTEX;
	cara = NORMAL;
}

void fragment() {
	vec2 p = sitio.xz;
	float r = length(p);
	float grano = nube(p * 0.7) * 0.6 + nube(p * 5.0) * 0.4;
	vec3 color = mix(vec3(0.36, 0.35, 0.33), vec3(0.50, 0.485, 0.455), grano);
	float luz = 0.0;
	if (cara.y > 0.5) {
		vec2 junta = abs(fract(p / 4.0 + 0.5) - 0.5) * 4.0;
		color *= 1.0 - 0.35 * dentro(min(junta.x, junta.y) - 0.02);
		// Pintura gastada
		float gasto = smoothstep(0.15, 0.5, nube(p * 3.1 + 9.0) * 0.6 + nube(p * 11.0) * 0.4);
		float aro = dentro(abs(r - 6.6) - 0.2);
		float letra = max(max(dentro(caja(abs(p) - vec2(1.75, 0.0), vec2(0.4, 2.7))), dentro(caja(p, vec2(1.5, 0.38)))), 0.0);
		float orilla = dentro(-(caja(p, vec2(lado * 0.5 - 0.35)) + 0.16)) ;
		color = mix(color, vec3(0.80, 0.50, 0.05), aro * gasto);
		color = mix(color, vec3(0.86, 0.80, 0.68), letra * gasto);
		color = mix(color, vec3(0.62, 0.56, 0.46), orilla * 0.5 * gasto);
		// Ocho luces verdes al ras
		float a = floor(atan(p.y, p.x) / 0.7853982 + 0.5) * 0.7853982;
		luz = dentro(length(p - vec2(cos(a), sin(a)) * 7.45) - 0.11);
		color = mix(color, vec3(0.2, 0.9, 0.5), luz);
	}
	ALBEDO = color;
	EMISSION = vec3(0.1, 0.9, 0.4) * luz * 1.4;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
