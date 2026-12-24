class_name Costa
extends RefCounted

## Costa de Puerto Cobre: puntas y caletas que rompen el cuadrado de la ciudad, la dársena de
## la marina con su canal al mar, las escolleras y el muelle recto de carga del norte.
## CityGrid e Isla toman de aquí la altura; borde_mundo.gd pone encima lo construido.
## El sur no cambia: ahí el relieve lo comparte Isla Brasa. Coordenadas en metros (X, Z).

## Dársena de la marina y canal que cruza la costera por el puente levadizo
const DARSENA := Rect2(330, -34, 70, 90)
const CANAL_Z := 26.0
const CANAL_HALF := 12.0
const CANAL_FIN := 640.0
const FONDO := -7.0
## Eje y media anchura de la losa levadiza: avenida, ciclovía y andador
const PUENTE_X := 419.5
const PUENTE_HALF := 12.0
const PUENTE_LARGO := 13.5
## Muelle de carga: de MUELLE.x a MUELLE.y, con el cantil a MUELLE_FUERA metros del muro
const MUELLE := Vector2(176, 404)
const MUELLE_FUERA := 24.0
## Puntas de tierra: [punto del muro, ancho, cuánto salen]
const PUNTAS := [
	[Vector2(456, -340), 66.0, 58.0], [Vector2(456, -62), 46.0, 12.0], [Vector2(456, 330), 58.0, 84.0],
	[Vector2(-456, -272), 74.0, 72.0], [Vector2(-456, -84), 44.0, 30.0], [Vector2(-456, 252), 76.0, 60.0],
	[Vector2(-300, -456), 78.0, 66.0], [Vector2(-104, -456), 52.0, 24.0], [Vector2(62, -456), 58.0, 44.0],
]
## Escolleras a los lados de la boca del canal
const ESCOLLERAS := [
	[Vector2(462, 10.4), Vector2(496, 9.6), Vector2(534, 1.0)],
	[Vector2(462, 42.2), Vector2(508, 43.0), Vector2(556, 47.0)],
]
const ESCOLLERA_Y := 1.2
const FARO := Vector2(553, 46.8)

## Miradores del poniente: z y nombre
const MIRADORES := {
	-186.0: "MIRADOR DE LA CRUZ", -22.0: "MIRADOR EL VIENTO", 62.0: "MIRADOR LA CALETA",
	146.0: "MIRADOR DEL MINERO", 366.0: "MIRADOR PONIENTE",
}
## Pasos del muro poniente, de sur a norte: [z, media anchura]. Los miradores y las salidas a las puntas
const PASOS := [[366.0, 8.7], [252.0, 4.0], [146.0, 8.7], [62.0, 8.7], [-22.0, 8.7], [-84.0, 4.0], [-186.0, 8.7], [-272.0, 4.0]]

## Entradas a la playa entre las dunas y centro del peñón de Punta Lomas
const DUNA_PASOS := [-398.0, -304.0, -216.0]
const PENON := Vector2(502, 344)
## Con la feria, la punta de la playa pública es más ancha que la de PUNTAS[0]
const PUNTA_PLAYA := [Vector2(456, -326), 92.0, 76.0]

## Costa oriente con la Feria del Mar; false deja el malecón de canchas
static var feria: bool = Ajustes.valor("mapa", "feria")

enum Suelo { ARENA, PASTO, ANDADOR, CONCRETO }


static func activa() -> bool:
	return Isla.enabled and StreetPlan.COAST in StreetPlan.active


static func _tramo(p: Vector2, puntos: Array) -> float:
	var best := INF
	for i in range(1, puntos.size()):
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, puntos[i - 1], puntos[i]).distance_to(p))
	return best


## Metros de tierra que se agregan más allá del muro frente a p
static func saliente(p: Vector2) -> float:
	var b := CityGrid._border_cache
	var c := p.clamp(Vector2(-b, -b), Vector2(b, b))
	var out := 0.0
	for i in PUNTAS.size():
		var punta: Array = PUNTA_PLAYA if i == 0 and feria else PUNTAS[i]
		var d: float = c.distance_to(punta[0]) / float(punta[1])
		if d < 2.6:
			out += float(punta[2]) * exp(-d * d)
	# Orilla irregular, más donde hay más tierra
	var a := c.x * 0.71 + c.y
	return out + (4.5 * sin(a * 0.052) + 2.6 * sin(a * 0.131 + 1.1)) * smoothstep(4.0, 26.0, out)


## Altura fuera del muro de la ciudad; `edge` es la del pie del muro
static func outer(p: Vector2, edge: float) -> float:
	var b := CityGrid._border_cache
	var out := p.distance_to(p.clamp(Vector2(-b, -b), Vector2(b, b)))
	if p.y < -b and p.x >= MUELLE.x and p.x <= MUELLE.y:
		return lerpf(edge, Isla.SEABED, smoothstep(MUELLE_FUERA, MUELLE_FUERA + 2.0, out))
	# Playa donde la ciudad está baja y acantilado donde está alta
	var cliff := smoothstep(7.0, 18.0, edge)
	var t := out - saliente(p)
	var h := lerpf(edge, Isla.SEABED, smoothstep(2.0, lerpf(70.0, 32.0, cliff), t))
	if feria and p.x > b:
		h = _playa(p, h, t, edge)
	h += cliff * smoothstep(3.0, 9.0, out) * (1.3 * sin(p.x * 0.19 + p.y * 0.07) + 1.0 * sin(p.y * 0.23 - p.x * 0.05))
	if p.x > b:
		for arm: Array in ESCOLLERAS:
			h = maxf(h, ESCOLLERA_Y - maxf(0.0, _tramo(p, arm) - 2.6 - 4.0 * smoothstep(12.0, 4.0, p.distance_to(FARO))) * 0.85)
	return h


## Relieve propio del oriente: playa tendida y dunas al norte, peñón con pozas en Punta Lomas
static func _playa(p: Vector2, h: float, t: float, edge: float) -> float:
	if p.y < -164.0:
		# La arena entra al agua más despacio que en el resto de la costa
		h = lerpf(edge, Isla.SEABED, smoothstep(0.0, 112.0, t))
		var d := p.x - CityGrid._border_cache - 14.0 - 4.0 * sin(p.y * 0.05)
		var pasos := 1.0
		for z: float in DUNA_PASOS:
			pasos *= smoothstep(4.5, 10.0, absf(p.y - z))
		var puntas := smoothstep(-440.0, -424.0, p.y) * (1.0 - smoothstep(-196.0, -178.0, p.y))
		return h + 2.0 * exp(-d * d / 34.0) * (0.62 + 0.28 * sin(p.y * 0.13) + 0.2 * sin(p.y * 0.31 + 1.0)) * pasos * puntas
	var lejos := p.distance_to(PENON)
	if lejos < 34.0:
		h += 9.0 * (1.0 - smoothstep(4.0, 34.0, lejos))
	return h


## Excava la dársena y el canal
static func carve(p: Vector2, height: float) -> float:
	if p.x < DARSENA.position.x or p.x > CANAL_FIN or p.y < DARSENA.position.y or p.y > DARSENA.end.y:
		return height
	var basin := minf(minf(p.x - DARSENA.position.x, DARSENA.end.x - p.x), minf(p.y - DARSENA.position.y, DARSENA.end.y - p.y))
	var canal := CANAL_HALF - absf(p.y - CANAL_Z) if p.x > DARSENA.end.x - 6.0 else -1.0
	var inside := maxf(basin, canal)
	return minf(height, lerpf(height, FONDO, clampf(inside / 2.0, 0.0, 1.0)))


static func build_streets() -> void:
	if activa():
		# Con cuarto valor la losa trae su propio nivel y barrios_nuevos.gd no la dibuja
		StreetPlan.decks.append([Vector2(PUENTE_X, CANAL_Z - PUENTE_LARGO), Vector2(PUENTE_X, CANAL_Z + PUENTE_LARGO), PUENTE_HALF, Vector2.ZERO])


## Calles que sí cruzan la franja del borde: las de los tres puentes
static func calle(x: float, z: float) -> bool:
	if Ensanche.calle(x, z):
		return true
	if x > 0.0 and absf(z) < 416.0:
		return absf(absf(z) - 153.0) < 10.4
	return z > 0.0 and absf(x - Volcan.CAUSE_X) < CityGrid.ASPHALT_HALF


## Qué se pisa en la franja entre la calle del borde y el muro
static func suelo(x: float, z: float) -> int:
	if x > absf(z):
		return Suelo.ANDADOR
	if z < -absf(x) and x > MUELLE.x - 6.0:
		return Suelo.CONCRETO
	return Suelo.PASTO


## La franja del borde, fuera de la última avenida
static func franja(x: float, z: float) -> bool:
	return maxf(absf(x), absf(z)) > CityGrid.half_extent() + CityGrid.ASPHALT_HALF
