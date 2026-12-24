class_name Muralla
extends RefCounted

## Los tres muros de la Isla Amurallada: gris, lisos, con el pie curvo, costillas de orilla redonda, una
## sola cornisa y una puerta en cada rumbo. Aquí va la forma; muralla_mundo.gd la dibuja y la carga por
## tramos. Diseño de referencia: tools/muro_redondeado.py.
## Medidas locales: u a lo largo, o hacia afuera desde el eje y z sobre el suelo.

const ALTOS := [300.0, 330.0, 360.0]
const NOMBRES := ["MURO DE LA RIBERA", "MURO DE LOS CAMPOS", "MURO REAL"]
const VANO := 45.0
## Vanos por tramo de carga
const POR_TRAMO := 6
## Una costilla cada tantos vanos: 135 m. POR_TRAMO tiene que ser múltiplo
const COSTILLA_CADA := 3
const PUERTA := 15.0
const PUERTA_Z := 31.0
const PORTAL := Vector2(29.0, 62.0)
const PORTAL_DENTRO := Vector2(21.0, 53.0)
const FRENTE := 81.0
const FONDO := -17.4
const HUNDE := 12.0
## Calle de arriba, bajo el lomo de los pretiles
const PISO := 2.4

## Elevador junto a cada puerta: a cuántos vanos, y a cuántos metros del eje queda el centro de la cabina
const ELEVADOR_VANO := 1.5
const ELEVADOR_O := 27.8
const ELEVADOR_PASO := 5.3

## Altura de cada cabina: cuatro por muro
static var cabinas := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])


## Lo que se va juntando de una malla
class Hechura:
	var puntos := PackedVector3Array()
	var normales := PackedVector3Array()
	var uv := PackedVector2Array()
	## Hacia dónde ve la cara lisa, sin costillas; cero si no aplica
	var cara := PackedVector2Array()
	var color := PackedColorArray()
	var indices := PackedInt32Array()


## Por muro: puntos del eje cada metro y medio más o menos, su normal y lo andado
static var _ejes: Array[Dictionary] = []
static var _elevadores: Array[Vector4] = []


static func activa() -> bool:
	return GranPlata.enabled and Ajustes.valor("mapa", "muralla")


## Eje del muro con lo andado desde la puerta del oriente. Las puertas caen en los cuartos de vuelta
static func trazo(muro: int) -> Dictionary:
	if _ejes.is_empty():
		for k in 3:
			var puntos := PackedVector2Array()
			var andado := PackedFloat32Array()
			var total := 0.0
			for i in GranPlata.VUELTA + 1:
				var p := GranPlata.polar(GranPlata.eje(k, TAU * i / GranPlata.VUELTA), TAU * i / GranPlata.VUELTA)
				if i > 0:
					total += p.distance_to(puntos[-1])
				puntos.append(p)
				andado.append(total)
			_ejes.append({"puntos": puntos, "andado": andado, "largo": total})
	return _ejes[muro]


## Vanos entre dos puertas, en grupos completos de costilla a costilla
static func vanos_en(largo: float) -> int:
	return COSTILLA_CADA * roundi(largo / (VANO * COSTILLA_CADA))


## A cuántos metros de la puerta del oriente queda el elevador de cada puerta
static func elevador_u(muro: int, cual: int) -> float:
	var p := puertas(muro)
	var ancho := (p[cual + 1] - p[cual]) / vanos_en(p[cual + 1] - p[cual])
	return p[cual] + ELEVADOR_VANO * ancho


static func sitio_elevador(k: int) -> Vector4:
	if _elevadores.is_empty():
		for i in 12:
			_elevadores.append(en(i / 4, elevador_u(i / 4, i % 4)))
	return _elevadores[k]


## Calle de arriba, puente o cabina de elevador del muro que pasa por aquí, o -INF
static func piso(p: Vector2, near_y: float) -> float:
	if not GranPlata.contains(p) or not activa():
		return -INF
	for k in 12:
		var q := sitio_elevador(k)
		var d := p - Vector2(q.x, q.y)
		if d.length_squared() > 1600.0:
			continue
		var o := d.x * q.z + d.y * q.w
		if absf(d.y * q.z - d.x * q.w) > ELEVADOR_PASO:
			continue
		if absf(o + ELEVADOR_O) < 8.7 and absf(near_y - cabinas[k]) < 4.0:
			return cabinas[k]
		var calle: float = GranPlata.NIVELES[k / 4] + ALTOS[k / 4] - PISO
		if o > -ELEVADOR_O + 8.6 and o < -13.0 and absf(near_y - calle) < 8.0:
			return calle
	if near_y < 200.0:
		return -INF
	for muro in 3:
		var y: float = GranPlata.NIVELES[muro] + ALTOS[muro] - PISO
		if absf(near_y - y) < 8.0 and absf(GranPlata.del_muro(muro, p)) < 13.6:
			return y
	return -INF


## Punto del eje y normal hacia afuera a `u` metros de la puerta del oriente: [x, z, nx, nz]
static func en(muro: int, u: float) -> Vector4:
	var t := trazo(muro)
	var andado: PackedFloat32Array = t["andado"]
	var puntos: PackedVector2Array = t["puntos"]
	var s := fposmod(u, float(t["largo"]))
	var i := clampi(andado.bsearch(s) - 1, 0, puntos.size() - 2)
	var f := (s - andado[i]) / maxf(0.001, andado[i + 1] - andado[i])
	var n := puntos.size() - 1
	var a := (puntos[i + 1] - puntos[posmod(i - 1, n)]).normalized()
	var b := (puntos[(i + 2) if i + 2 <= n else 1] - puntos[i]).normalized()
	var p := puntos[i].lerp(puntos[i + 1], f)
	var d := a.lerp(b, f).normalized()
	return Vector4(p.x, p.y, d.y, -d.x)


## Lo andado hasta cada puerta, y la vuelta completa al final
static func puertas(muro: int) -> PackedFloat32Array:
	var andado: PackedFloat32Array = trazo(muro)["andado"]
	var out := PackedFloat32Array()
	for k in 5:
		out.append(andado[GranPlata.VUELTA / 4 * k])
	return out


## Tramos de carga: [muro, desde, hasta, ancho de vano, si empieza en puerta, si acaba en puerta]
static func tramos() -> Array[Array]:
	var out: Array[Array] = []
	for muro in 3:
		var p := puertas(muro)
		for k in 4:
			var vanos := vanos_en(p[k + 1] - p[k])
			var grupos := vanos / COSTILLA_CADA
			var ancho := (p[k + 1] - p[k]) / vanos
			var piezas := ceili(float(vanos) / POR_TRAMO)
			for j in piezas:
				# Se parte siempre en una costilla, que tapa la junta
				var a := grupos * j / piezas * COSTILLA_CADA
				var b := grupos * (j + 1) / piezas * COSTILLA_CADA
				out.append([muro, p[k] + a * ancho, p[k] + b * ancho, ancho, j == 0, j == piezas - 1])
	return out


## Cuánto sale el pie a la altura z
static func pie(z: float, alto: float) -> float:
	return 15.0 + 62.0 * pow(maxf(0.0, 1.0 - maxf(z, 0.0) / (alto * 0.7833)), 2.3)


static func _dato(q: Vector4, nivel: float, o: float, z: float) -> Vector3:
	return Vector3(q.x + q.z * o, nivel + z, q.y + q.w * o)


## Malla de una reja de puntos (filas de `ancho`), con normales por diferencias. La cara mira hacia
## columna × fila, o al revés con `voltea`
static func _reja(st: Hechura, puntos: PackedVector3Array, uv: PackedVector2Array, color: PackedColorArray, ancho: int, voltea: bool, hoyo := PackedByteArray()) -> void:
	var filas := puntos.size() / ancho
	var primero := st.puntos.size()
	var normales := PackedVector3Array()
	normales.resize(puntos.size())
	var signo := -1.0 if voltea else 1.0
	for r in filas:
		for c in ancho:
			var i := r * ancho + c
			var du := puntos[i + (1 if c < ancho - 1 else 0)] - puntos[i - (1 if c > 0 else 0)]
			var dv := puntos[i + (ancho if r < filas - 1 else 0)] - puntos[i - (ancho if r > 0 else 0)]
			normales[i] = du.cross(dv).normalized() * signo
	var indices := PackedInt32Array()
	for r in filas - 1:
		for c in ancho - 1:
			var i := r * ancho + c
			if not hoyo.is_empty() and hoyo[i] != 0:
				continue
			var a := primero + i
			# En Godot la cara de enfrente va con las manecillas del reloj
			if voltea:
				indices.append_array([a, a + 1, a + ancho, a + 1, a + ancho + 1, a + ancho])
			else:
				indices.append_array([a, a + ancho, a + 1, a + 1, a + ancho, a + ancho + 1])
	st.puntos.append_array(puntos)
	st.normales.append_array(normales)
	st.uv.append_array(uv)
	st.color.append_array(color)
	st.indices.append_array(indices)


static func _a_malla(st: Hechura) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = st.puntos
	arrays[Mesh.ARRAY_NORMAL] = st.normales
	arrays[Mesh.ARRAY_TEX_UV] = st.uv
	arrays[Mesh.ARRAY_COLOR] = st.color
	st.cara.resize(st.puntos.size())
	arrays[Mesh.ARRAY_TEX_UV2] = st.cara
	arrays[Mesh.ARRAY_INDEX] = st.indices
	return arrays


## Un tramo completo: las dos caras, el remate y la calle. `fino` redondea las orillas; de lejos basta la silueta
## `parte`: 0 completo, 1 sólo las caras, 2 sólo el remate con su calle
static func malla(tramo: Array, fino: bool, parte := 0) -> Array:
	var muro: int = tramo[0]
	var alto: float = ALTOS[muro]
	var nivel: float = GranPlata.NIVELES[muro]
	var ancho: float = tramo[3]
	# Columnas: [u, saliente de la costilla de 0 a 1]
	var perfil := [[-4.6, 0.0], [-4.45, 0.55], [-4.1, 0.86], [-3.5, 1.0], [3.5, 1.0], [4.1, 0.86], [4.45, 0.55], [4.6, 0.0]] if fino else [[-4.6, 0.0], [-3.9, 1.0], [3.9, 1.0], [4.6, 0.0]]
	var columnas: Array[Vector2] = []
	var paso := -1
	var vanos := roundi((float(tramo[2]) - float(tramo[1])) / ancho)
	for v in vanos + 1:
		var u := float(tramo[1]) + v * ancho
		var puerta: bool = (v == 0 and tramo[4]) or (v == vanos and tramo[5])
		if puerta:
			for x: float in ([0.0, 19.0, 27.0] if v == 0 else [-27.0, -19.0, 0.0]):
				columnas.append(Vector2(u + x, 0.0))
		elif v % COSTILLA_CADA != 0:
			columnas.append(Vector2(u, 0.0))
		else:
			for item: Array in perfil:
				# La costilla de la junta la comparten dos tramos: cada uno lleva su mitad
				if (v == 0 and float(item[0]) < 0.0) or (v == vanos and float(item[0]) > 0.0):
					continue
				columnas.append(Vector2(u + float(item[0]), float(item[1])))
			if v == 0:
				columnas.insert(0, Vector2(u, 1.0))
			elif v == vanos:
				columnas.append(Vector2(u, 1.0))
		if v < vanos and fino:
			var medio := u + ancho * 0.5
			if tramo[4] and v == int(ELEVADOR_VANO):
				# Aquí se abre el pretil de adentro para el puente del elevador
				paso = columnas.size()
				columnas.append(Vector2(medio - ELEVADOR_PASO, 0.0))
				columnas.append(Vector2(medio + ELEVADOR_PASO, 0.0))
			else:
				columnas.append(Vector2(medio, 0.0))
	var n := columnas.size()
	var bases: Array[Vector4] = []
	for c in columnas:
		bases.append(en(muro, c.x))
	var st := Hechura.new()
	for lado: int in ([] if parte == 2 else [1, -1]):
		# Filas: [z, saliente de la cornisa]
		var tope: float = PORTAL.y - 3.0 if lado > 0 else PORTAL_DENTRO.y - 3.0
		var media: float = 26.0 if lado > 0 else 18.0
		var filas: Array[Vector2] = [Vector2(-HUNDE, 0), Vector2(0, 0)]
		var cortes := 13 if fino else 6
		var cornisa := alto * 0.729
		for k in range(1, cortes):
			var z := cornisa * pow(float(k) / cortes, 1.15)
			if absf(z - tope) > 4.0:
				filas.append(Vector2(z, 0))
		filas.append(Vector2(tope, 0))
		filas.sort()
		if fino:
			for item: Array in [[-1.9, 0.0], [-1.75, 0.55], [-1.3, 0.9], [-0.7, 1.0], [0.7, 1.0], [1.3, 0.9], [1.75, 0.55], [1.9, 0.0]]:
				filas.append(Vector2(cornisa + float(item[0]), item[1]))
		else:
			filas.append_array([Vector2(cornisa - 1.9, 0), Vector2(cornisa - 1.0, 1), Vector2(cornisa + 1.0, 1), Vector2(cornisa + 1.9, 0)])
		filas.append(Vector2(alto - 6.0, 0))
		var puntos := PackedVector3Array()
		var uv := PackedVector2Array()
		var color := PackedColorArray()
		var hoyo := PackedByteArray()
		var sube := 0.0
		for r in filas.size():
			var z := filas[r].x
			var o := pie(z, alto) if lado > 0 else 15.0
			if r > 0:
				sube += Vector2(z - filas[r - 1].x, o - (pie(filas[r - 1].x, alto) if lado > 0 else 15.0)).length()
			for c in n:
				var sale := maxf(columnas[c].y * 3.4, filas[r].y * 2.0)
				puntos.append(_dato(bases[c], nivel, lado * (o + sale), z))
				uv.append(Vector2(columnas[c].x, sube))
				st.cara.append(Vector2(bases[c].z, bases[c].w) * lado)
				color.append(Color(1.0 if sale > 0.4 else 0.0, 0.0, 1.0 if lado < 0 else 0.0, clampf(z / 400.0, 0.0, 1.0)))
				var en_hoyo := false
				if z < tope - 0.1 and c < n - 1:
					var m := (columnas[c].x + columnas[c + 1].x) * 0.5
					en_hoyo = (tramo[4] and m - float(tramo[1]) < media) or (tramo[5] and float(tramo[2]) - m < media)
				hoyo.append(1 if en_hoyo else 0)
		_reja(st, puntos, uv, color, n, lado > 0, hoyo)
	if parte == 1:
		return _a_malla(st)
	# Remate: sube por fuera, da la vuelta sobre el pretil, baja a la calle y sale por el otro
	var remate: Array[Vector3] = []
	var k := func(x: float) -> float: return signf(x) * pow(absf(x), 0.7)
	var pasos := 9 if fino else 4
	for i in pasos + 1:
		var t := lerpf(-PI * 0.5, PI, float(i) / pasos)
		remate.append(Vector3(16.0 + 2.2 * k.call(cos(t)), alto - 3.0 + 3.0 * k.call(sin(t)), 0.0))
	remate.append(Vector3(13.8, alto - PISO, 0.0))
	remate.append(Vector3(13.6, alto - PISO, 1.0))
	remate.append(Vector3(-13.6, alto - PISO, 1.0))
	remate.append(Vector3(-13.8, alto - PISO, 0.0))
	for i in pasos + 1:
		var t := lerpf(0.0, PI * 1.5, float(i) / pasos)
		remate.append(Vector3(-16.0 + 2.2 * k.call(cos(t)), alto - 3.0 + 3.0 * k.call(sin(t)), 0.0))
	var pts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var largo := 0.0
	var corte := PackedByteArray()
	var orilla := remate.size() - pasos - 3
	for r in remate.size():
		var q := remate[r]
		if r > 0:
			largo += Vector2(q.x - remate[r - 1].x, q.y - remate[r - 1].y).length()
		for c in n:
			# Sobre cada costilla el lomo también se asoma
			var extra := columnas[c].y * 2.6 * smoothstep(13.9, 15.0, absf(q.x)) * signf(q.x)
			pts.append(_dato(bases[c], nivel, q.x + extra, q.y))
			uvs.append(Vector2(columnas[c].x, q.x if q.z > 0.5 else largo))
			cols.append(Color(1.0, q.z, 0.0, 1.0))
			corte.append(1 if c == paso and r >= orilla and q.y > alto - 6.5 and r < remate.size() - 1 else 0)
	_reja(st, pts, uvs, cols, n, true, corte)
	return _a_malla(st)


## Contorno del portal con las esquinas de arriba redondas, y el del vano en arco, con los mismos puntos
static func _contornos(medio: Vector2, abre: float, mete: float) -> Array[PackedVector2Array]:
	var vano := PackedVector2Array()
	var bloque := PackedVector2Array()
	var r := 3.0
	var w := medio.x - mete
	var h := medio.y - mete
	var n := 28
	for lado: float in [-1.0, 1.0]:
		var puntos_v := PackedVector2Array([Vector2(PUERTA + abre, -HUNDE), Vector2(PUERTA + abre, 0.0), Vector2(PUERTA + abre, PUERTA_Z * 0.5)])
		var puntos_b := PackedVector2Array([Vector2(w, -HUNDE), Vector2(w, 0.0), Vector2(w, PUERTA_Z * 0.5)])
		for i in n / 2 + 1:
			var a := PI * 0.5 * i / (n / 2)
			puntos_v.append(Vector2(cos(a) * (PUERTA + abre), PUERTA_Z + sin(a) * (PUERTA + abre)))
			var t := float(i) / (n / 2)
			if t < 0.45:
				puntos_b.append(Vector2(w, lerpf(PUERTA_Z, h - r, t / 0.45)))
			elif t < 0.6:
				var b := PI * 0.5 * (t - 0.45) / 0.15
				puntos_b.append(Vector2(w - r + r * cos(b), h - r + r * sin(b)))
			else:
				puntos_b.append(Vector2(lerpf(w - r, 0.0, (t - 0.6) / 0.4), h))
		if lado > 0.0:
			puntos_v.reverse()
			puntos_b.reverse()
			puntos_v = puntos_v.slice(1)
			puntos_b = puntos_b.slice(1)
		for i in puntos_v.size():
			vano.append(Vector2(puntos_v[i].x * lado, puntos_v[i].y))
			bloque.append(Vector2(puntos_b[i].x * lado, puntos_b[i].y))
	return [vano, bloque]


## La puerta: el bloque de afuera, el de adentro y el paso entre los dos, con las orillas redondas
static func portal(muro: int, cual: int) -> Array:
	var u0 := puertas(muro)[cual]
	var nivel: float = GranPlata.NIVELES[muro]
	var base := en(muro, u0)
	var st := Hechura.new()
	for lado: int in [1, -1]:
		var medio: Vector2 = PORTAL if lado > 0 else PORTAL_DENTRO
		var cara: float = FRENTE if lado > 0 else -FONDO
		# Del fondo del paso a la cara, y de la orilla del bloque de regreso al muro
		var anillos: Array[Array] = [[0, 0.0, 0.0], [0, 0.0, cara - 1.4]]
		for i in range(1, 5):
			var a := PI * 0.5 * i / 4.0
			anillos.append([0, 1.4 * (1.0 - cos(a)), cara - 1.4 + 1.4 * sin(a)])
		for i in 5:
			var a := PI * 0.5 * i / 4.0
			anillos.append([1, 2.6 * (1.0 - sin(a)), cara - 2.6 + 2.6 * cos(a)])
		anillos.append([1, 0.0, 4.0])
		var puntos := PackedVector3Array()
		var uv := PackedVector2Array()
		var color := PackedColorArray()
		var ancho := 0
		for anillo: Array in anillos:
			var linea: PackedVector2Array = _contornos(medio, anillo[1], 0.0)[0] if int(anillo[0]) == 0 else _contornos(medio, 0.0, anillo[1])[1]
			ancho = linea.size()
			for i in ancho:
				var p := linea[i]
				var o := lado * float(anillo[2])
				# El portal es recto: no sigue la curva del muro
				puntos.append(Vector3(base.x + base.z * o - base.w * p.x, nivel + p.y, base.y + base.w * o + base.z * p.x))
				# En la cara la piedra va por hiladas; en los costados, a lo hondo
				var de_frente := absf(float(anillo[2]) - cara) < 0.01
				uv.append(Vector2(p.x if de_frente or absf(p.x) < medio.x - 3.0 and int(anillo[0]) == 1 else float(anillo[2]) + signf(p.x) * PUERTA, p.y))
				color.append(Color(0.75, 0, 0, clampf(p.y / 400.0, 0.0, 1.0)))
		_reja(st, puntos, uv, color, ancho, lado > 0)
	return _a_malla(st)
