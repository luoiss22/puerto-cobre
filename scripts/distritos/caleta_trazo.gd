extends "res://scripts/distritos/base_trazo.gd"

## La Caleta: pueblo de pescadores por fuera de la muralla, entre la Ronda de la Ribera y el mar. Al oriente de la
## Calzada del Sur la Loma de la Capilla baja en cuatro terrazas; al poniente, la Loma de los Molinos en dos.
## Todo se mide con dos números: `g`, los grados desde el centro de la isla, y `s`, los metros tierra adentro
## desde la orilla del mar (GranPlata.shore), así que las terrazas siguen la curva de la playa.

const NOMBRE := "LA CALETA"
const DESDE := 73.6
const HASTA := 101.4
## Piso del malecón y del pie de las terrazas
const BAJO := 5.3
## Muro del malecón, y muro de contención de cada terraza (metros desde la orilla)
const MALECON := 45.6
const MUROS := [70.4, 85.4, 99.4]
## Lo que sube cada terraza en lo más alto de su loma: al oriente y al poniente
const SUBE_ORIENTE := [5.0, 4.3, 3.9]
const SUBE_PONIENTE := [4.4, 4.0, 0.0]
## La punta de piedra del faro: grados, metros desde la orilla
const FARO := Vector2(75.1, 24.0)


static func contiene(p: Vector2) -> bool:
	return gajo_ribera(p) and GranPlata.shore(p) > -110.0


static func gajo_ribera(p: Vector2) -> bool:
	var g := rad_to_deg(angulo(p))
	return g > DESDE and g < HASTA and GranPlata.del_muro(0, p) > 94.0


## Punto a `s` metros tierra adentro de la orilla
static func sitio(g: float, s: float) -> Vector2:
	var a := deg_to_rad(g)
	var r := GranPlata.costa(a) - s
	for k in 6:
		r += GranPlata.shore(GranPlata.polar(r, a)) - s
	return GranPlata.polar(r, a)


## Línea que sigue la orilla del mar
static func contorno(s: float, g0: float, g1: float, paso := 0.12) -> PackedVector2Array:
	var linea := PackedVector2Array()
	var n := maxi(1, ceili(absf(g1 - g0) / paso))
	for i in n + 1:
		linea.append(sitio(lerpf(g0, g1, float(i) / n), s))
	return linea


static func _cuesta(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return lerpf(t, t * t * (3.0 - 2.0 * t), 0.25)


## Qué tan alta es la loma a lo largo de la playa, de 0 a 1
static func loma(g: float) -> float:
	if g < 90.0:
		return _cuesta(81.95, 85.5, g) * (1.0 - _cuesta(86.5, 89.75, g))
	return _cuesta(90.9, 93.8, g) * (1.0 - _cuesta(95.8, 98.8, g))


## Nivel del piso de la terraza k (0 el malecón, 3 lo alto)
static func nivel(k: int, g: float) -> float:
	var y := BAJO
	var sube: Array = SUBE_ORIENTE if g < 90.0 else SUBE_PONIENTE
	for i in k:
		y += float(sube[i]) * loma(g)
	return y


static func calles() -> Array:
	var ribera := func(g: float) -> Vector2: return GranPlata._nodo(GranPlata._ronda_costera, deg_to_rad(g))
	var malecon := [ribera.call(78.6), sitio(79.15, 72.0), sitio(79.9, 58.0), sitio(80.8, 52.0)]
	for g: float in [81.9, 83.0, 84.1, 85.2, 86.3, 87.4, 88.5]:
		malecon.append(sitio(g, 52.0))
	malecon.append(sitio(90.0, 52.0))
	var capilla := [ribera.call(81.7), sitio(82.35, 109.0), sitio(83.2, 106.0), sitio(84.1, 110.0), sitio(85.0, 118.5), sitio(85.9, 121.0), sitio(86.8, 120.0), sitio(87.7, 119.0), sitio(88.6, 114.0), sitio(89.4, 112.0), sitio(90.0, 111.0)]
	var redes := [sitio(90.0, 52.0)]
	for g: float in [91.3, 92.4, 93.5, 94.6, 95.7, 96.8, 97.9, 98.8]:
		redes.append(sitio(g, 52.0))
	redes.append_array([sitio(99.7, 58.0), sitio(100.35, 78.0), sitio(100.65, 108.0), ribera.call(100.9)])
	var molinos := [sitio(90.0, 95.5), sitio(91.0, 97.0), sitio(92.2, 97.5), sitio(93.4, 97.5), sitio(94.6, 97.2), sitio(95.8, 97.0), sitio(96.9, 98.5), sitio(97.8, 106.0), sitio(98.5, 121.0), ribera.call(98.95)]
	return [
		["Malecón de los Pescadores", curva(malecon), StreetPlan.ANGOSTA, Ensanche.Piso.LOSA],
		["Cuesta de la Capilla", curva(capilla), StreetPlan.ANGOSTA, Ensanche.Piso.LOSA],
		["Calle de las Redes", curva(redes), StreetPlan.ANGOSTA, Ensanche.Piso.LOSA],
		["Cuesta de los Molinos", curva(molinos), StreetPlan.ANGOSTA, Ensanche.Piso.LOSA],
	]


static func relieve(p: Vector2, y: float) -> float:
	if not gajo_ribera(p):
		return y
	var s := GranPlata.shore(p)
	var g := rad_to_deg(angulo(p))
	var d := GranPlata.del_muro(0, p)
	var quiero := BAJO
	if s > 60.0 and loma(g) > 0.0:
		var sube: Array = SUBE_ORIENTE if g < 90.0 else SUBE_PONIENTE
		var alza := 0.0
		for k in 3:
			alza += float(sube[k]) * smoothstep(float(MUROS[k]) + 1.7, float(MUROS[k]) + 4.9, s)
		# Atrás baja hacia la Ronda: en dos escalones al oriente, en uno al poniente
		var atras := 0.45 * smoothstep(131.0, 134.5, d) + 0.55 * smoothstep(141.0, 144.5, d) if g < 90.0 else smoothstep(130.4, 133.8, d)
		quiero += alza * loma(g) * atras
	var arena := GranPlata.playa(p)
	var f := smoothstep(0.0, lerpf(12.0 + 3.0 * sin(p.x * 0.11 + p.y * 0.09), 62.0, arena), s)
	# La punta del faro
	var q := p.distance_to(sitio(FARO.x, FARO.y))
	if q < 34.0:
		quiero += 6.4 * (1.0 - smoothstep(8.0, 17.0, q + 1.6 * sin(p.x * 0.4) + 1.2 * sin(p.y * 0.33)))
	# gran_plata.gd baja después todo hacia la playa: aquí se cuenta para que el malecón y las terrazas queden parejos
	var tierra := lerpf(5.5, GranPlata.SEA_Y - 0.6 + (quiero - GranPlata.SEA_Y + 0.6) / maxf(f, 0.3), smoothstep(MALECON - 2.6, MALECON + 1.0, s))
	if q < 34.0:
		tierra = maxf(tierra, GranPlata.SEA_Y - 0.6 + (quiero - GranPlata.SEA_Y + 0.6) / maxf(f, 0.35)) if quiero > BAJO + 0.6 else tierra
	return lerpf(y, tierra, smoothstep(DESDE, DESDE + 0.7, g) * (1.0 - smoothstep(HASTA - 0.9, HASTA, g)))


static func pisado(p: Vector2) -> float:
	var g := rad_to_deg(angulo(p))
	return smoothstep(77.6, 78.6, g) * (1.0 - smoothstep(HASTA - 1.0, HASTA - 0.2, g))
