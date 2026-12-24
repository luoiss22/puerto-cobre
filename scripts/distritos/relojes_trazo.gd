extends "res://scripts/distritos/base_trazo.gd"

## Los Relojes: el barrio más viejo, a los lados de la puerta del puente. Nadie lo planeó: los callejones siguen
## por donde pasaban las cabras, se abren en plazuelas y suben al cerrito de la iglesia.

const NOMBRE := "LOS RELOJES"

## Cerrito de la iglesia de San Destiempo, entre la ronda y el Callejón del Tictac: arriba queda plano
const CERRITO := Vector2(2492, -352)
const CERRITO_NIVEL := 20.75


static func contiene(p: Vector2) -> bool:
	return gajo(p, 1, 136.0, 226.0)


## Pares de ángulo en grados y lugar entre los dos muros (0 al pie del de adentro, 1 al pie del de afuera)
static func _por(n: Array) -> PackedVector2Array:
	var puntos := []
	for i in range(0, n.size(), 2):
		puntos.append(franja(1, deg_to_rad(float(n[i])), float(n[i + 1])))
	return curva(puntos, 7.0)


static func calles() -> Array:
	var losa := Ensanche.Piso.LOSA
	return _remata([
		["Callejón del Péndulo", _por([180, .75, 181.7, .717, 183.5, .69, 185.3, .75, 187.2, .69, 189.3, .76, 191.2, .72, 193, .63, 195, .5]), StreetPlan.CALLEJON, losa],
		["Calle de las Campanas", _por([192, .69, 194, .76, 196.3, .82, 198.8, .74, 201, .70, 203.4, .79, 206, .82, 208.2, .73, 210, .69, 212.5, .76, 215, .83, 217.6, .74, 219.8, .66, 222, .5]), StreetPlan.CALLEJON, losa],
		["Cuesta de los Relojeros", _por([188.3, .5, 188.7, .58, 189.6, .66, 189.9, .75, 191.2, .84, 191.0, .93, 192.5, .96, 194.2, .90, 194.6, .80]), StreetPlan.CALLEJON, losa],
		["Callejón del Tictac", _por([180, .24, 181.8, .27, 183.5, .20, 185.6, .24, 187.4, .32, 189.6, .29, 191.2, .19, 193.8, .13, 196, .18, 197.8, .27, 199.3, .37, 200, .5]), StreetPlan.CALLEJON, losa],
		["Pasaje del Arco", _por([184.6, .5, 185.0, .41, 184.4, .33, 184.6, .22]), StreetPlan.CALLEJON, losa],
		["Calle del Ocaso", _por([197.2, .24, 199.5, .19, 202, .13, 204.6, .21, 207.3, .29, 210, .24, 212.3, .15, 215, .18, 217.4, .28, 219.6, .25, 221.8, .33, 223.6, .5]), StreetPlan.ANGOSTA, losa],
		["Callejón del Segundero", _por([180, .83, 178.3, .79, 176.4, .85, 174, .78, 172, .69, 169.6, .74, 167.4, .81, 165, .74, 163.2, .63, 162, .5]), StreetPlan.CALLEJON, losa],
		["Calle de la Arena", _por([180, .31, 177.8, .25, 175.3, .31, 173, .22, 170.4, .16, 167.6, .24, 165, .30, 162, .24, 159, .15, 156, .20, 153, .29, 150, .22, 147, .16, 144, .25, 141.3, .33, 139, .5]), StreetPlan.ANGOSTA, losa],
		["Callejón de la Llave", _por([172, .5, 171.4, .41, 172.3, .32, 171.6, .17]), StreetPlan.CALLEJON, losa],
		["Calle de la Media Luna", _por([157.5, .5, 156.8, .64, 154.4, .75, 152, .82, 150, .76, 147.6, .70, 145, .79, 142.6, .74, 141.6, .62, 142.2, .5]), StreetPlan.CALLEJON, losa],
		["Callejón del Gallo", _por([205.3, .5, 204.8, .6, 205.6, .7, 204.8, .81]), StreetPlan.CALLEJON, losa],
		["Pasaje del Minutero", _por([215.2, .5, 214.6, .41, 215.3, .3, 214.6, .17]), StreetPlan.CALLEJON, losa],
	])


## Las puntas que quedan cerca de otra calle del barrio se pasan un metro de su eje, para que el cruce las una
static func _remata(lista: Array) -> Array:
	for item: Array in lista:
		var linea: PackedVector2Array = item[1]
		for i: int in [0, linea.size() - 1]:
			var cerca := 9.0
			var punto := linea[i]
			for otra: Array in lista:
				if otra[0] == item[0]:
					continue
				var l: PackedVector2Array = otra[1]
				for k in l.size() - 1:
					var q := Geometry2D.get_closest_point_to_segment(linea[i], l[k], l[k + 1])
					if q.distance_to(linea[i]) < cerca:
						cerca = q.distance_to(linea[i])
						punto = q + (q - linea[1 if i == 0 else i - 1]).normalized()
			linea[i] = punto
		item[1] = linea
	return lista


static func relieve(p: Vector2, y: float) -> float:
	var d := p.distance_to(CERRITO)
	if d > 40.0:
		return y
	# Orilla dispareja, para que no parezca un pastel, y un corte donde va la escalinata
	var a := (p - CERRITO).angle()
	var alto := smoothstep(36.0 + 2.0 * sin(a * 3.0 + 0.6), 21.5, d)
	if p.x < CERRITO.x:
		alto = lerpf(alto, smoothstep(25.0, 20.5, d), smoothstep(8.5, 5.0, absf(p.y - CERRITO.y)))
	return lerpf(y, CERRITO_NIVEL, alto)


## Pasto en el cerrito y en los traspatios, tierra y laja donde se camina
static func pisado(p: Vector2) -> float:
	if p.distance_to(CERRITO) < 37.0:
		return 0.0
	var n := sin(p.x * 0.031 + 1.0) * sin(p.y * 0.027) + 0.5 * sin(p.x * 0.083 + p.y * 0.061)
	return 1.0 - 0.85 * smoothstep(-0.25, 0.35, n)
