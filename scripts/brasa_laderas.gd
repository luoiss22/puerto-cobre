extends "res://scripts/brasa_caldera.gd"

## Barrios de la pared interior. Ángulos desde la boca del túnel, en el marco de La Caldera.
## La ronda queda a 112 m. Se conservan libres la boca, el puente del elevador (-30°),
## el Hotel Caldera (-134° a -64°) y el patio de La Fragua en el extremo opuesto.
enum { TELA, AZAHAR, RELOJ, FORJA, HUERTAS }
const CALLES := [
	# Barrio, extremos, centros de las escaleras sucesivas
	[TELA, 13, 52, [28, 40, 24]],
	[AZAHAR, 52, 104, [68, 86, 66]],
	[RELOJ, 104, 155, [131, 115, 139]],
	[FORJA, -156, -136, [-149, -144]],
	[HUERTAS, -62, -36, [-54, -46, -56]],
	[TELA, -24, -13, [-20]],
]
const NOMBRES := ["LOS TELARES", "EL AZAHAR", "DEL RELOJ", "LA FORJA", "LAS HUERTAS"]
const FRENTES := [136.5, 141.7, 146.9, 152.1]
## Hueco de cada escalinata en la fila de casas y en el barandal de arriba, en metros sobre la curva
const PASO_ANTES := 6.28
const PASO_DESPUES := 9.63
const BARANDAL_ANTES := 4.99
const BARANDAL_DESPUES := 9.2
const MEDIA_ESCALERA := 5.33
const PISO := 6.2
const COLORES := [
	[Color("c95346"), Color("e6ac49"), Color("298b92"), Color("e28e82"), CAL],
	[CAL, Color("f5dcae"), Color("eca162"), Color("f6c5b2"), Color("91b7a0")],
	[Color("46749c"), CAL, Color("a0c6cb"), Color("e0a13f"), Color("efe4cb")],
	[Color("a74632"), Color("dd8557"), Color("d7ae78"), Color("b8a59a"), Color("7e4643")],
	[Color("719788"), Color("e2d499"), Color("aed1bf"), CAL, Color("6086a0")],
]
const LOCALES := [
	["HILOS  LUNA", "LAS  SEDAS", "SASTRERÍA"],
	["LA  HUERTA", "FLORES  MARÍA", "PAN  DE  LEÑA"],
	["EL  PÉNDULO", "FOTO  SOL", "LA  BOTICA"],
	["HERRERÍA", "TALLER  ROJO", "METALES"],
	["LOS  PATIOS", "EL  SEMILLERO", "CAFÉ  VERDE"],
]
# Cada manzana alta ocupa una franja diferente de la ladera. Los cortes dejan ver la roca.
# [radio, altura de la acera, tramos de casas]
const ALTOS := [
	[155.7, 26.1, [[16, 47], [50, 84], [89, 132], [134, 156], [170, 177], [-179, -169], [-156, -138], [-62, -39]]],
	[159.2, 34.5, [[12, 35], [38, 67], [71, 99], [105, 133], [145, 156], [169, 182], [-177, -169], [-156, -136], [-61, -37], [-22, -9]]],
	[162.7, 42.8, [[19, 44], [47, 78], [90, 115], [121, 134], [145, 157], [169, 191], [-157, -141], [-133, -107], [-93, -73], [-67, -44], [-23, -11]]],
	[166.2, 51.4, [[23, 53], [65, 89], [96, 114], [122, 157], [-157, -148], [-143, -111], [-102, -74], [-62, -40], [-21, -11]]],
	[169.8, 59.0, [[29, 46], [77, 96], [130, 151], [-154, -126], [-94, -81], [-55, -42]]],
]

## Rumbos donde el filo tiene mirador u observatorio: ahí las azoteas quedan abajo del barandal
const MIRADORES := [62.0, 118.0, -75.0, 180.0]

var paseos: Array[PackedVector3Array] = []
var _locales_usados := {}


func calle(datos: Array) -> void:
	var barrio: int = datos[0]
	var inicio: float = datos[1]
	var fin: float = datos[2]
	var subidas: Array = datos[3]
	for nivel in subidas.size() + 1:
		var r: float = FRENTES[nivel]
		var y := nivel * PISO
		if nivel > 0:
			_anden(inicio, fin, nivel, subidas[nivel - 1])
		if nivel == subidas.size():
			_fila(barrio, inicio, fin, r, y, nivel)
			continue
		var centro: float = subidas[nivel]
		_fila(barrio, inicio, centro - rad_to_deg(PASO_ANTES / r), r, y, nivel)
		_escalinata(centro, r, y, barrio)
		_fila(barrio, centro + rad_to_deg(PASO_DESPUES / r), fin, r, y, nivel)
	# Peatones sobre la calle alta. Usan la cota de la losa, no la del terreno de abajo.
	if fin - inicio > 18.0:
		var ruta := PackedVector3Array()
		var n := ceili((fin - inicio) / 4.0)
		var piso := 2 if barrio == RELOJ or barrio == HUERTAS else 1
		for j in n + 1:
			ruta.append(spot(lerpf(inicio + 2, fin - 2, float(j) / n), FRENTES[piso] - 4.22, PISO * piso + 0.09))
		for j in range(n - 1, 0, -1):
			ruta.append(ruta[j])
		paseos.append(ruta)


func _anden(desde: float, hasta: float, nivel: int, escalera: float) -> void:
	frame = hub
	var y := nivel * PISO
	var r: float = FRENTES[nivel - 1]
	var a := deg_to_rad(desde)
	var b := deg_to_rad(hasta)
	var n := ceili((hasta - desde) / 2.2)
	var ancho := 6.4
	var radio := r - 0.85 + ancho * 0.5
	extrude("basalto", sector(a, b, r - 0.85, r + 5.55, n), y - 0.39, y, W, "adoquin", W, true)
	for i in n:
		var ang := lerpf(a, b, (i + 0.5) / n)
		var dir := Vector3(cos(ang), 0, sin(ang))
		solid(dir * radio + Vector3.UP * (y - 0.2), Vector3(ancho, 0.4, (b - a) * (r + 5.55) / n + 0.05), Basis(Vector3.UP, -ang))
	# Dos tramos con un hueco exacto frente al descanso.
	for tramo: Vector2 in [Vector2(desde, escalera + rad_to_deg(BARANDAL_ANTES / r)), Vector2(escalera + rad_to_deg(BARANDAL_DESPUES / r), hasta)]:
		if tramo.y <= tramo.x:
			continue
		var linea := []
		var pasos := ceili((tramo.y - tramo.x) / 4.0)
		for j in pasos + 1:
			var ang := deg_to_rad(lerpf(tramo.x, tramo.y, float(j) / pasos))
			linea.append(Vector3(cos(ang), 0, sin(ang)) * (r - 0.68) + Vector3.UP * y)
		railing(linea, 1.0, PATINA, 2.3)


func _escalinata(centro: float, r: float, y: float, barrio: int) -> void:
	frame = facing_hub(centro, r, y)
	# El talud de la escalera lleva piedra, azulejo y dos faroles.
	block("seco", Vector3(1.72, 2.96, -3.42), Vector3(16.25, 6.4, 6.1), W)
	var largo := MEDIA_ESCALERA
	var bajo := Vector3(-largo, 0, 1.98)
	var alto := Vector3(largo, PISO, 1.98)
	stairs(bajo, alto, 2.55, "aplanado", CAL, -0.09)
	block("aplanado", alto + Vector3(1.76, -PISO * 0.5, -0.22), Vector3(3.6, PISO, 3.05), CAL)
	var poste := Vector3(0, 0, 1.22)
	beam("metal", bajo + poste + Vector3.UP, alto + poste + Vector3.UP, 0.095, BRASS)
	for j in 9:
		var pie := bajo.lerp(alto, j / 8.0) + poste
		beam("metal", pie, pie + Vector3.UP, 0.085, PATINA)
		box("pintura", pie - Vector3.UP * 0.26, Vector3(0.68, 0.52, 0.12), PATINA if j % 2 else BRASS)
	beam("metal", alto + poste + Vector3.UP, alto + poste + Vector3(3.48, 1, 0), 0.1, BRASS)
	for x: float in [-1, 1]:
		box("luz_ambar", Vector3(largo * x, 5.73, 0.05), Vector3(0.42, 0.32, 0.47), W)
	if y == 0.0:
		var placa := Vector3(largo + 1.76, 3.19, 3.37)
		box("pintura", placa, Vector3(3.42, 1.46, 0.18), PATINA)
		sign_text("ESCALINATA", placa + Vector3(0, 0.32, 0.13), 0.28, "pintura", CAL)
		sign_text(NOMBRES[barrio], placa + Vector3(0, -0.19, 0.13), 0.49, "luz_ambar", W)
		lamp(Vector3(-largo, 4.2, 1.7), Color("ffc177"), 12.0, 1.6)


func _fila(barrio: int, desde: float, hasta: float, r: float, y: float, nivel: int) -> void:
	var largo := deg_to_rad(hasta - desde) * r
	if largo < 4.7:
		return
	var semilla := roundi(35021 + desde * 41 + y * 197)
	var lotes := RandomNumberGenerator.new()
	lotes.seed = semilla
	var n := maxi(1, roundi(largo / (10.4 if barrio == FORJA else 8.45)))
	var anterior := desde
	for i in n:
		var borde := lerpf(desde, hasta, (i + 1.0) / n)
		if i < n - 1:
			borde += rad_to_deg(lotes.randf_range(-0.84, 0.84) / r)
		var ancho := deg_to_rad(borde - anterior) * r - 0.2
		var mid := (borde + anterior) / 2
		anterior = borde
		rng.seed = semilla + i * 79
		frame = facing_hub(mid, r + rng.randf_range(0.05, 0.63), y)
		if barrio == AZAHAR and i % 3 != 1:
			cueva(semilla + i, ancho, PISO - 0.25, 6.5)
		else:
			_frente(ancho, barrio, nivel, i)
		if nivel > 0 and i % 3 == 0:
			_tendedero(ancho, barrio)


func _frente(w: float, barrio: int, nivel: int, i: int) -> void:
	var color: Color = _pick(COLORES[barrio])
	var marco: Color = _pick([VERDE, PATINA, HIERRO, Color("823734"), Color("264874")])
	var mitad := w * 0.5
	var numero := int(_locales_usados.get(barrio, 0))
	var local: bool = nivel == 0 and i % 2 == 0 and numero < LOCALES[barrio].size()
	var textura := "tezontle" if barrio == FORJA and i % 2 else "aplanado"
	block(textura, Vector3(0, 2.86, -3.26), Vector3(w, 6.48, 6.52), color if textura == "aplanado" else W)
	box("pintura", Vector3(0, 0.44, 0.02), Vector3(w, 0.88, 0.07), marco)
	box("aplanado", Vector3(0, 5.74, 0.08), Vector3(w, 0.21, 0.28), CAL)
	if local:
		var tono: Color = _pick([Color("a63436"), PATINA, Color("c27523"), Color("294876")])
		var frente := minf(6.6, w - 0.8)
		box("tablas_viejas", Vector3(0, 1.35, 0.11), Vector3(frente, 2.7, 0.21), tono)
		box("ventana_viva", Vector3(0, 1.62, 0.24), Vector3(frente - 0.46, 1.72, 0.05), W)
		for j in 3:
			box("metal", Vector3((j - 1) * frente * 0.24, 1.62, 0.3), Vector3(0.09, 1.82, 0.12), HIERRO)
		for k in 9:
			box("pintura", Vector3((k - 4) * frente / 9.0, 2.96, 1.06), Vector3(frente / 9.0, 0.13, 2.16), tono if k % 2 else CAL, Basis(Vector3.RIGHT, 0.23), false)
		var nombre: String = LOCALES[barrio][numero]
		_locales_usados[barrio] = numero + 1
		box("pintura", Vector3(0, 3.76, 0.13), Vector3(frente, 0.94, 0.25), tono)
		sign_text(nombre, Vector3(0, 3.76, 0.29), minf(0.71, frente / 8.0), "luz_ambar", W)
	else:
		var puerta := (1.0 if i % 2 else -1.0) * (mitad - 1.55)
		door(Vector3(puerta, 0, 0), Vector3.RIGHT, Vector3.BACK, 1.48, 2.64, marco, barrio != FORJA, "aplanado", CAL)
		opening(Vector3(-puerta * 0.61, 1, 0), Vector3.RIGHT, Vector3.BACK, minf(2.0, w * 0.27), 1.37, "postigo", "vidrio_b", "aplanado", CAL, marco)
		if barrio == HUERTAS or i % 2 == 0:
			_jardinera(Vector3(-puerta * 0.61, 0.71, 0.38), minf(w * 0.38, 3.0))
	for lado: float in [-1, 1]:
		var tipo := "arco" if barrio == RELOJ else "caja"
		var vidrio := "ventana_viva" if rng.randf() < 0.65 else "vidrio_c"
		opening(Vector3(lado * w * 0.235, 4.39 if local else 3.55, 0), Vector3.RIGHT, Vector3.BACK, 1.26, 1.04 if local else 1.72, tipo, vidrio, "aplanado", CAL, marco)
	if not local and (i % 3 != 0 or barrio == HUERTAS):
		var largo := w * rng.randf_range(0.59, 0.92)
		box("tablas_viejas", Vector3(0, 3.38, 0.59), Vector3(largo, 0.18, 1.32), marco, Basis.IDENTITY, false)
		box("metal", Vector3(0, 4.25, 1.17), Vector3(largo, 0.08, 0.1), marco)
		for j in 9:
			box("metal", Vector3(largo * (j / 8.0 - 0.5), 3.81, 1.17), Vector3(0.07, 0.87, 0.08), marco)
		if barrio == HUERTAS or rng.randf() < 0.35:
			_jardinera(Vector3(0, 3.65, 1.32), largo * 0.75)


func _jardinera(p: Vector3, w: float) -> void:
	box("tezontle", p, Vector3(w, 0.39, 0.54), W)
	var flor: Color = _pick([Color("ba3060"), Color("ec7048"), Color("eee0a4")])
	for j in 5:
		var at := p + Vector3(w * (j / 5.0 - 0.4), 0.14, 0.1)
		shell("hoja", at, w * 0.15, rng.randf_range(0.37, 0.62), Color("658047"), 6)
		if j % 2 == 0:
			shell("hoja", at + Vector3(0, 0.28, 0.18), 0.22, 0.27, flor, 6)


func _tendedero(w: float, barrio: int) -> void:
	var largo := w * 0.82
	for s: float in [-1, 1]:
		beam("metal", Vector3(s * largo / 2, 5.56, 0), Vector3(s * largo / 2, 5.4, 1.93), 0.066, HIERRO)
	var prev := Vector3(-largo / 2, 5.4, 1.93)
	for k in 7:
		var f := (k + 1) / 7.0
		var p := Vector3(largo * (f - 0.5), 5.4 - sin(f * PI) * 0.52, 1.93)
		beam("metal", prev, p, 0.035, HIERRO)
		var drop := Vector3(0.1, -rng.randf_range(0.58, 1.31), 0.23)
		var end := prev.lerp(p, 0.78)
		face("hoja", [prev, end, end + drop, prev + drop], CAL if k % 3 == 1 else _pick(COLORES[barrio]), Vector3.BACK)
		prev = p


## Las manzanas altas se apoyan en la roca. Los huecos entre grupos evitan que
## una línea de azoteas se prolongue de un extremo al otro del cráter.
func altos(r: float, cota: float, tramo: Array) -> void:
	var a: float = tramo[0]
	var b: float = tramo[1]
	var n := maxi(2, roundi(deg_to_rad(b - a) * r / 9.6))
	var parcelario := RandomNumberGenerator.new()
	parcelario.seed = roundi(7300 + cota * 93.0 + a * 7.0)
	var inicio := a
	for i in n:
		var fin := lerpf(a, b, (i + 1.0) / n)
		if i < n - 1:
			fin += rad_to_deg(parcelario.randf_range(-1.28, 1.28) / r)
		var mid := (inicio + fin) * 0.5
		var ancho := deg_to_rad(fin - inicio) * r - parcelario.randf_range(0.19, 0.72)
		inicio = fin
		var barrio := TELA
		if absf(mid) > 150:
			barrio = FORJA
		elif mid > 103:
			barrio = RELOJ
		elif mid > 52:
			barrio = AZAHAR
		elif mid < -34:
			barrio = HUERTAS
		rng.seed = parcelario.randi()
		var radio := r + rng.randf_range(-0.69, 0.48)
		var y := cota + rng.randf_range(-0.45, 0.82)
		var h := rng.randf_range(5.2, 9.6)
		var p := spot(mid, radio - 0.55)
		var terreno := CityGrid.ground_y(p.x, p.z) - hub.origin.y
		# En el hombro más alto, el antepecho asoma por encima del basalto.
		y = maxf(y, terreno + 0.38)
		# Desde el Camino del Filo se ve el cráter por encima de las azoteas
		var orilla := spot(mid, Volcan.RIM_R)
		var filo := maxf(CityGrid.ground_y(orilla.x, orilla.z), Volcan.roof_y(orilla.x, orilla.z)) - hub.origin.y
		var tope := filo - 0.4 + 1.2 * sin(mid * 1.7 + r)
		for rumbo: float in MIRADORES:
			if absf(wrapf(mid - rumbo, -180.0, 180.0)) < 9.0:
				tope = filo - 4.0
		h = minf(h, tope - y)
		if h < 3.1:
			continue
		frame = facing_hub(mid, radio, y)
		var base := maxf(1.0, y - terreno + 1.0)
		box("seco", Vector3(0, -base * 0.5, -3.1), Vector3(ancho + 0.2, base, 6.7), W)
		var c: Color = _pick(COLORES[barrio])
		var fondo := rng.randf_range(5.1, 7.6)
		box("aplanado", Vector3(0, h * 0.5, -fondo * 0.5), Vector3(ancho, h, fondo), c)
		solid(Vector3(0, (h - base) * 0.5, -fondo * 0.5), Vector3(ancho, h + base, fondo))
		box("pintura", Vector3(0, h - 0.1, 0.15), Vector3(ancho + 0.19, 0.34, 0.52), CAL)
		var pisos := 2 if h >= 6.85 else 1
		var huecos := 2 if ancho < 8.5 or i % 3 == 0 else 3
		var madera: Color = _pick([PATINA, MADERA, HIERRO, Color("35577b")])
		for piso in pisos:
			for j in huecos:
				var x := ancho * ((j + 0.5) / huecos - 0.5)
				var luz := "ventana_viva" if rng.randf() < 0.61 else "vidrio_c"
				var at := Vector3(x, (piso + 0.48) * h / pisos, 0)
				if barrio == FORJA:
					var alto := h / pisos - 0.96
					box(luz, at + Vector3.BACK * 0.08, Vector3(2.17, alto, 0.15), W)
					box("metal", at + Vector3.BACK * 0.18, Vector3(0.14, alto, 0.11), HIERRO)
					box("metal", at + Vector3.BACK * 0.18, Vector3(2.24, 0.13, 0.11), HIERRO)
					continue
				if barrio == AZAHAR and piso == 0:
					opening(at - Vector3.UP * 1.15, Vector3.RIGHT, Vector3.BACK, 1.58, 2.43, "arco", luz, "aplanado", CAL, madera)
					continue
				box("pintura", at + Vector3.BACK * 0.07, Vector3(1.95, 2.39, 0.14), madera)
				box(luz, at + Vector3.BACK * 0.16, Vector3(1.56, 2.04, 0.07), W)
				box("aplanado", at + Vector3(0, -1.2, 0.2), Vector3(2.19, 0.18, 0.46), CAL)
		if pisos == 2 and i % 2:
			box("tablas_viejas", Vector3(0, h / 2, 0.7), Vector3(ancho * 0.92, 0.27, 1.56), madera, Basis.IDENTITY, false)
			box("pintura", Vector3(0, h / 2 + 0.45, 1.4), Vector3(ancho * 0.92, 0.84, 0.13), madera)
		if barrio == HUERTAS:
			_jardinera(Vector3(0, h * 0.5 if pisos == 2 else 1.05, 0.53), ancho * 0.84)
		var atras := spot(mid, radio + fondo + 0.8)
		var piso_atras := maxf(CityGrid.ground_y(atras.x, atras.z) - hub.origin.y - y, 0.0)
		if h - piso_atras > 2.2:
			_espalda(ancho, h, fondo, piso_atras, huecos, i, c, madera)
		if y + h < filo - 3.0:
			_azotea(barrio, ancho, h, fondo, i)


## La cara que da al Camino del Filo: ventanas, zoclo y a veces un tendedero
func _espalda(w: float, h: float, fondo: float, piso: float, huecos: int, i: int, muro: Color, madera: Color) -> void:
	var z := -fondo
	var alto := h - piso
	var filas := 2 if alto > 5.4 else 1
	box("pintura", Vector3(0, h - 0.1, z - 0.12), Vector3(w + 0.19, 0.34, 0.46), CAL)
	box("aplanado", Vector3(0, piso + 0.35, z - 0.05), Vector3(w, 0.7, 0.1), muro.darkened(0.28))
	for fila in filas:
		for j in huecos:
			# Alguna queda tapiada para que no se vean todas iguales
			if (i * 5 + j * 3 + fila) % 7 == 0:
				continue
			var hueco := minf(1.55, alto / filas - 1.0)
			var at := Vector3(w * ((j + 0.5) / huecos - 0.5), piso + 0.2 + (fila + 0.5) * (alto - 0.3) / filas, z)
			var luz := "ventana_viva" if (i + j * 2 + fila) % 3 != 0 else "vidrio_c"
			box("pintura", at + Vector3.FORWARD * 0.07, Vector3(1.55, hueco + 0.34, 0.14), madera)
			box(luz, at + Vector3.FORWARD * 0.16, Vector3(1.18, hueco, 0.07), W)
			box("aplanado", at + Vector3(0, -hueco * 0.5 - 0.2, -0.2), Vector3(1.8, 0.16, 0.42), CAL)
			if (i + j) % 3 == 0:
				box("tezontle", at + Vector3(0, -hueco * 0.5 - 0.02, -0.3), Vector3(1.3, 0.24, 0.3), W)
				for k in 3:
					shell("hoja", at + Vector3((k - 1) * 0.42, -hueco * 0.5 + 0.08, -0.3), 0.24, 0.32, Color("658047") if k != 1 else Color("ba3060"), 6)


func _azotea(barrio: int, w: float, h: float, d: float, i: int) -> void:
	var pos := Vector3(0, h, -d * 0.5)
	if barrio == FORJA:
		# Dientes de sierra y respiraderos en la colonia de los fundidores.
		for s: float in [-1, 1]:
			box("lamina_oxidada", pos + Vector3(w * 0.25 * s, 0.65, 0), Vector3(w * 0.54, 0.19, d + 0.7), W, Basis(Vector3.BACK, 0.32), false)
			box("ventana_viva", pos + Vector3(w * (0.25 * s + 0.23), 0.63, 0), Vector3(0.18, 1.35, d), W)
		if i % 3 == 0:
			chimney(pos + Vector3(0, 0.85, 1), CENIZA)
	elif barrio == AZAHAR and i % 3 != 1:
		shell("aplanado", pos, minf(w * 0.45, d * 0.49), rng.randf_range(1.6, 3.3), CAL, 14)
	elif barrio == RELOJ or i % 4 == 0:
		var telero := w * 0.5
		var pico := Vector3(0, telero * 0.44, 0)
		for s: float in [-1, 1]:
			var alero := Vector3(telero * s, 0, 0)
			box("teja_negra", pos + (alero + pico) * 0.5, Vector3(alero.distance_to(pico) + 0.35, 0.19, d + 0.66), W, Basis(Vector3.BACK, -s * atan(0.44)), false)
			var frente := pos + Vector3.BACK * d * 0.5 * s
			face("aplanado", [frente + Vector3.LEFT * telero, frente + pico, frente + Vector3.RIGHT * telero], CAL, Vector3.BACK * s)
	elif i % 2 == 1:
		# Pérgola con un paño de sombra sobre pilotes.
		var color: Color = _pick(COLORES[barrio])
		for x: float in [-1, 1]:
			for z: float in [-1, 1]:
				box("tablas_viejas", pos + Vector3(x * w * 0.31, 1.1, z * 1.84), Vector3(0.15, 2.2, 0.15), MADERA)
		box("pintura", pos + Vector3.UP * 2.22, Vector3(w * 0.69, 0.15, 4.3), color, Basis.IDENTITY, false)
	else:
		revolve("metal", pos, [Vector2(0.78, 0), Vector2(0.92, 0.33), Vector2(0.9, 1.96), Vector2(0, 2.21)], HIERRO, 10)
		beam("metal", pos + Vector3.LEFT * 1.6, pos + Vector3(-1.6, 3.8, 0), 0.068, HIERRO)
		for j in 3:
			box("metal", pos + Vector3(-1.6, 3.7 - j * 0.29, 0), Vector3(1.83 - j * 0.36, 0.05, 0.06), HIERRO)


func campanario() -> void:
	# Reloj de azulejo sobre la plaza de las escalinatas.
	frame = facing_hub(139, 158.7, 34.5)
	block("basalto", Vector3(0, -4.8, -4.5), Vector3(11, 10.0, 9.7), W)
	block("aplanado", Vector3(0, 8, -4.5), Vector3(9.2, 16, 9), Color("e9ae48"))
	for y: float in [1, 8, 15.8]:
		box("aplanado", Vector3(0, y, -4.5), Vector3(10, 0.56, 9.9), CAL)
	for x: float in [-3.8, 3.8]:
		box("aplanado", Vector3(x, 8, 0.08), Vector3(0.64, 16, 0.36), CAL)
		for z: float in [-8.3, -0.7]:
			block("aplanado", Vector3(x, 18.45, z), Vector3(1.1, 5.0, 1.1), CAL)
	for x: float in [-2.25, 0, 2.25]:
		opening(Vector3(x, 2, 0), Vector3.RIGHT, Vector3.BACK, 1.46, 4.5, "arco", "ventana_viva", "basalto", W)
	var centro := Vector3(0, 11.88, 0.3)
	var cara := []
	for j in 36:
		var a := TAU * j / 36.0
		cara.append(centro + Vector3(cos(a), sin(a), 0) * 3.0)
	face("luz_ambar", cara, W, Vector3.BACK)
	for j in 12:
		var b := Basis(Vector3.BACK, TAU * j / 12.0)
		box("metal", centro + b * Vector3(0, 2.55, 0.12), Vector3(0.19, 0.57, 0.12), PATINA, b)
	for punta: Vector3 in [Vector3(-1.37, 0.85, 0), Vector3(1.7, 1.26, 0)]:
		beam("metal", centro + Vector3.BACK * 0.17, centro + punta + Vector3.BACK * 0.17, 0.27, HIERRO)
	box("aplanado", Vector3(0, 21, -4.5), Vector3(9.7, 0.85, 9.7), CAL)
	revolve("metal", Vector3(0, 17.1, -4.5), [Vector2(1.82, 0), Vector2(1.19, 0.58), Vector2(0.9, 2.31), Vector2(0.27, 2.61), Vector2(0.25, 3.9)], BRASS, 18)
	shell("pintura", Vector3(0, 21.4, -4.5), 4.45, 5.4, PATINA, 26)
	revolve("metal", Vector3(0, 26.6, -4.5), [Vector2(0.56, 0), Vector2(0.06, 2.61)], BRASS, 10)
	lamp(Vector3(0, 18, -2.2), Color("ffb151"), 10, 2.5)

