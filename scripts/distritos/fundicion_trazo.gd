extends "res://scripts/distritos/base_trazo.gd"

## La Fundición: el barrio donde se fundía el cobre, a los lados de la puerta del norte. Calles rectas y anchas que
## siguen las naves, cortadas en diagonal por las vías que salían del Patio del Tren.

const NOMBRE := "LA FUNDICIÓN"

## Donde se juntan Ladrillo, Chimenea y la ronda: la esquina del horno
const NUDO := Vector2(3302, -1104.5)
## Patios que quedan a nivel: [centro, eje, medidas medias, altura]. Las alturas son las del terreno en su centro
const PATIOS := [
	[Vector2(3222, -988), -0.12, Vector2(58, 44), 18.4],
	[Vector2(3193, -1150), 0.02, Vector2(66, 30), 12.2],
	[Vector2(2862, -1090), -0.42, Vector2(30, 30), 13.0],
	[Vector2(3512, -1127), 0.13, Vector2(26, 26), 14.8],
	[Vector2(3985, -1025), 0.38, Vector2(46, 22), 13.8],
	[Vector2(3950, -890), 0.42, Vector2(27, 25), 18.7],
]


static func contiene(p: Vector2) -> bool:
	return gajo(p, 1, 226.0, 300.0)


static func en_franja(grados: float, t: float) -> Vector2:
	return franja(1, deg_to_rad(grados), t)


## Donde una calle nace de otra, las dos llevan el mismo punto: así se unen. En las de la isla se cruza justo en un
## nodo, y las vueltas quedan lejos del cruce
static func calles() -> Array:
	return [
		["Calle de San Eloy", PackedVector2Array([Vector2(2896, -923), Vector2(2827.5, -1013), Vector2(2755, -1100)]), StreetPlan.CALLE, Ensanche.Piso.ASFALTO],
		["Calle de los Caldereros", PackedVector2Array([Vector2(2755, -1100), Vector2(2847, -1131.5), Vector2(2975, -1170), Vector2(3099, -1197), Vector2(3289, -1192), Vector2(3446, -1168), Vector2(3582, -1152)]), StreetPlan.CALLE, Ensanche.Piso.LOSA],
		["Calle del Ladrillo", PackedVector2Array([Vector2(2896, -923), Vector2(3075, -995.5), NUDO]), StreetPlan.CALLE, Ensanche.Piso.LOSA],
		["Calle de la Chimenea", PackedVector2Array([Vector2(3333, -1022), NUDO, Vector2(3289, -1192)]), StreetPlan.CALLE, Ensanche.Piso.LOSA],
		["Calle del Estaño", PackedVector2Array([Vector2(3333, -1022), Vector2(3464, -1022), Vector2(3610, -1002.5), Vector2(3682, -992.5), Vector2(3745, -983), Vector2(3903, -943), Vector2(3916, -937.5), Vector2(4054, -877)]), StreetPlan.CALLE, Ensanche.Piso.LOSA],
		["Calle de la Laminadora", PackedVector2Array([Vector2(3582, -1152), Vector2(3749, -1117), Vector2(3897, -1084), Vector2(3950, -1072), Vector2(3966, -1065.5), Vector2(4126, -1003)]), StreetPlan.CALLE, Ensanche.Piso.ASFALTO],
		["Diagonal del Riel", PackedVector2Array([Vector2(3682, -992.5), Vector2(3790.5, -1040.5), Vector2(3897, -1084)]), StreetPlan.CALLE, Ensanche.Piso.LOSA],
		["Callejón de la Escoria", PackedVector2Array([Vector2(3059, -1086), Vector2(3099, -1197)]), StreetPlan.CALLEJON, Ensanche.Piso.LOSA],
		["Calle de los Tres Hornos", PackedVector2Array([Vector2(2909, -1046), Vector2(2847, -1131.5)]), StreetPlan.ANGOSTA, Ensanche.Piso.LOSA],
		["Callejón del Gasómetro", PackedVector2Array([Vector2(3916, -937.5), Vector2(3949, -995.5), Vector2(3966, -1065.5)]), StreetPlan.ANGOSTA, Ensanche.Piso.LOSA],
	]


static func relieve(p: Vector2, y: float) -> float:
	for patio: Array in PATIOS:
		var q := (p - (patio[0] as Vector2)).rotated(-float(patio[1])).abs() - (patio[2] as Vector2)
		var d := q.max(Vector2.ZERO).length()
		if d < 22.0:
			y = lerpf(float(patio[3]), y, smoothstep(0.0, 22.0, d))
	return y
