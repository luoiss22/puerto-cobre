extends Node3D

## Dibuja los tres muros (ver scripts/muralla.gd). De cada tramo hay siempre una silueta ligera; el tramo
## completo, con sus orillas redondas, su choque y sus faroles, sólo se carga cerca y se suelta al alejarse.
## Una lámina por dentro del muro tapa lo que queda atrás, para no dibujarlo.

const Elevador := preload("res://scripts/muralla_elevador.gd")
const CERCA := 520.0
const SUELTA := 680.0
const A_LA_VEZ := 3
const CADA := 0.15

var _tramos: Array[Array] = []
var _siluetas: Array[MeshInstance3D] = []
## Tres puntos por tramo para medir qué tan lejos está
var _puntos: Array[PackedVector2Array] = []
var _cargados := {}
## Tramos que se están armando en otro hilo: índice -> [tarea, caja con el resultado]
var _haciendo := {}
var _materiales: Array[ShaderMaterial] = []
var _reloj := 0.0
var _farol: Mesh
var _foco: Mesh


func build() -> void:
	for alto: float in Muralla.ALTOS:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/muralla.gdshader")
		m.set_shader_parameter("grano", load("res://assets/isla/edificios/T_Concrete_BaseColor.png"))
		m.set_shader_parameter("paving", preload("res://assets/city/coast/worn_asphalt_diff_4k.jpg"))
		m.set_shader_parameter("alto", alto)
		_materiales.append(m)
	_piezas_de_farol()
	for k in 3:
		Muralla.trazo(k)
	_tramos = Muralla.tramos()
	var hechos := []
	hechos.resize(_tramos.size())
	var turno := Mutex.new()
	var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var arrays := Muralla.malla(_tramos[i], false)
		turno.lock()
		hechos[i] = arrays
		turno.unlock(), _tramos.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	for i in _tramos.size():
		var tramo := _tramos[i]
		var silueta := _pieza(hechos[i], tramo[0], false)
		silueta.name = "Silueta_%d" % i
		_siluetas.append(silueta)
		add_child(silueta)
		var puntos := PackedVector2Array()
		for t: float in [0.0, 0.5, 1.0]:
			var q := Muralla.en(tramo[0], lerpf(tramo[1], tramo[2], t))
			puntos.append(Vector2(q.x, q.y))
		_puntos.append(puntos)
	for muro in 3:
		for cual in 4:
			_puerta(muro, cual)
			var elevador := Elevador.new()
			elevador.name = "Elevador_%d_%d" % [muro, cual]
			add_child(elevador)
			elevador.build_en(muro, cual)
		_oclusor(muro)


func _pieza(arrays: Array, muro: int, sombra: bool) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var pieza := MeshInstance3D.new()
	pieza.mesh = mesh
	pieza.material_override = _materiales[muro]
	pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return pieza


static func _solido(arrays: Array) -> StaticBody3D:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var caras := PackedVector3Array()
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		caras.append(vertices[i])
	return _solido_de(caras)


static func _solido_de(caras: PackedVector3Array) -> StaticBody3D:
	var forma := ConcavePolygonShape3D.new()
	forma.backface_collision = true
	forma.set_faces(caras)
	var choque := CollisionShape3D.new()
	choque.shape = forma
	var cuerpo := StaticBody3D.new()
	cuerpo.add_child(choque)
	return cuerpo


# --- Carga por tramos ---------------------------------------------------------------------

func _process(delta: float) -> void:
	_recoger()
	_reloj -= delta
	if _reloj > 0.0:
		return
	_reloj = CADA
	var camara := get_viewport().get_camera_3d()
	if camara == null:
		return
	var aqui := Vector2(camara.global_position.x, camara.global_position.z)
	var pedidos: Array[Vector2] = []
	for i in _tramos.size():
		var lejos := INF
		var puntos := _puntos[i]
		for k in 2:
			lejos = minf(lejos, aqui.distance_to(Geometry2D.get_closest_point_to_segment(aqui, puntos[k], puntos[k + 1])))
		if _cargados.has(i):
			if lejos > SUELTA:
				(_cargados[i] as Node3D).queue_free()
				_cargados.erase(i)
				_siluetas[i].visible = true
		elif lejos < CERCA and not _haciendo.has(i):
			pedidos.append(Vector2(lejos, i))
	if pedidos.is_empty():
		return
	pedidos.sort()
	for pedido in pedidos:
		if _haciendo.size() >= A_LA_VEZ:
			break
		var i := int(pedido.y)
		var tramo := _tramos[i]
		var caja := []
		_haciendo[i] = [WorkerThreadPool.add_task(func() -> void:
			var choque := PackedVector3Array()
			for parte: int in [1, 2]:
				var arrays := Muralla.malla(tramo, true, parte)
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				for k: int in arrays[Mesh.ARRAY_INDEX]:
					choque.append(vertices[k])
				caja.append(arrays)
			caja.append(choque)), caja]


## Pone en su lugar un tramo ya armado por cuadro, para que no se sienta el tirón
func _recoger() -> void:
	for i: int in _haciendo:
		var item: Array = _haciendo[i]
		if not WorkerThreadPool.is_task_completed(item[0]):
			continue
		WorkerThreadPool.wait_for_task_completion(item[0])
		_haciendo.erase(i)
		# Las sombras del juego llegan a 70 m: la de un muro de 300 m se vería como un manchón que sigue al
		# jugador. Sólo el pretil la hace, sobre la calle de arriba
		var pieza := _pieza(item[1][0], _tramos[i][0], false)
		pieza.name = "Tramo_%d" % i
		pieza.add_child(_pieza(item[1][1], _tramos[i][0], true))
		pieza.add_child(_solido_de(item[1][2]))
		_faroles(pieza, _tramos[i])
		add_child(pieza)
		_cargados[i] = pieza
		_siluetas[i].visible = false
		return


func _exit_tree() -> void:
	for i: int in _haciendo:
		WorkerThreadPool.wait_for_task_completion(_haciendo[i][0])
	_haciendo.clear()


## Cuántos tramos completos hay ahora y cuántos son en total
func cuenta() -> Vector2i:
	return Vector2i(_cargados.size(), _tramos.size())


# --- Faroles ------------------------------------------------------------------------------

func _piezas_de_farol() -> void:
	var poste := CylinderMesh.new()
	poste.top_radius = 0.09
	poste.bottom_radius = 0.16
	poste.height = 7.0
	poste.radial_segments = 8
	poste.rings = 0
	var hierro := StandardMaterial3D.new()
	hierro.albedo_color = Color("2c2f33")
	hierro.roughness = 0.5
	hierro.metallic = 0.6
	poste.material = hierro
	_farol = poste
	var foco := SphereMesh.new()
	foco.radius = 0.42
	foco.height = 0.84
	foco.radial_segments = 12
	foco.rings = 6
	var luz := StandardMaterial3D.new()
	luz.albedo_color = Color("ffd9a0")
	luz.emission_enabled = true
	luz.emission = Color("ffc074")
	luz.emission_energy_multiplier = 1.8
	foco.material = luz
	_foco = foco


func _repetir(padre: Node3D, malla: Mesh, sitios: Array[Vector3], alcance: float) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = malla
	multi.instance_count = sitios.size()
	for k in sitios.size():
		multi.set_instance_transform(k, Transform3D(Basis.IDENTITY, sitios[k]))
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = multi
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.visibility_range_end = alcance
	padre.add_child(nodo)


func _faroles(pieza: Node3D, tramo: Array) -> void:
	var postes: Array[Vector3] = []
	var focos: Array[Vector3] = []
	var piso: float = GranPlata.NIVELES[tramo[0]] + Muralla.ALTOS[tramo[0]] - Muralla.PISO
	var n := roundi((float(tramo[2]) - float(tramo[1])) / float(tramo[3]))
	for k in n:
		if tramo[4] and k == int(Muralla.ELEVADOR_VANO):
			continue
		var q := Muralla.en(tramo[0], float(tramo[1]) + (k + 0.5) * float(tramo[3]))
		var o := 12.9 if k % 2 == 0 else -12.9
		var p := Vector3(q.x + q.z * o, piso, q.y + q.w * o)
		postes.append(p + Vector3.UP * 3.5)
		focos.append(p + Vector3.UP * 7.2)
	_repetir(pieza, _farol, postes, 600.0)
	_repetir(pieza, _foco, focos, 700.0)


# --- Puertas ------------------------------------------------------------------------------

func _puerta(muro: int, cual: int) -> void:
	var arrays := Muralla.portal(muro, cual)
	var pieza := _pieza(arrays, muro, true)
	pieza.name = "Puerta_%d_%d" % [muro, cual]
	pieza.add_child(_solido(arrays))
	add_child(pieza)
	var q := Muralla.en(muro, Muralla.puertas(muro)[cual])
	var nivel: float = GranPlata.NIVELES[muro]
	# Focos a los dos lados del paso
	var focos: Array[Vector3] = []
	for o in range(-10, 76, 12):
		for s: float in [-14.4, 14.4]:
			focos.append(Vector3(q.x + q.z * o - q.w * s, nivel + 21.0, q.y + q.w * o + q.z * s))
	_repetir(pieza, _foco, focos, 900.0)
	for o: float in [4.0, 52.0]:
		var luz := OmniLight3D.new()
		luz.position = Vector3(q.x + q.z * o, nivel + 26.0, q.y + q.w * o)
		luz.light_color = Color("ffc58a")
		luz.light_energy = 2.4
		luz.omni_range = 46.0
		luz.distance_fade_enabled = true
		luz.distance_fade_begin = 200.0
		luz.distance_fade_length = 60.0
		pieza.add_child(luz)
	_medallon(pieza, muro, q, nivel)


## Disco de piedra con un lingote de cobre, acostado sobre la caída del muro
func _medallon(padre: Node3D, muro: int, q: Vector4, nivel: float) -> void:
	var alto: float = Muralla.ALTOS[muro]
	var z := 96.0
	var o := Muralla.pie(z, alto)
	var fuera := Vector3(q.z, 0, q.w)
	var sube := (Vector3.UP * 12.0 + fuera * (Muralla.pie(z + 6.0, alto) - Muralla.pie(z - 6.0, alto))).normalized()
	var lado := sube.cross(fuera).normalized()
	var sitio := Transform3D(Basis(lado, sube, lado.cross(sube)), Vector3(q.x, nivel + z, q.y) + fuera * o)
	var disco := func(t: float, mete: float) -> Vector2: return Vector2.from_angle(t) * (13.5 - mete)
	var piedra := StandardMaterial3D.new()
	piedra.albedo_color = Color("c3c5c1")
	piedra.albedo_texture = load("res://assets/isla/edificios/T_Concrete_BaseColor.png")
	piedra.uv1_scale = Vector3.ONE * 0.16
	piedra.roughness = 0.9
	_relieve(padre, sitio, disco, 48, 1.9, 1.5, piedra)
	var lingote := func(t: float, mete: float) -> Vector2:
		# Trapecio de esquinas redondas
		var c := Vector2.from_angle(t)
		var e := 1.0 / pow(pow(absf(c.x), 7.0) + pow(absf(c.y), 7.0), 1.0 / 7.0)
		var p := c * e
		return Vector2(p.x * (6.3 - mete) * (1.0 - 0.2 * p.y), p.y * (4.6 - mete))
	var cobre := StandardMaterial3D.new()
	cobre.albedo_color = Color("a85a34")
	cobre.roughness = 0.42
	cobre.metallic = 0.55
	_relieve(padre, sitio.translated_local(Vector3(0, 0, 1.7)), lingote, 48, 2.0, 0.8, cobre)


## Pieza que sobresale `sale` con la orilla redondeada; `contorno` da el punto a un ángulo, metido unos metros
func _relieve(padre: Node3D, sitio: Transform3D, contorno: Callable, n: int, sale: float, orilla: float, material: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var anillos: Array[Vector2] = [Vector2(0.0, -4.0)]
	for i in 6:
		var a := PI * 0.5 * i / 5.0
		anillos.append(Vector2(orilla * (1.0 - cos(a)), sale - orilla + orilla * sin(a)))
	for k in anillos.size():
		for i in n + 1:
			var p: Vector2 = contorno.call(TAU * i / n, anillos[k].x)
			st.set_uv(p)
			st.add_vertex(Vector3(p.x, p.y, anillos[k].y))
	for k in anillos.size() - 1:
		for i in n:
			var a := k * (n + 1) + i
			for j: int in [a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2]:
				st.add_index(j)
	var centro := anillos.size() * (n + 1)
	st.set_uv(Vector2.ZERO)
	st.add_vertex(Vector3(0, 0, sale))
	for i in n:
		for j: int in [centro - n - 1 + i, centro, centro - n + i]:
			st.add_index(j)
	st.generate_normals()
	var pieza := MeshInstance3D.new()
	pieza.mesh = st.commit()
	pieza.material_override = material
	pieza.transform = sitio
	pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pieza.visibility_range_end = 2600.0
	padre.add_child(pieza)


# --- Oclusión -----------------------------------------------------------------------------

## Lámina por el eje del muro, con el hueco de cada puerta
func _oclusor(muro: int) -> void:
	var p := Muralla.puertas(muro)
	var nivel: float = GranPlata.NIVELES[muro]
	var arriba: float = nivel + Muralla.ALTOS[muro] - 8.0
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for k in 4:
		var n := ceili((p[k + 1] - p[k] - 60.0) / 40.0)
		for i in n + 3:
			# La primera y la última columna son los lados de la puerta; sobre ella la lámina empieza más arriba
			var u := p[k] if i == 0 else (p[k + 1] if i == n + 2 else lerpf(p[k] + 30.0, p[k + 1] - 30.0, float(i - 1) / n))
			var q := Muralla.en(muro, u)
			for y: float in [nivel + 1.0, nivel + 66.0, arriba]:
				vertices.append(Vector3(q.x, y, q.y))
			if i == 0:
				continue
			var b := vertices.size() - 3
			var a := b - 3
			if i > 1 and i < n + 2:
				indices.append_array([a, b, a + 1, b, b + 1, a + 1])
			indices.append_array([a + 1, b + 1, a + 2, b + 1, b + 2, a + 2])
	var forma := ArrayOccluder3D.new()
	forma.set_arrays(vertices, indices)
	var nodo := OccluderInstance3D.new()
	nodo.name = "Oclusor_%d" % muro
	nodo.occluder = forma
	add_child(nodo)
