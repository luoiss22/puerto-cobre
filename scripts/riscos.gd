extends Node3D

## Los Riscos: la Casa del Risco en la punta, las mansiones de la ladera y lo que las acompaña
## (jardines, coches, faroles y el barandal de la Carretera Panorámica). Los lotes y sus entradas
## están en Ensanche.CASAS; las casas vienen de Moderna (tools/build_modernas.py).

const CAR_SCENE: PackedScene = preload("res://scenes/car.tscn")
const COCHES := {
	"casa_risco": "cobre_gt", "torreon": "muscle-coupe", "pabellon": "grand-tourer", "arcos": "grand-tourer",
}
const PINOS := ["pino_1", "pino_2", "pino_3"]
const SOMBRA := ["fresno_3", "fresno_4", "fresno_5"]
const CALLES := ["Subida de los Riscos", "Paseo del Risco", "Camino de la Punta"]
const MATAS := ["isla_mata_1", "isla_mata_2", "isla_pasto", "isla_mata_flor", "arbusto"]
const ABETOS := ["isla_abeto_3", "isla_abeto_5", "isla_abeto_1"]
const TROZO := 110.0

var _rng := RandomNumberGenerator.new()
var _kits := KitBatch.new()
var _palmas: Array[Vector3] = []
var _obras := {}
var _body := StaticBody3D.new()


func build() -> void:
	_rng.seed = 4117
	_body.name = "Casas"
	add_child(_body)
	for i in Ensanche.CASAS.size():
		_casa(i)
	_barandal()
	_barandal_sierra()
	_faroles()
	_muros()
	_arboleda()
	for key: Vector2i in _obras:
		(_obras[key] as GeoBatch).commit(self, 240.0, true)
	_kits.sector_size = 80.0
	_kits.commit(self, 170.0, 340.0)
	var palmas := preload("res://scripts/coastal_palms.gd").new()
	add_child(palmas)
	palmas.build([] as Array[Vector2], _palmas)


func _obra(p: Vector2) -> GeoBatch:
	var key := Vector2i((p / TROZO).floor())
	if not _obras.has(key):
		_obras[key] = GeoBatch.new()
	return _obras[key]


func _planta(id: String, p: Vector2, scale := 1.0) -> void:
	var base := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * scale), Vector3(p.x, CityGrid.ground_y(p.x, p.y), p.y))
	_kits.add(id, KitBatch.settle(id, base), Color(0, 0, 0), false)


## Seto: arbustos tupidos en fila
func _seto(a: Vector2, b: Vector2) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / 1.9))
	var yaw := -(b - a).angle()
	for k in n:
		var p := a.lerp(b, (k + 0.5) / n)
		if StreetPlan.street_distance(p) < 8.4 or Ensanche.shore(p) < 13.0:
			continue
		var id := "arbusto_grande_flores" if (k * 7 + int(absf(a.x))) % 9 == 0 else "arbusto_grande"
		var base := Transform3D(Basis(Vector3.UP, yaw + (PI if k % 2 else 0.0)).scaled(Vector3(0.95, 0.95, 1.25)), Vector3(p.x, CityGrid.ground_y(p.x, p.y), p.y))
		_kits.add(id, KitBatch.settle(id, base), Color(0, 0, 0), false)


func _palmera(p: Vector2) -> void:
	if StreetPlan.street_distance(p) > 9.0 and Ensanche.shore(p) > 15.0 and CityTerrain.normal_at(p.x, p.y).y > 0.8:
		_palmas.append(Vector3(p.x, 0.0, p.y))


## Libre de calles, casas y miradores
static func _libre(p: Vector2, calle := 9.6) -> bool:
	if StreetPlan.street_distance(p) < calle:
		return false
	for lote: Array in Ensanche.lotes:
		var q := Ensanche.en_lote(lote, p)
		if absf(q.x) < 22.5 and q.y > -24.0 and q.y < 21.0:
			return false
	for name: String in Ensanche.MIRADORES:
		if p.distance_to(Ensanche.mirador(name)[0]) < 24.0:
			return false
	return true


# --- Casas ----------------------------------------------------------------------------------

func _casa(i: int) -> void:
	var casa: Array = Ensanche.CASAS[i]
	var id: String = casa[0]
	var at: Vector2 = casa[1]
	var yaw: float = casa[2]
	var lote: Array = Ensanche.lotes[i]
	var level: float = lote[4]
	var xform := Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, level + 0.07, at.y))
	Moderna.poner(self, _body, id, xform, fmod(i * 0.377 + 0.21, 1.0))
	var local := func(x: float, y: float) -> Vector2:
		# Las medidas de Blender: x a la derecha, y hacia la entrada
		var p := xform * Vector3(x, 0.0, -y)
		return Vector2(p.x, p.z)
	if id == "casa_risco":
		var pista: Vector2 = Ensanche.HELIPUERTO
		Moderna.poner(self, _body, "helipuerto", Transform3D(Basis(Vector3.UP, yaw), Vector3(pista.x, CityGrid.ground_y(pista.x, pista.y) + 0.35, pista.y)), 0.4)
		_planta("fresno_4", local.call(0.0, 6.0), 0.62)
		for s: Vector2 in [Vector2(-13, 20), Vector2(-17, 14), Vector2(-8, 23), Vector2(30, 12), Vector2(30, 20), Vector2(24, 29)]:
			var p: Vector2 = local.call(s.x, s.y)
			_palmera(p)
		_seto(local.call(-9.0, 30.0), local.call(-22.0, 17.0))
		_seto(local.call(29.0, 8.0), local.call(29.0, 30.0))
	else:
		# Setos a los costados, palmeras junto a la alberca y sombra a la entrada
		for s: float in [-1.0, 1.0]:
			_seto(local.call(s * 21.0, 20.0), local.call(s * 21.0, -8.0))
			_seto(local.call(s * 21.0, 20.4), local.call(s * 6.5, 20.4))
			for y: float in [-7.0, -14.0]:
				_palmera(local.call(s * 18.8, y + _rng.randf_range(-1.5, 1.5)))
			var q: Vector2 = local.call(s * 18.4, 23.0)
			if StreetPlan.street_distance(q) > 9.6:
				_planta(SOMBRA[_rng.randi() % 3], q, _rng.randf_range(0.7, 0.9))
	_portal(i)
	if COCHES.has(id):
		var spot: Vector2 = local.call(12.0, 21.5) if id == "casa_risco" else local.call(1.5, 13.0)
		var car := CAR_SCENE.instantiate() as DriveableCar
		car.definition = load("res://assets/vehicles/%s.tres" % COCHES[id])
		car.transform = Transform3D(Basis(Vector3.UP, yaw + PI * 0.5 + 0.2), Vector3(spot.x, level + 0.4, spot.y))
		Ensanche.estacionados.append(car)


## Dos pilares con luz donde la entrada deja la calle
func _portal(i: int) -> void:
	var line: PackedVector2Array = Ensanche.calles.get("Entrada %d" % i, PackedVector2Array())
	if line.size() < 3:
		return
	for k in range(1, line.size() - 1):
		var dir := (line[k + 1] - line[k - 1]).normalized()
		var side := dir.orthogonal() * (StreetPlan.CALLEJON + 0.9)
		var a := line[k] + side
		var b := line[k] - side
		if line[k].distance_to(line[0]) < 9.0 or StreetPlan.nearest_street(a, 40.0, 0)[1] < 0.55 or StreetPlan.nearest_street(b, 40.0, 0)[1] < 0.55:
			continue
		for p: Vector2 in [a, b]:
			var g := _obra(p)
			var base := Transform3D(Basis(Vector3.UP, -dir.angle()), Vector3(p.x, CityGrid.ground_y(p.x, p.y), p.y))
			g.box(Vector3(0.7, 2.6, 0.7), base.translated_local(Vector3(0, 0.9, 0)), g.material(Color("c9c3b6")), true)
			g.box(Vector3(0.74, 0.16, 0.74), base.translated_local(Vector3(0, 1.95, 0)), g.material(Color("ffd9a0"), 0.4, 0.0, 1.0))
			g.box(Vector3(0.86, 0.1, 0.86), base.translated_local(Vector3(0, 2.25, 0)), g.material(Color("2c2d2f")))
		return


# --- Carretera --------------------------------------------------------------------------------

## Guardarraíl de madera y acero donde la carretera va junto al cantil
func _barandal() -> void:
	var line: PackedVector2Array = Ensanche.calles["Carretera Panorámica"]
	var carry := 0.0
	var last := Vector2.INF
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		var length := a.distance_to(b)
		var dir := (b - a) / length
		while carry < length:
			var p := a + dir * carry
			carry += 4.0
			var side := dir.orthogonal()
			if Ensanche.shore(p + side * 10.0) > Ensanche.shore(p - side * 10.0):
				side = -side
			var q := p + side * (StreetPlan.CALLE + 1.5)
			var steep := CityGrid.ground_y(p.x, p.y) - CityGrid.ground_y(q.x + side.x * 9.0, q.y + side.y * 9.0)
			# Se abre en las entradas y en los cruces, donde los coches dan la vuelta abiertos
			if _cruce(p) or Ensanche.playa(p) > 0.35 or (Ensanche.shore(p) > 64.0 and steep < 2.2) or StreetPlan.nearest_street(q, 30.0, 0)[1] < 1.1:
				last = Vector2.INF
				continue
			if last != Vector2.INF and last.distance_to(q) < 6.5:
				_tramo(last, q)
			last = q
		carry -= length


## El Camino de la Sierra lleva barandal del lado del cantil en toda la subida
func _barandal_sierra() -> void:
	var line: PackedVector2Array = Ensanche.calles.get("Camino de la Sierra", PackedVector2Array())
	for side: float in [-1.0, 1.0]:
		var last := Vector2.INF
		for i in range(3, line.size() - 1):
			var out := (line[i + 1] - line[i - 1]).normalized().orthogonal() * side
			for q: Vector2 in [line[i].lerp(line[i - 1], 0.5) + out * (StreetPlan.CALLE + 1.5), line[i] + out * (StreetPlan.CALLE + 1.5)]:
				if CityGrid.ground_y(line[i].x, line[i].y) - CityGrid.ground_y(q.x + out.x * 8.0, q.y + out.y * 8.0) < 2.0 or StreetPlan.nearest_street(q, 30.0, 0)[1] < 1.0:
					last = Vector2.INF
					continue
				if last != Vector2.INF:
					_tramo(last, q)
				last = q


static func _cruce(p: Vector2) -> bool:
	for name: String in Ensanche.calles:
		if name == "Carretera Panorámica":
			continue
		var line: PackedVector2Array = Ensanche.calles[name]
		if minf(p.distance_to(line[0]), p.distance_to(line[-1])) < 15.0:
			return true
	return false


func _tramo(a: Vector2, b: Vector2) -> void:
	var g := _obra(a)
	var from := Vector3(a.x, CityGrid.ground_y(a.x, a.y), a.y)
	var to := Vector3(b.x, CityGrid.ground_y(b.x, b.y), b.y)
	var middle := (from + to) * 0.5
	var basis := Basis.looking_at((to - from).normalized(), Vector3.UP)
	var rail := Transform3D(basis, middle)
	g.box(Vector3(0.12, 0.34, from.distance_to(to) + 0.05), rail.translated_local(Vector3(0, 0.66, 0)), g.material(Color("8a6848")), true)
	g.box(Vector3(0.05, 0.1, from.distance_to(to) + 0.05), rail.translated_local(Vector3(0, 0.66, 0)), g.material(Color("8f959a"), 0.4, 0.6))
	g.box(Vector3(0.18, 1.2, 0.18), Transform3D(Basis(Vector3.UP, basis.get_euler().y), from + Vector3(0, 0.35, 0)), g.material(Color("5d5f60")))


## Postes delgados con brazo, alternados en los dos lados
func _faroles() -> void:
	for name: String in CALLES + ["Carretera Panorámica", "Camino de la Sierra"]:
		var line: PackedVector2Array = Ensanche.calles.get(name, PackedVector2Array())
		var half := StreetPlan.CALLE
		var step := 34.0 if name in CALLES else 46.0
		var walked := step * 0.5
		var flip := 1.0
		for i in range(1, line.size()):
			var a := line[i - 1]
			var length := a.distance_to(line[i])
			while walked < length:
				var dir := (line[i] - a) / length
				var side := dir.orthogonal() * flip
				var p := a + dir * walked + side * (half + 1.1)
				walked += step
				flip = -flip
				# En un cruce el tráfico toma el poste de enfrente por un obstáculo
				if StreetPlan.nearest_street(p, 30.0, 0)[1] < 0.8 or _cruce(p):
					continue
				_farol(p, -side)
			walked -= length


## Muretes de piedra a lo largo de las calles, con huecos en los cruces y en las entradas
func _muros() -> void:
	for name: String in CALLES:
		var line: PackedVector2Array = Ensanche.calles.get(name, PackedVector2Array())
		for i in range(1, line.size()):
			var a := line[i - 1]
			var dir := (line[i] - a).normalized()
			for s: float in [-1.0, 1.0]:
				var out := dir.orthogonal() * s
				var n := roundi(a.distance_to(line[i]) / 2.0)
				for k in n:
					var p := a + dir * (k + 0.5) * a.distance_to(line[i]) / n + out * (StreetPlan.CALLE + 3.0)
					if sin(p.x * 0.031 + s * 2.0) + sin(p.y * 0.037 + s) < -0.5 or _cruce(p) or StreetPlan.nearest_street(p, 40.0, 0)[1] < 2.6:
						continue
					if not _libre(p, 7.4):
						continue
					var g := _obra(p)
					var y0 := CityGrid.ground_y(p.x - dir.x, p.y - dir.y)
					var y1 := CityGrid.ground_y(p.x + dir.x, p.y + dir.y)
					var base := Transform3D(Basis.looking_at(Vector3(dir.x * 2.0, y1 - y0, dir.y * 2.0).normalized(), Vector3.UP), Vector3(p.x, (y0 + y1) * 0.5, p.y))
					g.box(Vector3(0.42, 1.5, 2.06), base.translated_local(Vector3(0, 0.25, 0)), g.masonry(Color("b3a48c")), true)
					g.box(Vector3(0.52, 0.1, 2.06), base.translated_local(Vector3(0, 1.04, 0)), g.material(Color("cfc6b4")))


func _farol(p: Vector2, hacia: Vector2) -> void:
	var g := _obra(p)
	var base := Transform3D(Basis(Vector3.UP, atan2(-hacia.y, hacia.x)), Vector3(p.x, CityGrid.ground_y(p.x, p.y), p.y))
	var steel := g.material(Color("34373a"), 0.5, 0.4)
	g.cyl(0.06, 0.1, 6.4, base.translated_local(Vector3(0, 3.1, 0)), steel, 8, true)
	g.box(Vector3(1.9, 0.09, 0.16), base.translated_local(Vector3(0.9, 6.25, 0)), steel)
	g.box(Vector3(0.8, 0.05, 0.2), base.translated_local(Vector3(1.4, 6.18, 0)), g.material(Color("ffe2b0"), 0.4, 0.0, 1.4))


# --- Vegetación ---------------------------------------------------------------------------------

## Grupos de pinos y matas en la ladera, sin tapar la vista de las casas al mar
func _arboleda() -> void:
	var placed := 0
	for attempt in 9000:
		if placed >= 1250:
			break
		var p := Vector2(_rng.randf_range(-880.0, -462.0), _rng.randf_range(-820.0, -180.0))
		var s := Ensanche.shore(p)
		if s < 16.0 or sin(p.x * 0.047 + 1.0) * sin(p.y * 0.041) + _rng.randf_range(-0.55, 0.55) < -0.12 or not _libre(p):
			continue
		if CityTerrain.normal_at(p.x, p.y).y < 0.86 or _vista(p) or not Presa.libre(p, 14.0):
			continue
		var y := CityGrid.ground_y(p.x, p.y)
		if y < Ensanche.SEA_Y + 3.0:
			continue
		var suerte := _rng.randf()
		if Presa.en_vista(p):
			# Frente a la presa solo matas bajas: que se vea desde la ciudad
			suerte = 1.0
		if suerte < 0.40 and s > 24.0:
			_planta(PINOS[_rng.randi() % 3], p, _rng.randf_range(0.75, 1.3))
		elif suerte < 0.50 and s > 24.0:
			_planta(ABETOS[_rng.randi() % 3], p, _rng.randf_range(0.6, 0.9))
		else:
			_planta(MATAS[_rng.randi() % MATAS.size()], p, _rng.randf_range(0.9, 1.7))
		placed += 1


static func _vista(p: Vector2) -> bool:
	for lote: Array in Ensanche.lotes:
		var q := Ensanche.en_lote(lote, p)
		if q.y > 0.0 and q.y < 75.0 and absf(q.x) < 16.0 + q.y * 0.25:
			return true
	return false
