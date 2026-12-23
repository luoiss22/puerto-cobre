extends RefCounted

## Un MultiMesh por modelo y manzana para las casas pequeñas del ensanche.
## La caja común en los tres niveles evita saltos de visibilidad en un cambio de detalle.
static func agrupar(mundo: Node3D, lejanos: Array[GeometryInstance3D]) -> void:
	var grupos := {}
	for nodo in mundo.get_children():
		if not nodo.has_meta("solar"):
			continue
		var p: Vector3 = nodo.position
		var lado := 66.0 if String(nodo.get_meta("solar")).begins_with("palapa") else 48.0
		var zona := Vector2i(floori(p.x / lado), floori(p.z / lado))
		var clave := [nodo.get_meta("solar"), zona]
		if String(clave[0]).begins_with("pc_") and p.z > 315.0 and p.x < -665.0:
			clave = ["posadas", nodo.visibility_range_begin]
		if not grupos.has(clave):
			grupos[clave] = []
		grupos[clave].append(nodo)
	for clave: Array in grupos:
		var grupo: Array = grupos[clave]
		if grupo.size() < 2:
			continue
		var primero: MultiMeshInstance3D = grupo[0]
		var origen := Transform3D(Basis.IDENTITY, primero.position)
		var inv := origen.affine_inverse()
		if clave[0] == "posadas":
			_portales(grupo, inv, origen, lejanos)
			continue
		var conjunto := MultiMesh.new()
		conjunto.transform_format = MultiMesh.TRANSFORM_3D
		conjunto.use_colors = true
		conjunto.use_custom_data = true
		conjunto.mesh = primero.multimesh.mesh
		conjunto.instance_count = grupo.size()
		var limites := AABB()
		var modelo := String(primero.get_meta("solar")).trim_suffix("_lejos").trim_suffix("_fondo")
		var completa := Colonial.malla(modelo).get_aabb().grow(0.12)
		for i in grupo.size():
			var pieza: MultiMeshInstance3D = grupo[i]
			var local := inv * pieza.transform
			conjunto.set_instance_transform(i, local)
			conjunto.set_instance_color(i, Color.WHITE)
			conjunto.set_instance_custom_data(i, pieza.multimesh.get_instance_custom_data(0))
			var caja := local * completa
			limites = caja if i == 0 else limites.merge(caja)
			if i > 0:
				if pieza.has_meta("lejano"):
					lejanos.erase(pieza)
				pieza.free()
		primero.multimesh = conjunto
		primero.transform = origen
		primero.custom_aabb = limites


## Una sola hilera de comercios con el mismo encalado. Se conserva la forma,
## la orientación de cada paño, sus UV en metros y la colisión individual.
static func _portales(grupo: Array, inv: Transform3D, origen: Transform3D, lejanos: Array[GeometryInstance3D]) -> void:
	var st := SurfaceTool.new()
	var limites := AABB()
	for i in grupo.size():
		var pieza: MultiMeshInstance3D = grupo[i]
		var local := inv * pieza.transform
		st.append_from(pieza.multimesh.mesh, 0, local)
		var modelo := String(pieza.get_meta("solar")).trim_suffix("_lejos").trim_suffix("_fondo")
		var caja := local * Colonial.malla(modelo).get_aabb().grow(0.15)
		limites = caja if i == 0 else limites.merge(caja)
		if i > 0:
			if pieza.has_meta("lejano"):
				lejanos.erase(pieza)
			pieza.free()
	var primero: MultiMeshInstance3D = grupo[0]
	primero.multimesh.mesh = st.commit()
	primero.transform = origen
	primero.custom_aabb = limites
