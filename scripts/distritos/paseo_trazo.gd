extends "res://scripts/distritos/base_trazo.gd"

## Paseo del Cobre: el centro elegante, entre la puerta del puente y el cerro del palacio. La Calzada del Puente es
## el Paseo principal. De tres plazas (la Estrella, las Musas y la Concordia) salen diagonales que cortan las rondas.

const NOMBRE := "PASEO DEL COBRE"
## Lo que queda más cerca de la glorieta es de Las Quintas
const PALACIO := 175.0

const LAGO := Vector2(3203, 221)
const LAGO_MEDIA := Vector2(47, 26)
const LAGO_GIRO := -0.40
const LAGO_Y := 18.75
## Islita del kiosco de música, en medidas del lago
const ISLA := Vector2(15, 7)
const ISLA_RADIO := 9.0
## Manzana del parque
const PARQUE := [Vector2(3306, 99), Vector2(3109, 213), Vector2(3166, 304), Vector2(3411, 236), Vector2(3372, 200)]
## Explanadas: [centro, radio parejo, radio donde vuelve al terreno, nivel]
const LLANOS := [[Vector2(3112, -204), 34.0, 78.0, 19.05], [Vector2(3326, 188), 21.0, 44.0, 25.6], [Vector2(3344, 449), 26.0, 60.0, 19.0]]


static func contiene(p: Vector2) -> bool:
	return p.distance_squared_to(GranPlata.CENTRO) > PALACIO * PALACIO and gajo(p, 2, 95.0, 265.0)


static func real(grados: float) -> Vector2:
	var a := deg_to_rad(grados)
	return GranPlata.polar(GranPlata._ronda_real(a), a)


static func palacio(grados: float) -> Vector2:
	var a := deg_to_rad(grados)
	return GranPlata.polar(GranPlata._ronda_palacio(a), a)


static func calles() -> Array:
	var estrella := real(180.0)
	var losa := Ensanche.Piso.LOSA
	var asfalto := Ensanche.Piso.ASFALTO
	return [
		["Avenida de la Ópera", PackedVector2Array([Vector2(3112, -60), Vector2(3112, -118), Vector2(3112, -176)]), 6.0, losa],
		["Calle de los Músicos", curva([real(190.0), Vector2(3040, -170), Vector2(3112, -176), Vector2(3178, -164), palacio(192.5)]), StreetPlan.ANGOSTA, losa],
		["Diagonal de los Plateros", PackedVector2Array([estrella, palacio(155.0)]), StreetPlan.CALLE, losa],
		["Avenida de los Cisnes", PackedVector2Array([palacio(120.0), real(139.0), GranPlata.polar(692.0, deg_to_rad(151.2))]), StreetPlan.CALLE, asfalto],
		["Diagonal de la Concordia", curva([palacio(101.0), Vector2(3412, 372), real(120.0), Vector2(3196, 478), Vector2(3126, 462)]), StreetPlan.CALLE, losa],
		["Avenida de los Tilos", curva([palacio(240.0), Vector2(3204, -371), real(210.0), Vector2(2880, -401)]), StreetPlan.AVENIDA, asfalto],
		["Calle de los Naranjos", curva([palacio(219.0), Vector2(3228, -384), Vector2(3180, -456), real(225.0)]), StreetPlan.ANGOSTA, losa],
		["Avenida de las Magnolias", curva([estrella, Vector2(2902, -150), Vector2(2868, -285), Vector2(2880, -401), Vector2(2956, -512), Vector2(3062, -588), Vector2(3160, -662), Vector2(3226, -686), Vector2(3322, -706), Vector2(3390, -636), Vector2(3432, -520), palacio(253.0)]), StreetPlan.CALLE, asfalto],
		["Calle de los Joyeros", curva([estrella, Vector2(2912, 26), Vector2(2903, 122), Vector2(2972, 212), Vector2(3040, 252), Vector2(3088, 352), Vector2(3126, 462), Vector2(3240, 532), Vector2(3338, 612), Vector2(3424, 598), real(101.0)]), StreetPlan.ANGOSTA, losa],
		["Calle de los Embajadores", curva([palacio(143.0), Vector2(3344, 44), Vector2(3336, -60), Vector2(3352, -160), palacio(228.0)]), StreetPlan.ANGOSTA, losa],
	]


# --- Relieve ------------------------------------------------------------------------------

## Medidas del lago: menor que 1 es agua. La orilla no es una elipse perfecta
static func lago(p: Vector2) -> float:
	var q := (p - LAGO).rotated(-LAGO_GIRO)
	if q.length() > 160.0:
		return 9.0
	var a := q.angle()
	return (q / LAGO_MEDIA).length() + 0.07 * sin(a * 3.0 + 0.7) + 0.04 * sin(a * 5.0)


static func isla(p: Vector2) -> float:
	return (p - LAGO).rotated(-LAGO_GIRO).distance_to(ISLA)


static func relieve(p: Vector2, y: float) -> float:
	for item: Array in LLANOS:
		var d := p.distance_to(item[0])
		if d < float(item[2]):
			y = lerpf(float(item[3]), y, smoothstep(float(item[1]), float(item[2]), d))
	var k := lago(p)
	if k < 2.4:
		y = lerpf(LAGO_Y + 0.55, y, smoothstep(1.2, 2.4, k))
		y = lerpf(LAGO_Y - 1.7, y, smoothstep(0.78, 1.1, k))
		y = lerpf(LAGO_Y + 0.7, y, smoothstep(ISLA_RADIO - 1.0, ISLA_RADIO + 5.0, isla(p)))
	return y


static func en_parque(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, PackedVector2Array(PARQUE))


## Adentro de las manzanas hay jardín; lo empedrado va en las banquetas y plazas de paseo.gd
static func pisado(_p: Vector2) -> float:
	return 0.0
