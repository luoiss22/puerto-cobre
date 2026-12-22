extends OrillaObra

## Orilla de Puerto Cobre sobre el relieve de costa.gd: marina con puente levadizo, malecón con
## ciclovía y canchas al oriente, muelle de carga al norte, miradores al poniente y roca en las puntas.

const Levadizo := preload("res://scripts/puente_levadizo.gd")
const Malecon := preload("res://scripts/malecon.gd")


func build(palms: Array[Vector3]) -> void:
	_palms = palms
	_b = CityGrid.border()
	_rng.seed = 2612
	_marina()
	_cerrar(420.0)
	var malecon := Malecon.new()
	malecon.name = "Malecon"
	add_child(malecon)
	malecon.build(palms)
	_muelle()
	_cerrar(520.0)
	_miradores()
	_cerrar(300.0)
	_vegetacion()
	_rocas()
	_kits.sector_size = 96.0
	_kits.commit(self, 180.0, 380.0)
	_soltar_piedra()
	_soltar_pisos()


# --- Marina -------------------------------------------------------------------------------

func _cantil(a: Vector2, b: Vector2, adentro: Vector2, bajo := false) -> void:
	var largo := a.distance_to(b)
	var medio := (a + b) * 0.5 + adentro * 1.1
	var gira := absf(b.y - a.y) > absf(b.x - a.x)
	var planta := Vector3(2.2, 0.0, largo) if gira else Vector3(largo, 0.0, 2.2)
	var base := Transform3D(Basis.IDENTITY, Vector3(medio.x, 0.0, medio.y))
	if bajo:
		# Bajo el puente el muro se queda corto para que la hoja gire libre
		_box(base, Vector3(0, -3.95, 0), planta + Vector3(0, 6.1, 0), "9b968a", true)
		return
	_box(base, Vector3(0, -3.5, 0), planta + Vector3(0, 7.0, 0), "9b968a", true)
	_box(base, Vector3(0, 0.1, 0), planta + Vector3(0.1, 0.22, 0.1), "cdbb9b", true)
	# Franja oscura que deja la marea y bitas para amarrar
	var cara := Vector3(adentro.x, 0, adentro.y) * 1.12
	_box(base, cara + Vector3(0, Isla.SEA_Y + 0.25, 0), (Vector3(0.04, 0.5, largo) if gira else Vector3(largo, 0.5, 0.04)), "4e5a4c")
	var n := floori(largo / 9.0)
	for i in n:
		var t := (i + 0.5) / n - 0.5
		var p := base.translated_local(cara * 0.45 + (Vector3(0, 0, largo * t) if gira else Vector3(largo * t, 0, 0)))
		_g.cyl(0.2, 0.16, 0.5, p.translated_local(Vector3(0, 0.45, 0)), _g.material(Color("2a3338"), 0.4, 0.4), 10)


func _marina() -> void:
	var r := Costa.DARSENA
	var z0 := Costa.CANAL_Z - Costa.CANAL_HALF
	var z1 := Costa.CANAL_Z + Costa.CANAL_HALF
	_cantil(r.position, Vector2(r.end.x, r.position.y), Vector2(0, 1))
	_cantil(Vector2(r.position.x, r.end.y), r.end, Vector2(0, -1))
	_cantil(r.position, Vector2(r.position.x, r.end.y), Vector2(1, 0))
	_cantil(Vector2(r.end.x, r.position.y), Vector2(r.end.x, z0 + 2.2), Vector2(-1, 0))
	_cantil(Vector2(r.end.x, z1 - 2.2), r.end, Vector2(-1, 0))
	for borde: Array in [[z0, Vector2(0, 1)], [z1, Vector2(0, -1)]]:
		var z: float = borde[0]
		_cantil(Vector2(r.end.x, z), Vector2(406.4, z), borde[1])
		_cantil(Vector2(406.4, z), Vector2(432.6, z), borde[1], true)
		_cantil(Vector2(432.6, z), Vector2(472, z), borde[1])
	for z: float in [-28.0, -14.0, 0.0, 50.0]:
		_farol(r.end.x + 1.6, z)
	for z in range(-26, 56, 16):
		_farol(r.position.x - 1.6, z)
	# Barandal del canal, menos donde cruza el puente
	for z: float in [z0 - 0.6, z1 + 0.6]:
		for tramo: Vector2 in [Vector2(401, 406), Vector2(433, 456)]:
			_box(Transform3D(Basis.IDENTITY, Vector3((tramo.x + tramo.y) * 0.5, 0, z)), Vector3(0, 1.0, 0), Vector3(tramo.y - tramo.x, 0.1, 0.1), "f0e8d2", true)
			_box(Transform3D(Basis.IDENTITY, Vector3((tramo.x + tramo.y) * 0.5, 0, z)), Vector3(0, 0.6, 0), Vector3(tramo.y - tramo.x, 0.07, 0.07), "f0e8d2")
			var x := tramo.x
			while x <= tramo.y:
				_box(Transform3D(Basis.IDENTITY, Vector3(x, 0, z)), Vector3(0, 0.5, 0), Vector3(0.12, 1.0, 0.12), "f0e8d2")
				x += 2.5
	_letrero(_at(403.0, 48.0, 0.0, PI * 0.5), "MARINA DEL COBRE")
	var puente := Levadizo.new()
	puente.name = "PuenteLevadizo"
	add_child(puente)
	puente.build()
	# Piedra a los dos lados de cada escollera, dentro y fuera del agua
	for arm: Array in Costa.ESCOLLERAS:
		for i in range(1, arm.size()):
			var a: Vector2 = arm[i - 1]
			var b: Vector2 = arm[i]
			# Andador de concreto por la cresta, hasta el faro
			var giro := Basis(Vector3.UP, -(b - a).angle())
			var m := (a + b) * 0.5
			_g.box(Vector3(a.distance_to(b) + 1.2, 0.5, 2.4), Transform3D(giro, Vector3(m.x, Costa.ESCOLLERA_Y + 0.02, m.y)), _g.material(Color("b9b3a4")), true)
			var n := ceili(a.distance_to(b) / 1.25)
			for k in n:
				for s: float in [-1.0, 1.0]:
					var normal := (b - a).normalized().orthogonal() * s
					var p := a.lerp(b, float(k) / n) + normal * _rng.randf_range(2.3, 6.4)
					if absf(p.y - Costa.CANAL_Z) < Costa.CANAL_HALF - 0.5:
						continue
					_roca(p, _rng.randf_range(1.6, 3.4))


# --- Muelle de carga del norte --------------------------------------------------------------

func _muelle() -> void:
	var x0 := Costa.MUELLE.x
	var x1 := Costa.MUELLE.y
	var orilla := -_b - Costa.MUELLE_FUERA
	var medio := (x0 + x1) * 0.5
	var largo := x1 - x0
	# Losa hasta el cantil: abajo el relieve es la misma cota
	var losa := Transform3D(Basis.IDENTITY, Vector3(medio, 0, orilla + 11.0))
	_box(losa, Vector3(0, -0.36, 0), Vector3(largo + 3.0, 0.8, 26.0), "8f8d86", true)
	_piso("patio", Vector2(medio, orilla + 11.7), Vector2(largo * 0.5 + 1.4, 12.2), 0.085)
	_box(Transform3D(Basis.IDENTITY, Vector3(medio, 0, orilla - 1.2)), Vector3(0, -6.0, 0), Vector3(largo + 3.0, 12.2, 2.4), "7f7c74", true)
	_box(Transform3D(Basis.IDENTITY, Vector3(medio, 0, orilla - 1.2)), Vector3(0, 0.2, 0), Vector3(largo + 3.0, 0.32, 1.0), "e0ae2c", true)
	for s: float in [x0 - 1.4, x1 + 1.4]:
		_box(Transform3D(Basis.IDENTITY, Vector3(s, 0, orilla + 11.0)), Vector3(0, -6.0, 0), Vector3(2.0, 12.0, 26.0), "7f7c74", true)
	for i in 22:
		var x := x0 + 6.0 + i * (largo - 12.0) / 21.0
		_box(Transform3D(Basis.IDENTITY, Vector3(x, 0, orilla - 2.5)), Vector3(0, -1.1, 0), Vector3(1.0, 2.2, 0.5), "23272a")
		_g.cyl(0.3, 0.22, 0.6, Transform3D(Basis.IDENTITY, Vector3(x + 3.0, 0.5, orilla + 0.2)), _g.material(Color("2a3338"), 0.4, 0.4), 10)
	for z: float in [orilla + 3.0, orilla + 15.0]:
		_box(Transform3D(Basis.IDENTITY, Vector3(medio, 0.06, z)), Vector3.ZERO, Vector3(largo - 8.0, 0.08, 0.14), "4b4f50")
	for x: float in [232.0, 322.0]:
		_portico(x, orilla)
	# Patio de contenedores en la franja, con pasillos a la altura de cada calle
	var pinturas := ["a6402c", "dc912d", "25576a", "288885", "d6ceac", "3f6e4a"]
	for i in range(3, 8):
		for fila in 3:
			for col in 3:
				if _rng.randf() < 0.16:
					continue
				var x := i * 52.0 + 13.0 + col * 13.0
				var z := -428.0 - fila * 6.2
				if x > x1 + 6.0:
					continue
				for n in _rng.randi_range(1, 4):
					var base := _at(x, z, n * 2.75)
					var pintura: String = pinturas[_rng.randi() % pinturas.size()]
					_box(base, Vector3(0, 1.35, 0), Vector3(12.0, 2.7, 2.5), pintura, true)
					for r in 9:
						for s: float in [-1.27, 1.27]:
							_box(base, Vector3(-5.2 + r * 1.3, 1.35, s), Vector3(0.14, 2.45, 0.07), pintura)
	_carguero(Vector3(278.0, Isla.SEA_Y, orilla - 13.5))
	_letrero(_at(172.0, -428.0, 0.0, PI * 0.5), "MUELLE NORTE · CARGA")
	for x: float in [190.0, 262.0, 292.0, 366.0, 398.0]:
		_farol(x, orilla + 23.0)


## Grúa pórtico: cuatro patas sobre los rieles y la pluma sobre el barco
func _portico(x: float, orilla: float) -> void:
	var base := Transform3D(Basis.IDENTITY, Vector3(x, 0.1, orilla + 9.0))
	var azul := "2b6a9c"
	for sx: float in [-6.0, 6.0]:
		for sz: float in [-6.0, 6.0]:
			_box(base, Vector3(sx, 11.0, sz), Vector3(1.1, 22.0, 1.1), azul, true)
			_box(base, Vector3(sx, 0.6, sz), Vector3(2.0, 1.2, 3.0), "2a3338", true)
		_box(base, Vector3(sx, 9.0, 0), Vector3(0.9, 0.9, 12.0), azul)
		_box(base, Vector3(sx, 21.6, 0), Vector3(1.0, 1.2, 13.0), azul)
	for sz: float in [-6.0, 6.0]:
		_box(base, Vector3(0, 21.6, sz), Vector3(13.0, 1.2, 1.0), azul)
	for sx: float in [-1.7, 1.7]:
		_box(base, Vector3(sx, 23.0, -9.0), Vector3(0.8, 1.4, 48.0), "e0ae2c")
	for i in 12:
		_box(base, Vector3(0, 23.0, 13.0 - i * 4.0), Vector3(3.4, 0.4, 0.4), "e0ae2c")
	_box(base, Vector3(0, 28.5, -4.0), Vector3(1.0, 11.0, 1.0), azul)
	for fin: float in [-31.0, 13.0]:
		for s: float in [-1.7, 1.7]:
			_g.cable(base * Vector3(0, 33.8, -4.0), base * Vector3(s, 23.8, fin), 0.0, 1, _g.material(Color("39434a")))
	_box(base, Vector3(0, 21.4, -18.0), Vector3(3.6, 2.2, 3.0), CREMA)
	_box(base, Vector3(3.2, 20.6, -15.0), Vector3(2.0, 2.2, 2.4), TINTA)
	for s: float in [-1.0, 1.0]:
		_box(base, Vector3(s, 16.4, -18.0), Vector3(0.07, 8.0, 0.07), "20282c")
	_box(base, Vector3(0, 12.2, -18.0), Vector3(11.6, 0.5, 2.3), "e0ae2c")
	_box(base, Vector3(0, 10.6, -18.0), Vector3(12.0, 2.7, 2.5), "a6402c")


func _carguero(p: Vector3) -> void:
	var base := Transform3D(Basis.IDENTITY, p)
	var casco := _g.material(Color("7c2a22"))
	var obra := _g.material(Color("26343c"))
	var cortes := [Vector2(-46, 6.4), Vector2(-42, 7.8), Vector2(30, 7.8), Vector2(40, 4.6), Vector2(48, 0.1)]
	for i in cortes.size() - 1:
		var a: Vector2 = cortes[i]
		var b: Vector2 = cortes[i + 1]
		for s: float in [-1.0, 1.0]:
			_g.quad(base * Vector3(a.x * 0.96, -2.0, a.y * 0.8 * s), base * Vector3(b.x * 0.96, -2.0, b.y * 0.8 * s),
				base * Vector3(b.x * 0.97, 0.7, b.y * 0.9 * s), base * Vector3(a.x * 0.97, 0.7, a.y * 0.9 * s), Vector3(0, 0, s), casco)
			_g.quad(base * Vector3(a.x * 0.97, 0.7, a.y * 0.9 * s), base * Vector3(b.x * 0.97, 0.7, b.y * 0.9 * s),
				base * Vector3(b.x, 5.6, b.y * s), base * Vector3(a.x, 5.6, a.y * s), Vector3(0, 0, s), obra)
		_g.quad(base * Vector3(a.x, 5.0, a.y), base * Vector3(b.x, 5.0, b.y), base * Vector3(b.x, 5.0, -b.y), base * Vector3(a.x, 5.0, -a.y), Vector3.UP, _g.material(Color("6b4a3a")))
	_g.quad(base * Vector3(-46, 5.6, -6.4), base * Vector3(-46, 5.6, 6.4), base * Vector3(-44.2, -2.0, 5.1), base * Vector3(-44.2, -2.0, -5.1), Vector3.LEFT, obra)
	_g.collider_box(Vector3(84, 7.6, 15.6), base.translated_local(Vector3(-4, 1.2, 0)))
	for i in 4:
		_box(base, Vector3(-37, 6.4 + i * 2.7, 0), Vector3(8.5 - i * 0.6, 2.7, 13.4 - i * 1.2), "eceadf", true)
		_box(base, Vector3(-32.7 - i * 0.3, 6.8 + i * 2.7, 0), Vector3(0.12, 1.0, 11.6 - i * 1.2), TINTA)
	_box(base, Vector3(-39.5, 18.6, 0), Vector3(3.0, 4.0, 3.4), COBRE)
	_g.text("ESTRELLA DEL NORTE", 1.5, 0.05, base.translated_local(Vector3(14, 3.2, 7.75)), _g.material(Color("eceadf")))
	var pinturas := ["a6402c", "dc912d", "25576a", "288885", "d6ceac", "3f6e4a"]
	for x in 4:
		for z in 5:
			for y in _rng.randi_range(1, 4):
				_box(base, Vector3(-22.5 + x * 12.6, 6.4 + y * 2.75, (z - 2) * 2.65), Vector3(12.0, 2.7, 2.5), pinturas[_rng.randi() % pinturas.size()], y == 0)


# --- Miradores del poniente -----------------------------------------------------------------

func _miradores() -> void:
	var nombres := Costa.MIRADORES
	for z: float in nombres:
		var piso := CityGrid.ground_y(-_b + 1.0, z) + 0.1
		var base := Transform3D(Basis.IDENTITY, Vector3(-_b + 0.6, piso, z))
		_g.cyl(8.6, 8.6, 0.5, base.translated_local(Vector3(0, -0.2, 0)), _g.material(Color("cdbb9b")), 28, true)
		_g.cyl(8.2, 5.4, 12.0, base.translated_local(Vector3(0, -6.4, 0)), _g.masonry(Color("b9a98c")), 28, true)
		_g.torus(6.2, 6.5, base.translated_local(Vector3(0, 0.05, 0)), _g.material(Color(COBRE)), 32)
		# Barandal del lado del vacío
		for i in 15:
			var a := PI * 0.5 + PI * (i + 0.5) / 15.0
			var tramo := base.translated_local(Vector3(cos(a) * 8.3, 0, -sin(a) * 8.3)).rotated_local(Vector3.UP, a)
			_box(tramo, Vector3(0, 1.08, 0), Vector3(0.16, 0.1, 1.78), TINTA, true)
			_box(tramo, Vector3(0, 0.55, 0), Vector3(0.03, 0.9, 1.74), "8fb3b5")
			_box(tramo, Vector3(0, 0.55, -0.87), Vector3(0.1, 1.1, 0.1), TINTA)
		for s: float in [-1.0, 1.0]:
			var lente := base.translated_local(Vector3(-6.4, 0, s * 2.6))
			_g.cyl(0.09, 0.15, 1.3, lente.translated_local(Vector3(0, 0.65, 0)), _g.material(Color("3d4649")), 10, true)
			_g.cyl(0.16, 0.2, 0.75, lente.translated_local(Vector3(0, 1.45, 0)) * Transform3D(Basis(Vector3.BACK, PI * 0.5 + 0.12), Vector3.ZERO), _g.material(Color(COBRE), 0.4, 0.5), 12)
			_banca(base.translated_local(Vector3(-1.5, 0.05, s * 4.6)).rotated_local(Vector3.UP, -PI * 0.5))
		# Pérgola de madera a la entrada
		for sx: float in [1.6, 5.4]:
			for sz: float in [-2.4, 2.4]:
				_box(base, Vector3(sx, 1.5, sz), Vector3(0.22, 3.0, 0.22), MADERA, true)
			_box(base, Vector3(sx, 3.0, 0), Vector3(0.2, 0.24, 6.4), MADERA)
		for k in 9:
			_box(base, Vector3(3.5, 3.2, (k - 4) * 0.72), Vector3(5.4, 0.14, 0.12), MADERA)
		_letrero(_at(-438.0, z + 9.0, 0.0, PI * 0.5), nombres[z])
		_farol(-446.0, z - 9.0)
		_piso("arena", Vector2(-436.0, z), Vector2(12.0, 2.4), 0.09)
		_cerrar(300.0)
	# Andador de grava a lo largo de la franja
	var a := -432.0
	while a < 432.0:
		_piso("arena", Vector2(-434.0, a + 8.0), Vector2(1.5, 8.0), 0.08)
		a += 16.0


# --- Vegetación y roca ----------------------------------------------------------------------

func _estorba(p: Vector2) -> bool:
	for spot: Array in preload("res://scripts/stunt_ramps.gd").spots():
		var at: Vector3 = spot[0]
		if p.distance_to(Vector2(at.x, at.z)) < 20.0:
			return true
	if p.x < 0.0 and p.x < -absf(p.y):
		for z: float in Costa.MIRADORES:
			if absf(p.y - z) < 13.0:
				return true
	var heli := CityGrid.helipad()
	var taller := CityGrid.paint_shop()
	return p.distance_to(Vector2(heli.x, heli.z)) < 20.0 or p.distance_to(Vector2(taller.x, taller.z)) < 22.0


func _vegetacion() -> void:
	# Poniente, norte y sur: pasto con arboleda suelta. Se deja ver el mar entre los grupos.
	for i in 330:
		var lado := i % 3
		var t := _rng.randf_range(-446.0, 446.0)
		var hondo := _rng.randf_range(427.0, 452.0)
		var p := Vector2(-hondo, t)
		if lado == 1:
			if t > Costa.MUELLE.x - 12.0:
				continue
			p = Vector2(t, -hondo)
		elif lado == 2:
			if absf(t - Volcan.CAUSE_X) < 16.0:
				continue
			p = Vector2(t, hondo)
		if sin(t * 0.045 + lado) < -0.15 or _estorba(p) or (lado == 0 and absf(p.x + 434.0) < 3.0) or p.distance_to(Vector2(0, -450)) < 14.0:
			continue
		if _rng.randf() < 0.55:
			_planta(PINOS[_rng.randi() % 3] if lado < 2 else SOMBRA[_rng.randi() % SOMBRA.size()], p.x, p.y, _rng.randf_range(0.7, 1.1), false)
		else:
			_planta("seto", p.x, p.y, _rng.randf_range(0.7, 1.1))
	# Pinos en las puntas de tierra y palmeras en las del oriente
	for punta: Array in Costa.PUNTAS:
		var at: Vector2 = punta[0]
		if at.x > 0.0 and absf(at.x) >= _b:
			continue
		var afuera := Vector2(signf(at.x), 0) if absf(at.x) >= _b else Vector2(0, signf(at.y))
		for i in 26:
			var p := at + afuera * _rng.randf_range(5.0, 78.0) + afuera.orthogonal() * _rng.randfn(0.0, float(punta[1]) * 0.42)
			var y := CityGrid.ground_y(p.x, p.y)
			if y < Isla.SEA_Y + 1.1 or CityTerrain.normal_at(p.x, p.y).y < 0.86:
				continue
			if at.x > 0 and absf(at.x) >= _b:
				_palma(p.x, p.y)
			else:
				_planta(PINOS[_rng.randi() % 3], p.x, p.y, _rng.randf_range(0.8, 1.25))


## Camina el contorno y deja piedra donde el terreno entra al agua: mucha en las puntas y los
## acantilados, casi nada frente a la playa
func _rocas() -> void:
	for lado in 3:
		var t := -452.0
		while t < 452.0:
			t += _rng.randf_range(4.0, 8.0)
			var base := Vector2(_b, t)
			var afuera := Vector2.RIGHT
			if lado == 1:
				base = Vector2(t, -_b)
				afuera = Vector2.UP
				if t > Costa.MUELLE.x - 6.0 and t < Costa.MUELLE.y + 6.0:
					continue
			elif lado == 2:
				base = Vector2(-_b, t)
				afuera = Vector2.LEFT
			var punta := smoothstep(20.0, 50.0, Costa.saliente(base))
			var alto := smoothstep(7.0, 18.0, CityGrid.ground_y(base.x, base.y))
			# La playa del noreste va sin piedra; en el oriente solo la hay en Punta Lomas
			if lado == 0 and t < 312.0:
				continue
			if _rng.randf() > maxf(maxf(punta, alto), 0.05):
				continue
			var d := 2.0
			while d < 150.0 and CityGrid.ground_y(base.x + afuera.x * d, base.y + afuera.y * d) > Isla.SEA_Y + 0.4:
				d += 2.0
			if d >= 150.0:
				continue
			for k in _rng.randi_range(2, 5):
				_roca(base + afuera * (d + _rng.randf_range(-7.0, 5.0)) + afuera.orthogonal() * _rng.randf_range(-3.0, 3.0), _rng.randf_range(1.4, 5.5))
