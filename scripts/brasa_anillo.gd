extends "res://scripts/brasa_laderas.gd"

## El centro apretado de La Caldera. Entre la ronda y la calle de adentro corre un anillo de
## manzanas con torres de cuatro a diez pisos, y junto a la plaza otro más bajo que llena los huecos
## entre el mercado, el teatro y el museo. Siete casas puente cruzan la ronda por arriba y dos
## caídas de lava bajan por la pared a los lados de La Fragua.
##
## Ángulos desde la boca del túnel, como en el resto de La Caldera.

## [inicio, fin, radio de adentro, radio de afuera, pisos mínimos, pisos máximos]
const MANZANAS := [
	[16.0, 33.0, 90.5, 102.0, 3, 7], [36.0, 53.0, 90.0, 102.0, 4, 8], [56.0, 75.0, 90.5, 102.0, 4, 9], [78.0, 95.5, 90.0, 102.0, 5, 9],
	[99.5, 117.0, 90.5, 102.0, 4, 8], [120.0, 137.5, 90.0, 102.0, 5, 10], [141.5, 155.5, 90.5, 102.0, 4, 8], [159.5, 171.0, 90.0, 102.0, 3, 6],
	[-171.0, -158.5, 90.0, 102.0, 3, 6], [-154.5, -139.5, 90.5, 102.0, 4, 8], [-135.5, -118.5, 90.0, 102.0, 5, 10], [-114.5, -98.0, 90.5, 102.0, 4, 8],
	[-95.0, -78.5, 90.0, 102.0, 5, 9], [-74.5, -58.0, 90.5, 102.0, 4, 8], [-55.0, -33.5, 90.0, 102.0, 4, 9], [-26.5, -16.5, 90.5, 102.0, 3, 6],
	[89.0, 104.0, 62.0, 73.0, 3, 5], [143.0, 156.5, 61.0, 73.0, 3, 6], [159.5, 171.5, 64.0, 76.0, 2, 5],
	[-171.5, -160.0, 64.0, 76.0, 2, 5], [-157.0, -132.0, 62.0, 73.0, 3, 6], [-95.0, -82.0, 61.0, 73.0, 3, 6], [55.0, 62.0, 62.0, 73.0, 3, 4],
]
## Callejones donde el arco tiene lugar a los dos lados de la ronda
const PUENTES := [97.5, 139.5, 157.5, -156.5, -137.5, -116.5, -76.5]
const CAIDAS := [163.0, -163.0]
## Tianguis de la explanada: [ángulo, radio]
const PUESTOS := [[24.0, 57.0], [29.5, 57.4], [35.0, 57.0], [48.0, 57.0], [66.0, 58.0], [72.0, 57.6], [78.0, 58.0], [93.0, 57.0], [149.0, 57.5],
	[155.0, 57.0], [162.0, 57.5], [-179.0, 66.0], [-168.0, 58.0], [-162.0, 57.4], [-142.0, 57.4], [-131.0, 57.4], [-86.0, 57.2], [-72.0, 58.0], [-66.0, 57.5], [-59.0, 58.0]]
const PISO_BAJO := 4.3
const ALTO_PISO := 3.3
enum { BALCONES, REJILLA, TALLER, ALETAS, MIRADORES_CAJA }
const TONOS := [Color("c95346"), Color("e6ac49"), Color("2f8b8f"), Color("e39a72"), Color("f1e3c6"), Color("7f9bb0"), Color("b86a4a"),
	Color("d8c08a"), Color("8a5a6e"), Color("6f8f7a"), Color("f4efe4"), Color("c98a3c")]
const ROTULOS := ["HOTEL  TIZÓN", "CINE  BRASA", "BAR  LUMBRE", "BILLAR", "RADIO  CALDERA", "FARMACIA", "FONDA  LA  VETA", "BAÑOS", "CASINO  COBRE",
	"DISCOS", "TALABARTERÍA", "IMPRENTA", "SALÓN  ROJO", "RELOJES", "TINTORERÍA", "LA  PERLA", "PENSIÓN", "CERVEZA  FRÍA", "BOXEO", "EL  NUDO"]

var _rotulo := 0
## Alto de muro y carpintería de la última casa, para rematar la cabecera de la manzana
var _cabecera := []


func manzana(datos: Array) -> void:
	var a: float = datos[0]
	var b: float = datos[1]
	var r0: float = datos[2]
	var r1: float = datos[3]
	var n := maxi(1, roundi(deg_to_rad(b - a) * r1 / 9.4))
	var lotes := RandomNumberGenerator.new()
	lotes.seed = roundi(51000 + a * 37.0 + r0 * 11.0)
	var antes := a
	var previo := 0
	for i in n:
		var borde := lerpf(a, b, (i + 1.0) / n)
		if i < n - 1:
			borde += rad_to_deg(lotes.randf_range(-1.1, 1.1) / r1)
		# Dos vecinas nunca quedan del mismo alto
		var pisos := lotes.randi_range(datos[4], datos[5])
		if pisos == previo:
			pisos += 1 if pisos < int(datos[5]) else -1
		previo = pisos
		rng.seed = lotes.randi()
		var fondo := r0 + lotes.randf_range(0.0, 1.3)
		var frente := r1 - lotes.randf_range(0.0, 0.7)
		_torre_casa(antes, borde, fondo, frente, pisos, i)
		if i == 0:
			_costado(antes, fondo, frente, -1.0)
		if i == n - 1:
			_costado(borde, fondo, frente, 1.0)
		antes = borde


## Una casa torre en cuña: da a la ronda por un lado y a la calle de adentro por el otro
func _torre_casa(a: float, b: float, r0: float, r1: float, pisos: int, i: int) -> void:
	var mid := (a + b) * 0.5
	var media := deg_to_rad(b - a) * 0.5
	var alto := PISO_BAJO + ALTO_PISO * (pisos - 1) + 0.5
	var color: Color = _pick(TONOS)
	var muro: String = _pick(["aplanado", "aplanado", "aplanado", "aplanado", "tezontle", "hormigon", "ladrillo"])
	if muro != "aplanado":
		color = W if muro == "tezontle" else color.lerp(CAL, 0.55)
	var estilo: int = _pick([BALCONES, REJILLA, TALLER, ALETAS, MIRADORES_CAJA])
	# Los últimos pisos de las altas se remeten
	var remate := pisos >= 6 and rng.randf() < 0.65
	var corte := alto - ALTO_PISO * 2.0 if remate else alto
	frame = hub
	var plan := sector(deg_to_rad(a) + 0.0006, deg_to_rad(b) - 0.0006, r0, r1, 1)
	extrude(muro, plan, -0.4, corte, color, "hormigon", CENIZA)
	prisma(plan, -0.4, corte)
	if remate:
		var chico := sector(deg_to_rad(a) + 1.1 / r0, deg_to_rad(b) - 1.1 / r1, r0 + 1.7, r1 - 1.9, 1)
		extrude(muro, chico, corte - 0.1, alto, color.lightened(0.12), "hormigon", CENIZA)
		prisma(chico, corte - 0.1, alto)
	var marco: Color = _pick([VERDE, PATINA, HIERRO, Color("823734"), Color("264874"), CAL])
	_cabecera = [corte, marco, pisos - 2 if remate else pisos]
	for afuera: bool in [true, false]:
		var r := (r1 if afuera else r0) * cos(media)
		var w := 2.0 * (r1 if afuera else r0) * sin(media) - 0.1
		frame = _frente_en(mid, r, afuera)
		_planta_baja(w, i, afuera, marco)
		_pisos(w, PISO_BAJO, corte, estilo, marco, color)
		box("aplanado", Vector3(0, corte + 0.1, 0.02), Vector3(w, 0.62, 0.5), CAL if muro != "hormigon" else CENIZA)
		if remate:
			frame = _frente_en(mid, (r1 - 1.9) if afuera else (r0 + 1.7), afuera)
			_pisos(w - 2.4, corte, alto, REJILLA, marco, color)
			box("aplanado", Vector3(0, alto + 0.05, 0.0), Vector3(w - 2.2, 0.4, 0.4), CAL)
			railing([Vector3(-w * 0.45, corte, 1.55), Vector3(w * 0.45, corte, 1.55)], 1.0, HIERRO, 2.4)
		elif afuera and i % 3 == 1:
			_letrero_alto(w, corte)
	# Azotea
	frame = _frente_en(mid, (r0 + r1) * 0.5 + 4.0, true)
	_remate(deg_to_rad(b - a) * (r0 + r1) * 0.5, alto, i)


## Pared lateral que da al callejón: ventanas en la mitad y un mural de franjas en el resto
func _costado(deg: float, r0: float, r1: float, lado: float) -> void:
	var a := deg_to_rad(deg)
	var dir := Vector3(cos(a), 0, sin(a))
	var fuera := Vector3(-sin(a), 0, cos(a)) * lado
	frame = hub * Transform3D(Basis(Vector3.UP.cross(fuera), Vector3.UP, fuera), dir * (r0 + r1) * 0.5)
	var w := r1 - r0
	var alto: float = _cabecera[0]
	var pisos: int = _cabecera[2]
	box("basalto", Vector3(0, 0.4, 0.04), Vector3(w, 1.1, 0.16), W)
	for f in range(1, pisos):
		var y := PISO_BAJO + (f - 0.45) * ALTO_PISO
		for j in 3:
			if (f + j) % 4 != 3:
				_hueco(Vector3((j - 1) * w * 0.31, y, 0), 1.25, 1.85, _cabecera[1])
	var tono: Color = _pick(TONOS)
	for k in 3:
		box("pintura", Vector3(0, 1.4 + k * 0.62, 0.05), Vector3(w * (0.86 - k * 0.12), 0.5, 0.06), [tono, CAL, tono.darkened(0.3)][k])
	box("aplanado", Vector3(0, alto + 0.1, 0.02), Vector3(w, 0.6, 0.3), CAL)


## Explanada de la torre: anillos de cobre en el piso, faroles de dos globos y el tianguis
func plaza_torre() -> void:
	frame = hub
	rng.seed = 6120
	for item: Array in [[43.0, 0.5, "metal", BRASS], [44.1, 1.1, "hormigon", NEGRO], [52.0, 0.9, "hormigon", NEGRO], [53.1, 0.4, "metal", PATINA], [80.0, 0.8, "hormigon", NEGRO]]:
		var r: float = item[0]
		revolve(item[2], Vector3.ZERO, [Vector2(r, 0.02), Vector2(r + float(item[1]), 0.02)], item[3], 96)
	for k in 24:
		var a := TAU * (k + 0.5) / 24.0
		var d := Vector3(cos(a), 0, sin(a))
		box("hormigon" if k % 2 else "metal", d * 48.6 + Vector3(0, 0.02, 0), Vector3(6.6, 0.02, 0.5), NEGRO if k % 2 else BRASS, Basis(Vector3.UP, -a))
	for k in 20:
		var deg := 9.0 + k * 18.0
		if absf(wrapf(deg + 23.0, -180.0, 180.0)) < 9.0 or absf(wrapf(deg - 203.0, -180.0, 180.0)) < 9.0:
			continue
		var p := Vector3(cos(deg_to_rad(deg)), 0, sin(deg_to_rad(deg))) * 45.2
		block("basalto", p + Vector3(0, 0.35, 0), Vector3(0.7, 0.9, 0.7), W)
		beam("metal", p + Vector3(0, 0.7, 0), p + Vector3(0, 5.2, 0), 0.16, PATINA)
		var along := Vector3(-p.z, 0, p.x).normalized()
		beam("metal", p + Vector3(0, 4.8, 0) - along * 0.9, p + Vector3(0, 4.8, 0) + along * 0.9, 0.1, BRASS)
		for s: float in [-0.9, 0.9]:
			shell("luz_ambar", p + along * s + Vector3(0, 4.85, 0), 0.26, 0.3, W, 8)
		if k % 3 == 0:
			lamp(p + Vector3(0, 4.6, 0), Color("ffc071"), 13.0, 1.8)
	# Puestos en dos hileras donde la plaza queda libre
	for item: Array in PUESTOS:
		_tenderete(item[0], item[1])


## Puesto techado con manta, mesas de mercancía y cajas atrás
func _tenderete(deg: float, r: float) -> void:
	frame = facing_hub(deg, r)
	var tono: Color = _pick(TONOS)
	var w := rng.randf_range(3.4, 4.6)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			viga("tablas_viejas", Vector3(sx * w * 0.5, 0, sz * 1.3), Vector3(sx * w * 0.5, 2.7 if sz > 0.0 else 3.2, sz * 1.3), 0.12, MADERA)
	var gajos := 6
	for k in gajos:
		box("pintura", Vector3((k + 0.5) * (w + 0.8) / gajos - (w + 0.8) * 0.5, 3.0, 0.1), Vector3((w + 0.8) / gajos, 0.06, 3.7), tono if k % 2 else CAL, Basis(Vector3.RIGHT, 0.19), false)
	block("tablas_viejas", Vector3(0, 0.45, 0.7), Vector3(w - 0.3, 0.9, 1.0), MADERA)
	for k in int(w):
		var x := (k + 0.5) - int(w) * 0.5
		var tipo := rng.randi() % 3
		var c: Color = _pick([Color("d9762b"), Color("9c2b20"), Color("e0c43a"), Color("6d93a6"), Color("5d7f3c"), Color("b04a78"), BRASS])
		if tipo == 0:
			shell("pintura", Vector3(x, 0.9, 0.7), 0.4, 0.34, c, 8)
		elif tipo == 1:
			for j in 3:
				revolve("metal" if c == BRASS else "pintura", Vector3(x + (j - 1) * 0.28, 0.9, 0.55 + (j % 2) * 0.3), [Vector2(0.09, 0), Vector2(0.14, 0.16), Vector2(0.07, 0.36)], c, 7)
		else:
			box("tablas_viejas", Vector3(x, 1.0, 0.7), Vector3(0.8, 0.2, 0.8), MADERA)
			box("pintura", Vector3(x, 1.13, 0.7), Vector3(0.7, 0.08, 0.7), c)
	for k in 2:
		block("tablas_viejas", Vector3((k - 0.5) * 1.7, 0.4, -0.9), Vector3(0.9, 0.8, 0.8), MADERA.lightened(0.1), Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)))
	box("luz_ambar", Vector3(0, 2.6, 0.9), Vector3(0.2, 0.26, 0.2), W)


func _frente_en(deg: float, r: float, afuera: bool) -> Transform3D:
	var marco := facing_hub(deg, r)
	return marco * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) if afuera else marco


## Locales a la ronda y portales a la calle de adentro
func _planta_baja(w: float, i: int, afuera: bool, marco: Color) -> void:
	var tono: Color = _pick([Color("a63436"), PATINA, Color("c27523"), Color("294876"), Color("6a4a7a"), VERDE])
	box("basalto", Vector3(0, 0.3, 0.05), Vector3(w, 0.9, 0.2), W)
	if afuera or i % 2 == 0:
		var frente := w - 1.5
		box("tablas_viejas", Vector3(0, 1.75, 0.1), Vector3(frente, 3.3, 0.2), tono)
		box("ventana_viva", Vector3(-frente * 0.14, 1.75, 0.22), Vector3(frente * 0.62, 2.1, 0.05), W)
		for k in 3:
			box("metal", Vector3(-frente * 0.14 + (k - 1) * frente * 0.2, 1.75, 0.26), Vector3(0.09, 2.2, 0.1), HIERRO)
		box("cristal", Vector3(frente * 0.35, 1.35, 0.22), Vector3(1.25, 2.6, 0.06), W)
		var gajos := maxi(5, int(frente / 0.9))
		for k in gajos:
			box("pintura", Vector3((k + 0.5) * frente / gajos - frente * 0.5, 3.35, 1.0), Vector3(frente / gajos, 0.1, 1.9), tono if k % 2 else CAL, Basis(Vector3.RIGHT, 0.24), false)
		if i % 2 == 0:
			box("pintura", Vector3(0, 3.95, 0.14), Vector3(frente, 0.72, 0.24), tono.darkened(0.2))
			sign_text(ROTULOS[_rotulo % ROTULOS.size()], Vector3(0, 3.95, 0.3), minf(0.62, frente / 11.0), "luz_ambar", W)
			_rotulo += 1
	else:
		door(Vector3(-w * 0.22, 0, 0), Vector3.RIGHT, Vector3.BACK, 1.6, 2.8, marco, true, "basalto", W)
		box("ventana_viva", Vector3(w * 0.2, 1.9, 0.08), Vector3(w * 0.3, 1.7, 0.08), W)
		box("aplanado", Vector3(w * 0.2, 0.98, 0.2), Vector3(w * 0.34, 0.16, 0.4), CAL)
	box("hormigon", Vector3(0, PISO_BAJO + 0.05, 0.08), Vector3(w, 0.24, 0.36), CENIZA)


func _pisos(w: float, y0: float, y1: float, estilo: int, marco: Color, muro: Color) -> void:
	var filas := maxi(1, roundi((y1 - y0) / ALTO_PISO))
	var paso := (y1 - y0) / filas
	var huecos := maxi(2, roundi(w / 2.9))
	if estilo == ALETAS:
		# Franjas de vidrio de piso a techo entre aletas de concreto
		for j in huecos:
			var x := w * ((j + 0.5) / huecos - 0.5)
			box("cristal", Vector3(x, (y0 + y1) * 0.5, 0.05), Vector3(w / huecos - 0.9, y1 - y0 - 0.7, 0.08), W)
			for f in filas:
				if rng.randf() < 0.5:
					box("ventana_viva", Vector3(x, y0 + (f + 0.5) * paso, 0.1), Vector3(w / huecos - 1.0, paso - 1.0, 0.06), W)
				box("metal", Vector3(x, y0 + f * paso + 0.1, 0.12), Vector3(w / huecos - 0.8, 0.22, 0.12), marco)
		for j in huecos + 1:
			box("hormigon", Vector3(w * (float(j) / huecos - 0.5) * 0.985, (y0 + y1) * 0.5, 0.28), Vector3(0.3, y1 - y0, 0.62), CENIZA.lightened(0.3))
		return
	for f in filas:
		var y := y0 + (f + 0.5) * paso
		if estilo == MIRADORES_CAJA and f % 2 == 0:
			# Cuarto volado con vidrio al frente
			var ancho := w * 0.52
			var x := (0.2 if f % 4 == 0 else -0.2) * w
			box("tablas_viejas", Vector3(x, y, 0.5), Vector3(ancho, paso - 0.5, 1.0), marco, Basis.IDENTITY, false)
			box("ventana_viva" if rng.randf() < 0.7 else "cristal", Vector3(x, y + 0.1, 1.02), Vector3(ancho - 0.5, paso - 1.3, 0.06), W)
			box("metal", Vector3(x, y + 0.1, 1.06), Vector3(0.1, paso - 1.2, 0.08), HIERRO)
			var otro := -signf(x) * w * 0.32
			_hueco(Vector3(otro, y, 0), 1.3, paso - 1.35, marco)
			continue
		if estilo == TALLER:
			var grande := w / 2.0 - 0.7
			for s: float in [-0.5, 0.5]:
				var at := Vector3(s * w * 0.5, y, 0)
				box("ventana_viva" if rng.randf() < 0.38 else "vidrio_c", at + Vector3(0, 0, 0.07), Vector3(grande, paso - 1.0, 0.1), W)
				for k in 3:
					box("metal", at + Vector3((k - 1) * grande * 0.33, 0, 0.14), Vector3(0.09, paso - 1.0, 0.09), HIERRO)
				box("metal", at + Vector3(0, 0.15, 0.14), Vector3(grande, 0.09, 0.09), HIERRO)
			box("ladrillo", Vector3(0, y - paso * 0.5 + 0.12, 0.08), Vector3(w, 0.3, 0.2), muro.lerp(CAL, 0.4))
			continue
		for j in huecos:
			_hueco(Vector3(w * ((j + 0.5) / huecos - 0.5), y + 0.05, 0), minf(1.5, w / huecos - 0.9), paso - 1.35, marco)
		if estilo == BALCONES:
			var largo := w * (0.94 if f % 3 != 1 else 0.55)
			var x := 0.0 if f % 3 != 1 else w * 0.18
			box("hormigon", Vector3(x, y - paso * 0.5 + 0.1, 0.62), Vector3(largo, 0.18, 1.24), CAL, Basis.IDENTITY, false)
			box("pintura", Vector3(x, y - paso * 0.5 + 0.66, 1.2), Vector3(largo, 0.86, 0.09), marco, Basis.IDENTITY, false)
			if rng.randf() < 0.6:
				for k in 3:
					shell("hoja", Vector3(x + rng.randf_range(-0.4, 0.4) * largo, y - paso * 0.5 + 0.95, 1.18), rng.randf_range(0.3, 0.55), rng.randf_range(0.3, 0.6), _pick([Color("5f7d3f"), Color("7d8f4a"), Color("ba3060"), Color("4c6b45")]), 6)


func _hueco(at: Vector3, w: float, h: float, marco: Color) -> void:
	box("pintura", at + Vector3(0, 0, 0.06), Vector3(w + 0.3, h + 0.3, 0.12), marco)
	box("ventana_viva" if rng.randf() < 0.36 else _pick(["vidrio_a", "vidrio_b", "vidrio_c", "vidrio_c"]), at + Vector3(0, 0, 0.14), Vector3(w, h, 0.06), W)
	box("aplanado", at + Vector3(0, -h * 0.5 - 0.18, 0.16), Vector3(w + 0.5, 0.15, 0.36), CAL)


## Rótulo vertical de lámina que sale de la fachada sobre la banqueta
func _letrero_alto(w: float, y1: float) -> void:
	var h := minf(8.0, y1 - PISO_BAJO - 1.2)
	if h < 5.0:
		return
	var at := Vector3(w * 0.5 - 0.45, PISO_BAJO + 0.7 + h * 0.5, 0.95)
	var tono: Color = _pick([Color("a63436"), PATINA, Color("294876"), Color("c27523")])
	box("metal", at, Vector3(0.3, h, 1.5), tono, Basis.IDENTITY, false)
	for s: float in [-1.0, 1.0]:
		box("luz_lava" if int(h) % 2 else "luz_agua", at + Vector3(0, 0, s * 0.78), Vector3(0.34, h, 0.06), W)
		sign_text(ROTULOS[_rotulo % ROTULOS.size()], at + Vector3(s * 0.2, 0, 0), minf(1.0, h / 7.5), "luz_ambar", W, Basis(Vector3.UP, s * PI * 0.5) * Basis(Vector3.BACK, -PI * 0.5))
	for y: float in [-0.35, 0.35]:
		beam("metal", at + Vector3(0, h * y, -0.7), at + Vector3(0, h * y, -1.1), 0.12, HIERRO)
	_rotulo += 1


## La misma fachada en una casa suelta de planta recta, con el frente en +Z. `hondo` es cuánto
## baja el muro para llegar al suelo
func casa_calle(marco: Transform3D, w: float, d: float, pisos: int, i: int, hondo: float) -> void:
	frame = marco
	var alto := PISO_BAJO + ALTO_PISO * (pisos - 1) + 0.5
	var color: Color = _pick(TONOS)
	var muro: String = _pick(["aplanado", "aplanado", "aplanado", "tezontle", "ladrillo"])
	if muro != "aplanado":
		color = W if muro == "tezontle" else color.lerp(CAL, 0.55)
	var estilo: int = _pick([BALCONES, REJILLA, BALCONES, MIRADORES_CAJA])
	var madera: Color = _pick([VERDE, PATINA, HIERRO, Color("823734"), Color("264874"), CAL])
	var plan := PackedVector2Array([Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0), Vector2(w * 0.5, -d), Vector2(-w * 0.5, -d)])
	extrude(muro, plan, -hondo, alto, color, "hormigon", CENIZA)
	prisma(plan, -hondo, alto)
	_planta_baja(w - 0.1, i, true, madera)
	_pisos(w - 0.1, PISO_BAJO, alto, estilo, madera, color)
	for cara: Array in [[Vector3(w * 0.5, 0, -d * 0.5), PI * 0.5, d], [Vector3(-w * 0.5, 0, -d * 0.5), -PI * 0.5, d], [Vector3(0, 0, -d), PI, w]]:
		frame = marco * Transform3D(Basis(Vector3.UP, cara[1]), cara[0])
		var ancho: float = cara[2]
		for f in pisos:
			for j in 2:
				if (f * 3 + j + i) % 4 != 1:
					_hueco(Vector3((j - 0.5) * ancho * 0.46, 1.9 if f == 0 else PISO_BAJO + (f - 0.45) * ALTO_PISO, 0), 1.2, 1.75, madera)
		if hondo > 4.4 and float(cara[1]) == PI:
			for j in 2:
				_hueco(Vector3((j - 0.5) * ancho * 0.46, -1.5, 0), 1.2, 1.5, madera)
		box("aplanado", Vector3(0, alto + 0.1, 0.02), Vector3(ancho, 0.6, 0.3), CAL)
	frame = marco
	box("aplanado", Vector3(0, alto + 0.1, 0.02), Vector3(w, 0.62, 0.5), CAL)
	frame = marco * Transform3D(Basis.IDENTITY, Vector3(0, 0, 4.0 - d * 0.5))
	_remate(w, alto, i)


## Remate de azotea. El origen queda al centro del lote
func _remate(w: float, y: float, i: int) -> void:
	var c := Vector3(0, y, -4.0)
	match rng.randi() % 7:
		0:
			# Tinaco de madera en patas
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					beam("metal", c + Vector3(sx * 1.1, 0, sz * 1.1), c + Vector3(sx * 0.9, 2.2, sz * 0.9), 0.14, HIERRO)
			revolve("tablas_viejas", c + Vector3(0, 2.2, 0), [Vector2(1.45, 0), Vector2(1.45, 2.4)], MADERA, 14)
			revolve("lamina_oxidada", c + Vector3(0, 4.6, 0), [Vector2(1.7, 0), Vector2(0, 1.1)], W, 14)
		1:
			shell("metal", c, minf(w * 0.38, 3.2), rng.randf_range(2.4, 3.6), _pick([PATINA, Color("a65a35"), BRASS]), 18)
			beam("metal", c + Vector3(0, 2.4, 0), c + Vector3(0, 5.4, 0), 0.12, HIERRO)
		2:
			for s: float in [-1.0, 1.0]:
				box("teja_negra", c + Vector3(s * w * 0.24, w * 0.12, 0), Vector3(w * 0.56, 0.2, 9.4), W, Basis(Vector3.BACK, -s * 0.46), false)
			for z: float in [-4.5, 4.5]:
				face("aplanado", [c + Vector3(-w * 0.47, 0, z), c + Vector3(w * 0.47, 0, z), c + Vector3(0, w * 0.235, z)], CAL, Vector3(0, 0, z))
		3:
			chimney(c + Vector3(1.2, 0, 1.0), CENIZA)
			chimney(c + Vector3(-1.6, 0, -1.2), CAL)
			if i % 2 == 0:
				steam.append([frame * (c + Vector3(1.2, 2.6, 1.0)), 1.1, 9.0, Color(0.8, 0.77, 0.74, 0.22), 420.0])
		4:
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					box("tablas_viejas", c + Vector3(sx * w * 0.32, 1.2, sz * 2.4), Vector3(0.16, 2.4, 0.16), MADERA)
			box("pintura", c + Vector3(0, 2.45, 0), Vector3(w * 0.74, 0.14, 5.6), _pick(TONOS), Basis.IDENTITY, false)
			for k in 4:
				box("luz_ambar", c + Vector3((k - 1.5) * w * 0.18, 2.25, 2.6), Vector3(0.16, 0.22, 0.16), W)
		5:
			block("aplanado", c + Vector3(-0.6, 1.4, 0), Vector3(3.4, 2.8, 3.6), CAL)
			box("cristal", c + Vector3(-0.6, 1.5, 1.82), Vector3(1.8, 1.5, 0.05), W)
			beam("metal", c + Vector3(1.8, 0, -1.4), c + Vector3(1.8, 7.0, -1.4), 0.1, HIERRO)
			box("luz_roja", c + Vector3(1.8, 7.1, -1.4), Vector3(0.26, 0.26, 0.26), W)
			for k in 3:
				box("metal", c + Vector3(1.8, 6.4 - k * 0.45, -1.4), Vector3(1.8 - k * 0.35, 0.05, 0.05), HIERRO)
		_:
			for k in 3:
				box("tezontle", c + Vector3((k - 1) * w * 0.28, 0.35, 1.8), Vector3(w * 0.22, 0.7, 1.2), W)
				shell("hoja", c + Vector3((k - 1) * w * 0.28, 0.6, 1.8), 0.95, 1.1, _pick([Color("5f7d3f"), Color("7d8f4a"), Color("4c6b45")]), 7)


## Casa que cruza la ronda de banqueta a banqueta sobre un arco de piedra
func casa_puente(deg: float) -> void:
	rng.seed = roundi(9100 + deg * 13.0)
	# X local corre del centro hacia la pared; los coches pasan a lo largo de Z
	frame = facing_hub(deg, Volcan.RONDA_R) * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	var largo := 10.5
	var libre := 9.1
	var alto := 15.5
	var medio := 2.5
	var silueta := PackedVector2Array([Vector2(-largo, -0.4), Vector2(-largo, alto), Vector2(largo, alto), Vector2(largo, -0.4), Vector2(libre, -0.4), Vector2(libre, 2.6)])
	for k in range(1, 18):
		var a := PI * k / 18.0
		silueta.append(Vector2(cos(a) * libre, 2.6 + sin(a) * 5.6))
	silueta.append_array(PackedVector2Array([Vector2(-libre, 2.6), Vector2(-libre, -0.4)]))
	var color: Color = _pick(TONOS)
	cutout("aplanado", silueta, -medio, medio, color, "tezontle", W)
	var girado := frame
	frame = girado * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	cutout("aplanado", silueta, medio, medio, color)
	frame = girado
	for s: float in [-1.0, 1.0]:
		solid(Vector3(s * (libre + largo) * 0.5, 4.0, 0), Vector3(largo - libre, 9.0, medio * 2.0))
	solid(Vector3(0, 12.0, 0), Vector3(largo * 2.0, 7.4, medio * 2.0))
	box("hormigon", Vector3(0, alto, 0), Vector3(largo * 2.0, 0.1, medio * 2.0), CENIZA)
	for z: float in [-1.0, 1.0]:
		var cara := Basis(Vector3.UP, 0.0 if z > 0.0 else PI)
		# Dovelas del arco
		for k in 19:
			var a := PI * (k + 0.5) / 19.0
			box("basalto", Vector3(cos(a) * (libre + 0.45), 2.6 + sin(a) * 6.05, z * (medio + 0.1)), Vector3(0.95, 1.36, 0.3), W, Basis(Vector3.BACK, a), false)
		for y: float in [9.6, 12.7]:
			for k in 6:
				var x := (k - 2.5) * 3.2
				box("pintura", Vector3(x, y + 0.85, z * (medio + 0.05)), Vector3(1.7, 2.1, 0.12), PATINA)
				box("ventana_viva" if rng.randf() < 0.65 else "vidrio_c", Vector3(x, y + 0.85, z * (medio + 0.13)), Vector3(1.35, 1.75, 0.06), W, cara)
		box("aplanado", Vector3(0, 9.0, z * (medio + 0.12)), Vector3(largo * 2.0, 0.26, 0.3), CAL)
		box("aplanado", Vector3(0, alto + 0.3, z * medio), Vector3(largo * 2.0 + 0.3, 0.8, 0.45), CAL)
		lamp(Vector3(0, 6.6, z * 3.4), Color("ffbd76"), 13.0, 1.8)
		box("luz_ambar", Vector3(0, 7.7, z * (medio + 0.3)), Vector3(0.5, 0.7, 0.4), W)
	for s: float in [-1.0, 1.0]:
		box("teja_negra", Vector3(0, alto + 1.5, s * medio * 0.52), Vector3(largo * 2.0 - 1.0, 0.2, medio * 1.35), W, Basis(Vector3.RIGHT, s * 0.6), false)


## Caída de lava: sale de una gruta en la pared, baja por la roca y llena una pila de basalto
func caida(deg: float) -> void:
	frame = hub
	rng.seed = roundi(400 + deg)
	var arriba := Volcan.RIM_R - 13.0
	var abajo := Volcan.FLOOR_R - 1.5
	var filas := 26
	var rows := []
	var borde := [[], []]
	for i in filas + 1:
		var f := float(i) / filas
		var r := lerpf(arriba, abajo, f)
		var media := lerpf(2.1, 4.3, f) * (1.0 + 0.14 * sin(i * 1.3) + 0.08 * sin(i * 2.9))
		var ondula := 1.3 * sin(f * 7.0 + deg)
		var row := []
		var techo := -INF
		for j in 9:
			var u := (j - 4) / 4.0
			var p := spot(deg + rad_to_deg((u * media + ondula) / r), r)
			techo = maxf(techo, CityGrid.ground_y(p.x, p.z) - hub.origin.y)
		for j in 9:
			var u := (j - 4) / 4.0
			var ang := deg_to_rad(deg) + (u * media + ondula) / r
			row.append(Vector3(cos(ang) * r, techo + 0.15 + 0.95 * (1.0 - u * u), sin(ang) * r))
		rows.append(row)
		borde[0].append(row[0])
		borde[1].append(row[8])
	sheet("lava_viva", rows, W, Vector3(cos(deg_to_rad(deg)), 0, sin(deg_to_rad(deg))) * 260.0 + Vector3(0, -120, 0))
	# Costra negra apilada en las dos orillas
	for lado: Array in borde:
		for i in filas:
			var p: Vector3 = lado[i]
			var q: Vector3 = lado[i + 1]
			viga("escoria", p - Vector3(0, 0.6, 0), q - Vector3(0, 0.6, 0), rng.randf_range(1.5, 2.5), Color(0.5, 0.46, 0.46), rng.randf_range(2.0, 3.0))
	# Gruta de donde nace
	var boca: Vector3 = rows[0][4]
	frame = facing_hub(deg, arriba, boca.y)
	for k in 13:
		var a := PI * (k + 0.5) / 13.0
		box("tezontle", Vector3(cos(a) * 3.9, sin(a) * 4.0 - 0.8, 0.2), Vector3(2.0, 1.25, 3.4), W.darkened(rng.randf() * 0.25), Basis(Vector3.BACK, a + rng.randf_range(-0.12, 0.12)), false)
	face("luz_lava", Array(arch_line(0, -1.2, 6.4, 4.4, 12)).map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, 0.1)), Color(1, 0.6, 0.4), Vector3.BACK)
	# Pila al pie de la pared
	frame = hub
	var centro := Vector3(cos(deg_to_rad(deg)), 0, sin(deg_to_rad(deg))) * (abajo - 5.0)
	extrude("lava_viva", disc(centro, 5.6, 24), 0.0, 0.7, W, "lava_viva", W)
	for k in 18:
		var a := TAU * k / 18.0
		var p := centro + Vector3(cos(a), 0, sin(a)) * 6.1
		var h := rng.randf_range(1.2, 2.3)
		var plan := disc(p, 1.2, 6)
		extrude("hormigon", plan, -0.5, h, NEGRO.lightened(rng.randf() * 0.12), "hormigon", NEGRO.lightened(0.18))
		prisma(plan, -0.5, maxf(h, 1.7))
	lamp(centro + Vector3(0, 4.0, 0), Color("ff6a26"), 30.0, 4.0, true)
	lamp(rows[filas / 2][4] * 0.985 + Vector3(0, 3.0, 0), Color("ff7a33"), 26.0, 3.0, true)
	steam.append([hub * (centro + Vector3(0, 1.0, 0)), 3.0, 16.0, Color(0.6, 0.5, 0.46, 0.22), 460.0])
