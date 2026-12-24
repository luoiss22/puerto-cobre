extends RefCounted

## Plantas del monte hechas por código: nopal, órgano y pasto alto. Se siembran por manchones, con un
## MultiMesh por tipo y manchón, y se apagan de lejos.

const LEJOS := 150.0

static var _mallas := {}


static func malla(tipo: String) -> Mesh:
	if not _mallas.has(tipo):
		match tipo:
			"nopal":
				_mallas[tipo] = _nopal(7, Color("6f9455"))
			"nopal_tuna":
				_mallas[tipo] = _nopal(23, Color("5f8a5c"), true)
			"organo":
				_mallas[tipo] = _organo()
			"agave":
				_mallas[tipo] = load("res://scripts/campo_valle.gd")._malla_agave()
			"pasto":
				_mallas[tipo] = _pasto()
			_:
				# "mata_" y su color: redonda, de un metro de radio
				var t := preload("res://scripts/brasa_taller.gd").new()
				t.mata(Vector3.ZERO, 1.0, 1.0, Color(tipo.trim_prefix("mata_")))
				_mallas[tipo] = t.commit()
	return _mallas[tipo]


static func sembrar(parent: Node3D, tipo: String, list: Array[Transform3D], lejos := LEJOS) -> void:
	if list.is_empty():
		return
	var centro := Vector3.ZERO
	for item in list:
		centro += item.origin
	centro /= list.size()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = malla(tipo)
	multi.instance_count = list.size()
	for i in list.size():
		var item := list[i]
		item.origin -= centro
		multi.set_instance_transform(i, item)
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.position = centro
	node.visibility_range_end = lejos
	node.set_meta("movil", true)
	parent.add_child(node)


static func _material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.8
	return mat


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, color: Color) -> void:
	for v: Vector3 in [a, b, c]:
		st.set_normal(n)
		st.set_color(color)
		st.add_vertex(v)


## Penca: óvalo grueso de ocho lados, parado sobre `pie`
static func _penca(st: SurfaceTool, base: Transform3D, ancho: float, alto: float, color: Color) -> void:
	var orilla: Array[Vector3] = []
	for k in 8:
		var a := TAU * k / 8.0
		orilla.append(base * Vector3(sin(a) * ancho * (0.82 + 0.18 * -cos(a)), alto * 0.5 - cos(a) * alto * 0.5, 0.0))
	for s: float in [-1.0, 1.0]:
		var centro := base * Vector3(0, alto * 0.55, s * 0.055)
		var n := (base.basis * Vector3(0, 0.25, s)).normalized()
		for k in 8:
			_tri(st, orilla[k], orilla[(k + 1) % 8], centro, n, color * (1.0 if s > 0.0 else 0.88))


static func _nopal(semilla: int, color: Color, tunas := false) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tallo in 4:
		var a := tallo * 1.7 + rng.randf_range(-0.3, 0.3)
		var base := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, rng.randf_range(-0.3, 0.3)), Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.1, 0.45))
		_rama(st, rng, base, 3, color, tunas)
	st.set_material(_material())
	return st.commit()


static func _rama(st: SurfaceTool, rng: RandomNumberGenerator, base: Transform3D, quedan: int, color: Color, tunas: bool) -> void:
	var alto := 0.36 + 0.1 * quedan + rng.randf_range(-0.05, 0.08)
	var ancho := alto * 0.36
	_penca(st, base, ancho, alto, color.darkened(0.06 * quedan))
	if quedan == 0:
		if tunas:
			for k in 3:
				_penca(st, base.translated_local(Vector3((k - 1) * ancho * 0.7, alto * (0.94 if k == 1 else 0.82), 0)), 0.04, 0.12, Color("b8344a"))
		return
	for k in 2:
		if quedan < 3 and rng.randf() < 0.18:
			continue
		var lado := -1.0 if k == 0 else 1.0
		var giro := Basis(Vector3.BACK, -lado * rng.randf_range(0.25, 0.7)) * Basis(Vector3.UP, rng.randf_range(-0.9, 0.9))
		_rama(st, rng, base * Transform3D(giro, Vector3(lado * ancho * 0.45, alto * 0.9, 0)), quedan - 1, color, tunas)


static func _organo() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tallo in 7:
		var a := tallo * 2.4
		var c := Vector3(cos(a), 0, sin(a)) * (0.16 + 0.08 * tallo)
		var alto := 3.6 - 0.32 * tallo + 0.4 * sin(tallo * 3.0)
		for k in 6:
			var p := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0))
			var q := Vector3(cos(TAU * (k + 1) / 6.0), 0, sin(TAU * (k + 1) / 6.0))
			var n := (p + q).normalized()
			var color := Color("56774f") * (0.85 if k % 2 else 1.05)
			var arriba := Vector3.UP * alto
			_tri(st, c + p * 0.13, c + q * 0.13, c + q * 0.13 + arriba, n, color)
			_tri(st, c + p * 0.13, c + q * 0.13 + arriba, c + p * 0.13 + arriba, n, color)
			_tri(st, c + p * 0.13 + arriba, c + q * 0.13 + arriba, c + arriba + Vector3.UP * 0.14, (n + Vector3.UP).normalized(), color)
	st.set_material(_material())
	return st.commit()


static func _pasto() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 26:
		var a := k * 2.4
		var lado := Vector3(cos(a), 0, sin(a))
		var pie := lado * (0.05 + 0.012 * k)
		var cruz := Vector3(-lado.z, 0, lado.x) * 0.028
		var alto := 0.75 + 0.35 * sin(k * 1.9)
		var punta := pie + lado * 0.34 + Vector3.UP * alto
		_tri(st, pie - cruz, pie + cruz, punta, (lado * 0.4 + Vector3.UP).normalized(), Color("b3a566").lerp(Color("8f9a55"), fposmod(k * 0.37, 1.0)))
	st.set_material(_material())
	return st.commit()
