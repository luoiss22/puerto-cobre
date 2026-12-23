extends Node3D

## Fondo de arena, algas y peces alrededor de la cámara. El mar no tiene suelo dibujado mar adentro:
## se arma aquí por pedazos, sigue a la cámara cerca del agua y se esconde tierra adentro. Es solo dibujo,
## sin choque. El agua deja de ser transparente antes de donde acaba (shaders/agua_clara.gdshaderinc).

const LADO := 36
const FILAS := 5
## Más arriba de esto sobre el agua ya no se ve el fondo
const ALTURA := 45.0
const PASO := 3.0
## Más hondo no se puede bajar (nado.gd, HONDO)
const TOPE := 9.6
const SHADER := preload("res://shaders/nado_fondo.gdshader")
const ALGAS := 130
const PECES := 108

var _centro := Vector2.INF
var _nivel := -INF
var _espera := 0.0
## Fila del fondo que sigue por calcular; -1 si está terminado
var _fila := -1
var _alturas := PackedFloat32Array()
var _moja := PackedByteArray()
var _arena := MeshInstance3D.new()
var _algas := MultiMesh.new()
var _peces := MultiMesh.new()


func _init() -> void:
	name = "Fondo"
	hide()


func _ready() -> void:
	_arena.material_override = _material(0)
	_arena.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arena)
	_reparte(_algas, _hoja(), ALGAS, 1)
	_reparte(_peces, _pez(), PECES, 2)


func _material(parte: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("parte", parte)
	return m


func _reparte(multi: MultiMesh, malla: Mesh, cuantos: int, parte: int) -> void:
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = malla
	multi.instance_count = cuantos
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = multi
	nodo.material_override = _material(parte)
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.extra_cull_margin = 8.0
	add_child(nodo)


## Mata de tres cintas que se angostan hacia la punta
func _hoja() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in 3:
		var d := Vector3.RIGHT.rotated(Vector3.UP, c * TAU / 3.0)
		var fuera := d.cross(Vector3.UP) * 0.16
		for k in 5:
			var tramo := []
			for q: Array in [[k, -1], [k, 1], [k + 1, 1], [k + 1, -1]]:
				var t: float = q[0] / 5.0
				tramo.append([fuera * (1.0 + t) + d * float(q[1]) * 0.085 * (1.0 - t * t * 0.95) + Vector3.UP * t * (1.0 - 0.18 * c), t])
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(fuera.normalized())
				st.set_uv(Vector2(0, 1.0 - tramo[i][1]))
				st.add_vertex(tramo[i][0])
	return st.commit()


## Pez de 34 cm con el frente en -Z
func _pez() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nariz := Vector3(0, 0, -0.17)
	var cola := Vector3(0, 0, 0.12)
	for s: float in [-1.0, 1.0]:
		var lado := Vector3(0.028 * s, 0, -0.03)
		for v: float in [-1.0, 1.0]:
			var filo := Vector3(0, 0.062 * v, -0.03)
			for tri: Array in [[nariz, lado, filo], [lado, cola, filo]]:
				for q: Vector3 in tri:
					st.set_normal(Vector3(s, 0.5 * v, 0).normalized())
					st.set_uv(Vector2(0, 0.5 + q.y * 8.0))
					st.add_vertex(q)
	for q: Vector3 in [cola - Vector3(0, 0, 0.02), Vector3(0, 0.06, 0.2), Vector3(0, -0.06, 0.2)]:
		st.set_normal(Vector3.RIGHT)
		st.set_uv(Vector2(0, 0.9))
		st.add_vertex(q)
	return st.commit()


func _piso(p: Vector2, nivel: float) -> float:
	# Donde sí hay terreno dibujado queda enterrado un palmo debajo
	return maxf(CityGrid.ground_y(p.x, p.y) - 0.25, nivel - TOPE + 0.7 * sin(p.x * 0.11) * cos(p.y * 0.09))


## Nivel del agua más cercana a la cámara, a menos de 40 m. -INF si no hay
func _agua_cerca(en: Vector3) -> float:
	var at := Vector2(en.x, en.z)
	for r: float in [0.0, 14.0, 28.0, 40.0]:
		for a in (8 if r > 0.0 else 1):
			var y := Isla.water_y(at + Vector2.from_angle(TAU * a / 8.0) * r)
			if y != -INF and en.y - y < ALTURA and y - en.y < 15.0:
				return y
	return -INF


func sigue(en: Vector3, delta: float) -> void:
	if _fila >= 0:
		_tejer()
		return
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = 0.2
	var nivel := _agua_cerca(en) if Isla.enabled else -INF
	if nivel == -INF:
		hide()
		_nivel = -INF
		return
	var c := (Vector2(en.x, en.z) / PASO).round() * PASO
	if c.distance_to(_centro) < 8.0 and absf(nivel - _nivel) < 0.4:
		return
	_centro = c
	_nivel = nivel
	_fila = 0
	_alturas.clear()
	_moja.clear()


## Unas filas por cuadro, para que no dé tirones; al terminar cambia el fondo de una vez
func _tejer() -> void:
	var ancho := LADO + 1
	var orilla := _centro - Vector2.ONE * LADO * PASO * 0.5
	var hasta := mini(_fila + FILAS, ancho)
	for z in range(_fila, hasta):
		for x in ancho:
			var q := orilla + Vector2(x, z) * PASO
			_moja.append(1 if absf(Isla.water_y(q) - _nivel) < 2.0 else 0)
			_alturas.append(_piso(q, _nivel))
	_fila = hasta
	if _fila < ancho:
		return
	_fila = -1
	var puntos := PackedVector3Array()
	var normales := PackedVector3Array()
	var indices := PackedInt32Array()
	for z in ancho:
		for x in ancho:
			var i := z * ancho + x
			puntos.append(Vector3(orilla.x + x * PASO, _alturas[i], orilla.y + z * PASO))
			var dx := _alturas[z * ancho + mini(x + 1, LADO)] - _alturas[z * ancho + maxi(x - 1, 0)]
			var dz := _alturas[mini(z + 1, LADO) * ancho + x] - _alturas[maxi(z - 1, 0) * ancho + x]
			normales.append(Vector3(-dx, 2.0 * PASO, -dz).normalized())
			# Solo bajo el agua: en tierra o al otro lado de la cortina no lleva
			if x < LADO and z < LADO and _moja[i] + _moja[i + 1] + _moja[i + ancho] + _moja[i + ancho + 1] > 0:
				indices.append_array([i, i + 1, i + ancho, i + 1, i + ancho + 1, i + ancho])
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = puntos
	datos[Mesh.ARRAY_NORMAL] = normales
	datos[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	if not indices.is_empty():
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	_arena.mesh = malla
	_plantar(_nivel)
	show()


## La misma alga cae siempre en el mismo lugar: se siembra por cuadros del mapa, no alrededor del buzo
func _plantar(nivel: float) -> void:
	var rng := RandomNumberGenerator.new()
	var k := 0
	var banco := 0
	var cuadro := Vector2i((_centro / 12.0).floor())
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			var aqui := cuadro + Vector2i(dx, dz)
			rng.seed = hash(aqui)
			var mata := (Vector2(aqui) + Vector2(rng.randf(), rng.randf())) * 12.0
			var fondo := _piso(mata, nivel)
			if fondo > nivel - 2.5 or absf(Isla.water_y(mata) - nivel) > 2.0:
				continue
			if rng.randf() < 0.42:
				for i in rng.randi_range(5, 11):
					if k >= ALGAS:
						break
					var q := mata + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 2.6
					var alto := minf(rng.randf_range(0.8, 3.2), nivel - fondo - 1.2)
					var base := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.1, alto, 1.1))
					_algas.set_instance_transform(k, Transform3D(base, Vector3(q.x, _piso(q, nivel) - 0.1, q.y)))
					_algas.set_instance_custom_data(k, Color(rng.randf(), 0, 0))
					k += 1
			elif rng.randf() < 0.3 and fondo < nivel - 4.0 and banco < 3:
				var especie := rng.randf()
				for i in PECES / 3:
					var j: int = banco * (PECES / 3) + i
					var talla := rng.randf_range(1.2, 2.2)
					_peces.set_instance_transform(j, Transform3D(Basis.IDENTITY, Vector3(mata.x, fondo + rng.randf_range(1.8, 3.8), mata.y)).scaled_local(Vector3.ONE * talla))
					# Van juntos: ángulos cercanos dentro del mismo banco
					_peces.set_instance_custom_data(j, Color(rng.randf() * 0.32, rng.randf() * 0.6, rng.randf(), especie))
				banco += 1
	_algas.visible_instance_count = k
	_peces.visible_instance_count = banco * (PECES / 3)
