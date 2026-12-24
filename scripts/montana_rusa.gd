extends Node3D

## La Sierpe, montaña rusa de la Feria del Mar. La vía sale de una lista de puntos; el peralte se
## calcula con la fuerza que sentiría el pasajero, así el rizo queda de cabeza sin acomodarlo a mano.

const G := 9.8
const CIMA := 29.0
const ARRASTRE := 5.0
const VAGONES := 5
const SEPARA := 2.7
## Tramo que jala la cadena, en metros desde la estación
var _cadena := Vector2.ZERO
var _puntos := PackedVector3Array()
var _altos := PackedVector3Array()
var _rapidez := PackedFloat32Array()
var _largo := 0.0
var _avance := 0.0
var _pausa := 0.0
var _tren: Array[MeshInstance3D] = []
const PASO := 0.5

const VIA := [
	Vector3(431, 2.6, -58), Vector3(431, 2.6, -70), Vector3(431, 2.6, -82), Vector3(431, 6, -91), Vector3(431, 14.5, -106), Vector3(431.4, 23, -121),
	Vector3(433.5, 27.6, -129.5), Vector3(439, 29, -134), Vector3(446, 28, -133), Vector3(450.4, 24, -127), Vector3(451.8, 14.5, -118.5),
	Vector3(452, 6.2, -110), Vector3(452.1, 3.2, -102), Vector3(452.4, 3.0, -94), Vector3(453, 5.2, -88.7), Vector3(453.6, 10.5, -86.5),
	Vector3(454.4, 15.8, -88.7), Vector3(455.2, 18, -94), Vector3(456, 15.8, -99.3), Vector3(456.8, 10.5, -101.5), Vector3(457.4, 5.2, -99.3),
	Vector3(458, 3.2, -94), Vector3(458.6, 5, -85), Vector3(459.4, 11, -76.5), Vector3(460.6, 13.4, -69), Vector3(464, 11.4, -61),
	Vector3(471, 9.2, -56), Vector3(480, 8.2, -56), Vector3(488.5, 7.4, -61), Vector3(492, 7.0, -70), Vector3(488, 6.6, -79.5), Vector3(479, 6.2, -83.5),
	Vector3(470.5, 5.9, -79.5), Vector3(467, 5.9, -70), Vector3(464, 6.6, -59.5), Vector3(457.5, 7.4, -51), Vector3(448, 7.4, -47.2),
	Vector3(438.5, 6.6, -48), Vector3(432.6, 4.0, -52),
]


func build() -> void:
	_trazar()
	_estructura()
	_vagones()


func _trazar() -> void:
	var fino := PackedVector3Array()
	var n := VIA.size()
	for i in n:
		for k in 24:
			fino.append((VIA[i] as Vector3).cubic_interpolate(VIA[(i + 1) % n], VIA[(i - 1 + n) % n], VIA[(i + 2) % n], k / 24.0))
	# Muestras a distancia pareja
	fino.append(fino[0])
	var walked := 0.0
	var next := 0.0
	for i in range(1, fino.size()):
		var a := fino[i - 1]
		var b := fino[i]
		var d := a.distance_to(b)
		while next <= walked + d:
			_puntos.append(a.lerp(b, (next - walked) / maxf(d, 0.0001)))
			next += PASO
		walked += d
	_largo = _puntos.size() * PASO
	var m := _puntos.size()
	for i in m:
		if _puntos[i].z < -83.0 and _cadena.x == 0.0:
			_cadena.x = i * PASO
		if _cadena.y == 0.0 and _puntos[i].y > CIMA - 0.4:
			_cadena.y = i * PASO + 5.0
	for i in m:
		var s := i * PASO
		var v := sqrt(2.0 * G * maxf(0.6, CIMA + 0.4 - _puntos[i].y)) * 0.93
		if s < _cadena.y:
			v = ARRASTRE
		elif s > _largo - 26.0:
			# Frenos antes de la estación
			v = lerpf(v, ARRASTRE, smoothstep(_largo - 26.0, _largo - 6.0, s))
		_rapidez.append(v)
		var a := _puntos[(i - 3 + m) % m]
		var c := _puntos[(i + 3) % m]
		var curva := (a + c - _puntos[i] * 2.0) / (9.0 * PASO * PASO)
		var frente := (c - a).normalized()
		var alto := curva * v * v + Vector3.UP * G
		_altos.append((alto - frente * alto.dot(frente)).normalized())
	for _pass in 8:
		var suave := _altos.duplicate()
		for i in m:
			suave[i] = (_altos[(i - 1 + m) % m] + _altos[i] * 2.0 + _altos[(i + 1) % m]).normalized()
		_altos = suave


func _marco(s: float) -> Transform3D:
	var m := _puntos.size()
	var f := fposmod(s, _largo) / PASO
	var i := int(f) % m
	var t := f - int(f)
	var p := _puntos[i].lerp(_puntos[(i + 1) % m], t)
	var frente := (_puntos[(i + 2) % m] - _puntos[(i - 1 + m) % m]).normalized()
	return Transform3D(Basis.looking_at(frente, _altos[i].lerp(_altos[(i + 1) % m], t)), p)


func _viga(g: GeoBatch, a: Vector3, b: Vector3, grueso: float, key: String, solid := false) -> void:
	var eje := b - a
	if eje.length() < 0.02:
		return
	var marco := Basis.looking_at(eje.normalized(), Vector3.BACK if absf(eje.normalized().y) > 0.98 else Vector3.UP)
	g.box(Vector3(grueso, grueso, eje.length() + 0.04), Transform3D(marco, (a + b) * 0.5), key, solid)


func _estructura() -> void:
	var g := GeoBatch.new()
	var riel := g.material(Color("e8483a"))
	var lomo := g.material(Color("f2b632"))
	var fierro := g.material(Color("f1ead8"))
	var paso := 1.5
	var n := ceili(_largo / paso)
	for i in n:
		var a := _marco(i * _largo / n)
		var b := _marco((i + 1) * _largo / n)
		for lado: float in [-0.62, 0.62]:
			_viga(g, a * Vector3(lado, 0, 0), b * Vector3(lado, 0, 0), 0.17, riel)
		_viga(g, a * Vector3(0, -0.55, 0), b * Vector3(0, -0.55, 0), 0.34, lomo)
		_viga(g, a * Vector3(-0.62, 0, 0), a * Vector3(0, -0.5, 0), 0.1, riel)
		_viga(g, a * Vector3(0.62, 0, 0), a * Vector3(0, -0.5, 0), 0.1, riel)
	# Columnas donde no estorban a otra parte de la vía
	var s := 6.0
	while s < _largo - 4.0:
		var marco := _marco(s)
		var p := marco * Vector3(0, -0.7, 0)
		s += 7.5
		if marco.basis.y.y < 0.35 or p.y < 3.2:
			continue
		var libre := true
		for i in range(0, _puntos.size(), 2):
			var q := _puntos[i]
			if q.y < p.y - 1.8 and Vector2(q.x - p.x, q.z - p.z).length() < 1.9:
				libre = false
				break
		if not libre:
			continue
		var piso := CityGrid.ground_y(p.x, p.z)
		_viga(g, Vector3(p.x, piso - 0.6, p.z), p, 0.42, fierro, true)
		if p.y > 11.0:
			for lado: float in [-1.0, 1.0]:
				var pie := Vector3(p.x + marco.basis.x.x * lado * p.y * 0.22, 0, p.z + marco.basis.x.z * lado * p.y * 0.22)
				pie.y = CityGrid.ground_y(pie.x, pie.z) - 0.4
				_viga(g, pie, p - Vector3.UP * 1.0, 0.26, fierro)
				_viga(g, pie.lerp(p, 0.5), Vector3(p.x, lerpf(piso, p.y, 0.5), p.z), 0.16, fierro)
	# Estación con techo de lona
	var suelo := CityGrid.ground_y(434.0, -68.0)
	g.box(Vector3(3.4, 1.9, 22.0), Transform3D(Basis.IDENTITY, Vector3(434.0, suelo + 0.95, -68.0)), g.material(Color("2a5f66")), true)
	g.box(Vector3(3.6, 0.12, 22.4), Transform3D(Basis.IDENTITY, Vector3(434.0, suelo + 1.95, -68.0)), g.material(Color("d9b271")))
	for z: float in [-78.0, -68.0, -58.0]:
		for x: float in [428.8, 435.4]:
			g.box(Vector3(0.22, 6.0, 0.22), Transform3D(Basis.IDENTITY, Vector3(x, suelo + 3.0, z)), fierro, true)
	for i in 12:
		g.prism(Vector3(8.0, 1.5, 1.9), Transform3D(Basis.IDENTITY, Vector3(432.1, suelo + 6.7, -78.4 + i * 1.9)), g.material(Color("e8483a" if i % 2 else "f7efd8")))
	for i in 7:
		g.box(Vector3(2.6, 0.28, 0.8), Transform3D(Basis.IDENTITY, Vector3(434.6, suelo + 0.14 + i * 0.28, -54.6 - i * 0.42)), g.material(Color("d9b271")), true)
	# Cabeza de serpiente en lo alto de la rampa
	var alto := _marco(_cadena.y - 9.0)
	var verde := g.material(Color("2f9c74"))
	var ojo := g.material(Color("ffd34d"), 0.4, 0.0, 0.9)
	var cara := Transform3D(Basis.IDENTITY, alto.origin + Vector3(-3.4, 1.8, 0.6))
	g.sphere(1.0, cara * Transform3D(Basis.from_scale(Vector3(1.9, 1.3, 2.7)), Vector3.ZERO), verde, 16)
	g.sphere(1.0, cara * Transform3D(Basis.from_scale(Vector3(1.6, 0.55, 2.3)), Vector3(0, -1.0, -0.6)), g.material(Color("e9d58a")), 14)
	for lado: float in [-1.0, 1.0]:
		g.sphere(0.42, cara.translated_local(Vector3(lado * 1.1, 0.85, -1.3)), ojo, 10)
		g.box(Vector3(0.12, 0.6, 0.14), cara.translated_local(Vector3(lado * 1.22, 0.9, -1.68)), g.material(Color("1b1b1b")))
	_viga(g, cara * Vector3(0, -0.8, -2.6), cara * Vector3(0, -1.2, -4.6), 0.2, g.material(Color("d7263d")))
	g.text("LA SIERPE", 2.2, 0.18, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(427.9, suelo + 8.6, -68.0)), g.material(Color("ffd34d"), 0.4, 0.0, 1.0))
	g.box(Vector3(0.24, 2.9, 14.5), Transform3D(Basis.IDENTITY, Vector3(428.2, suelo + 8.6, -68.0)), g.material(Color("8f1f2b")))
	g.commit(self, 620.0, true)


func _vagones() -> void:
	for i in VAGONES:
		var g := GeoBatch.new()
		var rojo := g.material(Color("2f9c74" if i == 0 else "e8483a"), 0.35, 0.4)
		var dorado := g.material(Color("f2b632"), 0.35, 0.5)
		g.box(Vector3(1.5, 0.5, 2.3), Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 0)), rojo)
		g.box(Vector3(1.6, 0.12, 2.4), Transform3D(Basis.IDENTITY, Vector3(0, 0.72, 0)), dorado)
		g.box(Vector3(1.5, 0.9, 0.16), Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 1.1, 0.95)), rojo)
		if i == 0:
			g.sphere(1.0, Transform3D(Basis.from_scale(Vector3(0.78, 0.55, 0.9)), Vector3(0, 0.7, -1.3)), rojo, 12)
			for lado: float in [-0.42, 0.42]:
				g.sphere(0.16, Transform3D(Basis.IDENTITY, Vector3(lado, 1.05, -1.8)), g.material(Color("ffd34d"), 0.4, 0.0, 0.9), 8)
		var ropa: String = ["3f88c5", "f39237", "e78fb3", "f6c445", "44bba4"][i]
		for lado: float in [-0.36, 0.36]:
			g.box(Vector3(0.44, 0.62, 0.3), Transform3D(Basis.IDENTITY, Vector3(lado, 1.12, 0.45)), g.material(Color(ropa)))
			g.sphere(0.17, Transform3D(Basis.IDENTITY, Vector3(lado, 1.62, 0.42)), g.material(Color("c98f66" if lado < 0 else "8d5a3b")), 8)
			g.box(Vector3(0.1, 0.5, 0.1), Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(lado + 0.16, 1.75, 0.2)), g.material(Color("c98f66" if lado < 0 else "8d5a3b")))
		var vagon := g.commit(self, 420.0, true)
		vagon.set_meta("movil", true)
		_tren.append(vagon)
	_colocar()


func _colocar() -> void:
	for i in _tren.size():
		_tren[i].transform = _marco(_avance - i * SEPARA).translated_local(Vector3(0, 0.05, 0))


func _process(delta: float) -> void:
	if _tren.is_empty():
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(Vector3(455, 10, -90)) > 460.0:
		return
	if _pausa > 0.0:
		_pausa -= delta
		return
	var i := int(fposmod(_avance - SEPARA * 2.0, _largo) / PASO) % _rapidez.size()
	var antes := _avance
	_avance += _rapidez[i] * delta
	if _avance >= _largo:
		_avance -= _largo
	# Se detiene en la estación a cargar gente
	if antes < 17.0 and _avance >= 17.0:
		_pausa = 9.0
	_colocar()
