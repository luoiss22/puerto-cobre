extends Node3D

## Dibuja los distritos (ver scripts/ciudad.gd). La ciudad se parte en cuadros de 256 m que siempre están en
## su versión de lejos; al acercarse, cada uno se cambia por cuatro de 128 m y luego por cuatro de 64 m con
## todo el detalle y sus choques. Las mallas se juntan en otros hilos y entra una por cuadro.

const Obra := preload("res://scripts/ciudad_obra.gd")
const Horneado := preload("res://scripts/horneado.gd")
const LADO := Obra.CELDA
## Distancia a la que un cuadro se parte en cuatro, y a la que se vuelve a juntar: [medio, lejos]
const PARTE := [0.0, 135.0, 430.0]
const JUNTA := [0.0, 175.0, 500.0]
const A_LA_VEZ := 3
const CADA := 0.12

class Cuadro:
	var nivel := 0
	var celda := Vector2i.ZERO
	var hijos: Array[Cuadro] = []
	## [obra, lugar en puestas]
	var piezas: Array[Vector2i] = []
	var celdas: Array[Vector2i] = []
	var nodo: MeshInstance3D
	var partido := false
	var pedido := false

var obras: Array = []
var raices: Array[Cuadro] = []
var _material: ShaderMaterial
var _reloj := 0.0
var _haciendo: Array[Array] = []
var _formas := {}
var _de_noche := false


func build() -> void:
	_material = ShaderMaterial.new()
	_material.shader = preload("res://shaders/ciudad.gdshader")
	_material.set_shader_parameter("capas", _capas())
	Obra.limpia()
	for id in Ciudad.ids():
		var obra: Obra = (load(Ciudad.CARPETA + id + ".gd") as Script).new()
		obra.id = id
		obra.trazo = Ciudad.trazo(id)
		obra.rng.seed = hash(id)
		if obra.trazo == null or not obra.cargar():
			continue
		obras.append(obra)
	var firma := _firma()
	var guardado := Horneado.leer("acomodo_ciudad")
	var sirve: bool = guardado.size() == obras.size() + 1 and guardado[0] == firma
	var guarda := [firma]
	for i in obras.size():
		var obra: Obra = obras[i]
		var t := Time.get_ticks_msec()
		if sirve:
			obra.recupera(guardado[i + 1])
		else:
			obra.armar()
			obra.despeja()
			obra.paseos()
			guarda.append(obra.resumen())
		apaga(obra.kits.commit(self, 150.0, 260.0))
		var usados := {}
		for item in obra.puestas:
			usados[item[0]] = true
		print("CIUDAD %s: %d piezas de %d modelos en %d ms; no cupieron %s" % [obra.id, obra.puestas.size(), usados.size(), Time.get_ticks_msec() - t, obra.rechazos])
	if not sirve:
		Horneado.guardar("acomodo_ciudad", guarda)
	_repartir()
	_lejos()
	for obra: Obra in obras:
		var sitio := Node3D.new()
		sitio.name = "Distrito_" + obra.id
		add_child(sitio)
		obra.vivir(sitio)


## Cambia cuando cambia cualquier cosa que mueva las casas de lugar; el terreno ya va en el sello de Horneado
func _firma() -> String:
	var texto := Ciudad.solo
	var rutas := ["res://scripts/ciudad_obra.gd", "res://scripts/distritos/base_trazo.gd", "res://scripts/kit_batch.gd", "res://assets/city/kits/kits.res"]
	for id in Ciudad.ids():
		rutas.append(Ciudad.CARPETA + id + ".gd")
		rutas.append("res://assets/ciudad/%s.bin" % id)
	for ruta: String in rutas:
		texto += FileAccess.get_md5(ruta)
	return texto


## Gente que camina por las banquetas y plazas de los distritos. Lejos se congela (isla_mundo.gd)
func poblar(mundo: Node) -> int:
	var n := 0
	for obra: Obra in obras:
		for linea: PackedVector2Array in obra.paseantes:
			for k in (2 if Obra.largo(linea) > 70.0 else 1):
				var ruta := PackedVector3Array()
				for q in linea:
					ruta.append(Vector3(q.x, obra.suelo(q) + 0.06, q.y))
				for i in range(linea.size() - 2, 0, -1):
					ruta.append(ruta[i])
				var persona := Pedestrian.new()
				persona.route = ruta
				persona.raised_walkway = true
				persona.start_segment = (k * linea.size() + n) % ruta.size()
				persona.outfit = n * 7 + k
				mundo.add_child(persona)
				n += 1
	return n


static var _apagadas := {}


## Los árboles del juego son muy fosforescentes junto a estas fachadas: aquí llevan una copia con las hojas
## menos vivas. No cambia los del resto del juego
static func apaga(lotes: Array[GeometryInstance3D]) -> void:
	for lote in lotes:
		var lista := (lote as MultiMeshInstance3D).multimesh
		if lote.material_override != null:
			continue
		if not _apagadas.has(lista.mesh):
			var malla := lista.mesh.duplicate() as ArrayMesh
			for i in malla.get_surface_count():
				var hojas := malla.surface_get_material(i) as BaseMaterial3D
				if hojas == null or hojas.albedo_texture == null or not hojas.resource_name.contains("leaves"):
					continue
				var imagen := hojas.albedo_texture.get_image()
				if imagen.is_compressed():
					imagen.decompress()
				imagen.clear_mipmaps()
				imagen.adjust_bcs(0.9, 1.0, 0.5)
				imagen.generate_mipmaps()
				hojas = hojas.duplicate()
				hojas.albedo_texture = ImageTexture.create_from_image(imagen)
				malla.surface_set_material(i, hojas)
			_apagadas[lista.mesh] = malla
		lista.mesh = _apagadas[lista.mesh]


func _capas() -> Texture2DArray:
	var imagenes: Array[Image] = []
	for capa: String in Obra.CAPAS:
		var imagen := (load("res://assets/ciudad/capas/%s.png" % capa) as Texture2D).get_image()
		if imagen.is_compressed():
			imagen.decompress()
		imagen.convert(Image.FORMAT_L8)
		imagen.generate_mipmaps()
		imagenes.append(imagen)
	var textura := Texture2DArray.new()
	textura.create_from_images(imagenes)
	return textura


# --- Reparto en cuadros ---------------------------------------------------------------------

func _repartir() -> void:
	var chicos := {}
	var toma := func(k: Vector2i) -> Cuadro:
		if not chicos.has(k):
			var c := Cuadro.new()
			c.celda = k
			chicos[k] = c
		return chicos[k]
	for i in obras.size():
		var obra: Obra = obras[i]
		for j in obra.puestas.size():
			var o: Vector3 = (obra.puestas[j][1] as Transform3D).origin
			(toma.call(Vector2i(floori(o.x / LADO), floori(o.z / LADO))) as Cuadro).piezas.append(Vector2i(i, j))
		for k: Vector2i in obra.sueltas:
			toma.call(k)
	for k: Vector2i in chicos:
		(chicos[k] as Cuadro).celdas = [k]
	var niveles: Array[Dictionary] = [chicos]
	for nivel in [1, 2]:
		var grandes := {}
		for k: Vector2i in niveles[-1]:
			var hijo: Cuadro = niveles[-1][k]
			var padre := Vector2i(floori(k.x / 2.0), floori(k.y / 2.0))
			if not grandes.has(padre):
				var c := Cuadro.new()
				c.nivel = nivel
				c.celda = padre
				grandes[padre] = c
			var grande: Cuadro = grandes[padre]
			grande.hijos.append(hijo)
			grande.piezas.append_array(hijo.piezas)
			grande.celdas.append_array(hijo.celdas)
		niveles.append(grandes)
	for c: Cuadro in niveles[-1].values():
		raices.append(c)


## Junta todo lo de un cuadro en unos solos arreglos. Corre en otro hilo: aquí no se crean nodos
func _juntar(c: Cuadro) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c0 := PackedByteArray()
	var c1 := PackedByteArray()
	var c2 := PackedByteArray()
	for item in c.piezas:
		var obra: Obra = obras[item.x]
		var puesta: Array = obra.puestas[item.y]
		var partes: Array = obra.modelos[puesta[0]]["niveles"][c.nivel]
		var t: Transform3D = puesta[1]
		var tinte: Color = puesta[2]
		v.append_array(t * (partes[0] as PackedVector3Array))
		n.append_array(Transform3D(t.basis.orthonormalized(), Vector3.ZERO) * (partes[1] as PackedVector3Array))
		uv.append_array(partes[2])
		c0.append_array(partes[3])
		c1.append_array(partes[4])
		var pinta := PackedInt32Array()
		pinta.resize((partes[0] as PackedVector3Array).size())
		pinta.fill(tinte.r8 | (tinte.g8 << 8) | (tinte.b8 << 16) | ((item.y * 37 % 256) << 24))
		c2.append_array(pinta.to_byte_array())
	for obra: Obra in obras:
		for k in c.celdas:
			if not obra.sueltas.has(k):
				continue
			var suelta: Obra.Suelta = obra.sueltas[k]
			v.append_array(suelta.v)
			n.append_array(suelta.n)
			uv.append_array(suelta.uv)
			c0.append_array(suelta.c0.to_byte_array())
			c1.append_array(suelta.c1.to_byte_array())
			var pinta := PackedByteArray()
			pinta.resize(suelta.v.size() * 4)
			pinta.fill(255)
			c2.append_array(pinta)
	if v.is_empty():
		return []
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_CUSTOM0] = c0
	arrays[Mesh.ARRAY_CUSTOM1] = c1
	arrays[Mesh.ARRAY_CUSTOM2] = c2
	return arrays


func _nodo(c: Cuadro, arrays: Array) -> MeshInstance3D:
	var pieza := MeshInstance3D.new()
	pieza.name = "Cuadro_%d_%d_%d" % [c.nivel, c.celda.x, c.celda.y]
	if not arrays.is_empty():
		var malla := ArrayMesh.new()
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		pieza.mesh = malla
	pieza.material_override = _material
	pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if c.nivel == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return pieza


func _lejos() -> void:
	var hechos := []
	hechos.resize(raices.size())
	var turno := Mutex.new()
	var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var arrays := _juntar(raices[i])
		turno.lock()
		hechos[i] = arrays
		turno.unlock(), raices.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	for i in raices.size():
		raices[i].nodo = _nodo(raices[i], hechos[i])
		add_child(raices[i].nodo)


# --- Carga por cercanía ---------------------------------------------------------------------

func _process(delta: float) -> void:
	_recoger()
	_reloj -= delta
	if _reloj > 0.0:
		return
	_reloj = CADA
	var camara := get_viewport().get_camera_3d()
	if camara == null:
		return
	var pedidos: Array[Array] = []
	# Desde las otras islas la muralla tapa todo lo de adentro. En helicóptero sí se ve
	var ojo := camara.global_position
	var tapada := Muralla.activa() and ojo.y < 250.0 and Vector2(ojo.x, ojo.z).distance_to(GranPlata.CENTRO) > 2500.0
	for c in raices:
		_revisa(c, ojo, pedidos)
		if tapada and _de_adentro(c):
			c.nodo.visible = false
	if pedidos.is_empty():
		return
	pedidos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for pedido in pedidos:
		if _haciendo.size() >= A_LA_VEZ:
			return
		var c: Cuadro = pedido[1]
		c.pedido = true
		var caja := []
		_haciendo.append([WorkerThreadPool.add_task(func() -> void: caja.append(_juntar(c))), c, caja])


static func _lejania(c: Cuadro, ojo: Vector3) -> float:
	var lado := LADO * (1 << c.nivel)
	var a := Vector2(c.celda) * lado
	var p := Vector2(ojo.x, ojo.z)
	var d := p.distance_to(p.clamp(a, a + Vector2.ONE * lado))
	var alto := maxf(0.0, ojo.y - CityGrid.ground_y(a.x + lado * 0.5, a.y + lado * 0.5) - 20.0)
	return sqrt(d * d + alto * alto)


func _de_adentro(c: Cuadro) -> bool:
	var lado := LADO * (1 << c.nivel)
	for k in 4:
		if GranPlata.del_muro(0, (Vector2(c.celda) + Vector2(k % 2, k / 2)) * lado) > -20.0:
			return false
	return true


func _revisa(c: Cuadro, ojo: Vector3, pedidos: Array[Array]) -> void:
	if c.nivel == 0:
		c.nodo.visible = true
		return
	var d := _lejania(c, ojo)
	if d < float(JUNTA[c.nivel] if c.partido else PARTE[c.nivel]):
		var listos := true
		for hijo in c.hijos:
			if hijo.nodo == null:
				listos = false
				if not hijo.pedido:
					pedidos.append([_lejania(hijo, ojo) + 200.0 * hijo.nivel, hijo])
		if listos:
			c.partido = true
			c.nodo.visible = false
			for hijo in c.hijos:
				_revisa(hijo, ojo, pedidos)
			return
	c.nodo.visible = true
	if c.partido:
		c.partido = false
		for hijo in c.hijos:
			_suelta(hijo)


func _suelta(c: Cuadro) -> void:
	if c.partido:
		c.partido = false
		for hijo in c.hijos:
			_suelta(hijo)
	if c.nodo != null:
		c.nodo.queue_free()
		c.nodo = null


## Pone en su lugar un cuadro ya armado por vez, para que no se sienta el tirón
func _recoger() -> void:
	for i in _haciendo.size():
		var item := _haciendo[i]
		if not WorkerThreadPool.is_task_completed(item[0]):
			continue
		WorkerThreadPool.wait_for_task_completion(item[0])
		_haciendo.remove_at(i)
		var c: Cuadro = item[1]
		c.pedido = false
		c.nodo = _nodo(c, item[2][0])
		c.nodo.visible = false
		if c.nivel == 0:
			_choques(c)
		add_child(c.nodo)
		return


func _exit_tree() -> void:
	for item in _haciendo:
		WorkerThreadPool.wait_for_task_completion(item[0])
	_haciendo.clear()


func _choques(c: Cuadro) -> void:
	var cuerpo := StaticBody3D.new()
	for item in c.piezas:
		var obra: Obra = obras[item.x]
		var puesta: Array = obra.puestas[item.y]
		var m: Dictionary = obra.modelos[puesta[0]]
		var t: Transform3D = puesta[1]
		if m["choque"] is String and m["choque"] == "malla":
			var forma := ConcavePolygonShape3D.new()
			forma.backface_collision = true
			# De la forma completa: en la de lejos los arcos van pintados y quedarían tapados
			forma.set_faces(t * (m["niveles"][0][0] as PackedVector3Array))
			_forma(cuerpo, forma, Transform3D.IDENTITY)
		elif m["choque"] is Array:
			var e := t.basis.get_scale().x
			for caja: Array in m["choque"]:
				var tam := (Vector3(caja[1] - caja[0], caja[5] - caja[4], caja[3] - caja[2]) * e).max(Vector3.ONE * 0.05).snapped(Vector3.ONE * 0.05)
				if not _formas.has(tam):
					var forma := BoxShape3D.new()
					forma.size = tam
					_formas[tam] = forma
				var centro := Vector3(caja[0] + caja[1], caja[4] + caja[5], caja[2] + caja[3]) * 0.5
				_forma(cuerpo, _formas[tam], Transform3D(t.basis.orthonormalized(), t * centro))
	for obra: Obra in obras:
		for k in c.celdas:
			if obra.sueltas.has(k) and not (obra.sueltas[k] as Obra.Suelta).solido.is_empty():
				var forma := ConcavePolygonShape3D.new()
				forma.backface_collision = true
				forma.set_faces((obra.sueltas[k] as Obra.Suelta).solido)
				_forma(cuerpo, forma, Transform3D.IDENTITY)
	c.nodo.add_child(cuerpo)


static func _forma(cuerpo: StaticBody3D, forma: Shape3D, t: Transform3D) -> void:
	var choque := CollisionShape3D.new()
	choque.shape = forma
	choque.transform = t
	cuerpo.add_child(choque)


## True cuando ya no falta cargar nada alrededor de la cámara
func quieta() -> bool:
	if not _haciendo.is_empty():
		return false
	var camara := get_viewport().get_camera_3d()
	var pedidos: Array[Array] = []
	if camara != null:
		for c in raices:
			_revisa(c, camara.global_position, pedidos)
	return pedidos.is_empty()
