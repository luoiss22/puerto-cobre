class_name IslaTaller
extends RefCounted

## Arma por código los edificios propios de Isla Plata con texturas CC0 de ambientCG
## (assets/isla/superficies): casas de tablas pintadas de Las Terrazas, hoteles de aplanado
## de Playa Bruma, naves de lámina de Los Almacenes y torres con fachada fotográfica del
## distrito. Cada edificio sale distinto: el modelo se arma con su propia semilla y con el
## relieve de su lote, así los cimientos, escalinatas y porches bajan hasta el suelo.
##
## Ejes locales: el frente mira a +Z en z = 0, el fondo queda en z = -fondo y el piso de la
## planta baja está en y = 0. `suelo` recibe (x, z) locales y devuelve la altura local del
## terreno en ese punto.

const SUP := "res://assets/isla/superficies/"
const EDI := "res://assets/isla/edificios/"

## Metros que cubre una repetición de cada textura
const TILE := {
	"tablas": 2.4, "tablas_viejas": 2.6, "tejamanil": 2.2, "pizarra": 2.6, "pizarra_escama": 2.2,
	"teja_negra": 2.8, "lamina_clara": 3.2, "lamina_galvanizada": 3.2, "lamina_oxidada": 3.2,
	"aplanado": 3.0, "piedra": 2.4, "sillar": 4.5, "ladrillo": 2.2, "pintura": 2.0, "metal": 2.0, "concreto": 3.0,
}
## Ancho y alto en metros que cubre cada fachada fotográfica
const FACHADAS := {
	"fachada_001": Vector2(22, 26), "fachada_006": Vector2(21, 23), "fachada_018A": Vector2(19, 22),
	"fachada_019A": Vector2(18, 17), "fachada_020A": Vector2(17, 17), "fachada_021A": Vector2(26, 30),
	"fachada_022A": Vector2(24, 28), "fachada_024A": Vector2(30, 38),
}
## Colores de casas de tablas: rojo, mostaza, azul, verde, morado, naranja, turquesa, rosa,
## además de un gris y un crema para que no todo grite
const CASAS := [Color("b8322c"), Color("e0a526"), Color("2f5d9c"), Color("3f7f4a"), Color("6b4a8a"),
	Color("dc6b2a"), Color("2a8a8a"), Color("d77a9a"), Color("8a9298"), Color("efe2bf"), Color("1f3b5a"),
	Color("9a2f4f"), Color("7fae5a"), Color("4fa3c7")]
const MOLDURAS := [Color("f4f1ea"), Color("f4f1ea"), Color("f4f1ea"), Color("e9dfc8"), Color("2b2f2c"), Color("3d4a3a")]
const PUERTAS := [Color("1d2b44"), Color("6a1f1f"), Color("2c4a2f"), Color("101214"), Color("c8a04a"), Color("f4f1ea")]

static var _materials := {}

var tools := {}
var order: Array[String] = []
var rng := RandomNumberGenerator.new()


static func material(name: String) -> StandardMaterial3D:
	if _materials.has(name):
		return _materials[name]
	var m := StandardMaterial3D.new()
	m.resource_name = "isla_" + name
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.85
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var files := {
		"tablas": "tablas_blancas", "tablas_viejas": "tablas_viejas", "tejamanil": "tejamanil",
		"pizarra": "pizarra", "pizarra_escama": "pizarra_escama", "teja_negra": "teja_negra",
		"lamina_clara": "lamina_clara", "lamina_galvanizada": "lamina_galvanizada", "lamina_oxidada": "lamina_oxidada",
		"aplanado": "aplanado_blanco",
	}
	if files.has(name):
		m.albedo_texture = load(SUP + files[name] + "_diff.jpg")
		m.normal_enabled = true
		m.normal_texture = load(SUP + files[name] + "_nor.jpg")
		m.normal_scale = 0.8
	elif name.begins_with("fachada"):
		m.albedo_texture = load(SUP + name + "_diff.jpg")
		m.roughness = 0.35
		m.metallic = 0.25
	elif name == "piedra" or name == "sillar":
		var file := "mamposteria" if name == "piedra" else "sillares"
		m.albedo_texture = load(SUP + file + "_diff.jpg")
		m.normal_enabled = true
		m.normal_texture = load(SUP + file + "_nor.jpg")
		# Los sillares son grises y oscuros: se aclaran para que el tinte mande
		if name == "sillar":
			m.albedo_color = Color(1.2, 1.2, 1.2)
	elif name == "ladrillo":
		m.albedo_texture = load(EDI + "T_RedBrick_BaseColor.png")
		m.normal_enabled = true
		m.normal_texture = load(EDI + "T_RedBrick_Normal.png")
	elif name == "concreto":
		m.albedo_texture = load(EDI + "T_Concrete_BaseColor.png")
	elif name.begins_with("vidrio"):
		var interiors := {"vidrio_a": "T_lit_interior_1", "vidrio_b": "T_lit_interior_2", "vidrio_c": "T_dark_interior"}
		m.albedo_texture = load(EDI + interiors[name] + ".png")
		m.roughness = 0.12
		m.metallic = 0.3
		m.vertex_color_use_as_albedo = false
		m.albedo_color = Color(0.72, 0.74, 0.76)
	elif name == "metal":
		m.roughness = 0.45
		m.metallic = 0.6
	_materials[name] = m
	return m


func _st(m: String) -> SurfaceTool:
	if not tools.has(m):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[m] = st
		order.append(m)
	return tools[m]


func _tile(m: String) -> Vector2:
	if FACHADAS.has(m):
		return FACHADAS[m]
	var t: float = TILE.get(m, 2.0)
	return Vector2(t, t)


## Polígono plano convexo con la cara hacia `normal`. La textura corre horizontal en u y
## sube por la superficie en v, con su origen en `origin` (para alinear fachadas y pisos).
func face(m: String, pts: Array, color: Color, normal: Vector3, origin := Vector3.ZERO, uv_box := false) -> void:
	if pts.size() < 3:
		return
	var n := normal.normalized()
	var u_axis := Vector3.RIGHT
	var v_axis := Vector3.FORWARD
	if absf(n.y) < 0.95:
		u_axis = Vector3.UP.cross(n).normalized()
		v_axis = n.cross(u_axis).normalized()
	var tile := _tile(m)
	var st := _st(m)
	var a: Vector3 = pts[0]
	var flip: bool = (pts[2] - a).cross(pts[1] - a).dot(n) < 0.0
	# Los vidrios llevan la imagen del cuarto completa en cada ventana
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	if uv_box:
		for p: Vector3 in pts:
			var q := Vector2(p.dot(u_axis), p.dot(v_axis))
			lo = lo.min(q)
			hi = hi.max(q)
	for i in range(1, pts.size() - 1):
		var tri: Array = [a, pts[i], pts[i + 1]] if not flip else [a, pts[i + 1], pts[i]]
		for p: Vector3 in tri:
			st.set_color(color)
			st.set_normal(n)
			if uv_box:
				var q := Vector2(p.dot(u_axis), p.dot(v_axis))
				st.set_uv(Vector2((q.x - lo.x) / maxf(hi.x - lo.x, 0.01), 1.0 - (q.y - lo.y) / maxf(hi.y - lo.y, 0.01)))
			else:
				var r := p - origin
				st.set_uv(Vector2(r.dot(u_axis) / tile.x, -r.dot(v_axis) / tile.y))
			st.add_vertex(p)


## Caja orientada: `center` y `size` en el sistema de `basis`
func box(m: String, center: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY, skip_bottom := true) -> void:
	var h := size * 0.5
	var c: Array[Vector3] = []
	for k in 8:
		var s := Vector3(-1 if k & 1 == 0 else 1, -1 if k & 2 == 0 else 1, -1 if k & 4 == 0 else 1)
		c.append(center + basis * (h * s))
	var x := basis.x
	var y := basis.y
	var z := basis.z
	face(m, [c[1], c[3], c[7], c[5]], color, x)
	face(m, [c[0], c[4], c[6], c[2]], color, -x)
	face(m, [c[2], c[6], c[7], c[3]], color, y)
	if not skip_bottom:
		face(m, [c[0], c[1], c[5], c[4]], color, -y)
	face(m, [c[4], c[5], c[7], c[6]], color, z)
	face(m, [c[0], c[2], c[3], c[1]], color, -z)


## Muro vertical entre a y b (en planta), de y0 a y1, con la cara hacia `out`
func wall(m: String, a: Vector3, b: Vector3, y0: float, y1: float, color: Color, out: Vector3, origin := Vector3.ZERO) -> void:
	face(m, [Vector3(a.x, y0, a.z), Vector3(b.x, y0, b.z), Vector3(b.x, y1, b.z), Vector3(a.x, y1, a.z)], color, out, origin)


## Muro cuyo pie sigue el terreno: baja hasta `suelo` en cada tramo de 1.5 m
func footing(m: String, a: Vector3, b: Vector3, top: float, color: Color, out: Vector3, suelo: Callable) -> void:
	var length := a.distance_to(b)
	var steps := maxi(1, ceili(length / 1.5))
	for i in steps:
		var p := a.lerp(b, float(i) / steps)
		var q := a.lerp(b, float(i + 1) / steps)
		var low := minf(float(suelo.call(p.x, p.z)), float(suelo.call(q.x, q.z))) - 0.5
		low = minf(low, top - 0.3)
		face(m, [Vector3(p.x, low, p.z), Vector3(q.x, low, q.z), Vector3(q.x, top, q.z), Vector3(p.x, top, p.z)], color, out)


## Ventana con marco, vidrio, repisa y dintel sobre un muro que mira a `out`.
## `at` es el centro del vano en el plano del muro.
func window(at: Vector3, along: Vector3, out: Vector3, w: float, h: float, trim: Color, glass: String, shutters := Color(0, 0, 0, 0), mullions := 1) -> void:
	var basis := Basis(along, Vector3.UP, out)
	face(glass, [at + along * (-w * 0.5) + Vector3.UP * (-h * 0.5) + out * 0.03,
		at + along * (w * 0.5) + Vector3.UP * (-h * 0.5) + out * 0.03,
		at + along * (w * 0.5) + Vector3.UP * (h * 0.5) + out * 0.03,
		at + along * (-w * 0.5) + Vector3.UP * (h * 0.5) + out * 0.03], Color.WHITE, out, Vector3.ZERO, true)
	var t := 0.11
	box("pintura", at + basis * Vector3(-w * 0.5 - t * 0.5, 0, 0.06), Vector3(t, h + t * 2.0, 0.12), trim, basis)
	box("pintura", at + basis * Vector3(w * 0.5 + t * 0.5, 0, 0.06), Vector3(t, h + t * 2.0, 0.12), trim, basis)
	box("pintura", at + basis * Vector3(0, h * 0.5 + t * 0.5 + 0.06, 0.09), Vector3(w + t * 4.0, t + 0.12, 0.18), trim, basis)
	box("pintura", at + basis * Vector3(0, -h * 0.5 - t * 0.5, 0.1), Vector3(w + t * 3.0, t, 0.2), trim, basis)
	# Peinazo y parteluz: ventana de guillotina
	box("pintura", at + basis * Vector3(0, 0, 0.05), Vector3(w, 0.06, 0.06), trim, basis)
	for k in range(1, mullions):
		box("pintura", at + basis * Vector3(-w * 0.5 + w * k / mullions, 0, 0.05), Vector3(0.05, h, 0.05), trim, basis)
	if shutters.a > 0.0:
		for side: float in [-1.0, 1.0]:
			box("pintura", at + basis * Vector3(side * (w * 0.5 + t + w * 0.25), 0, 0.05), Vector3(w * 0.45, h + 0.1, 0.05), shutters, basis)


## Malla final con las superficies en orden y tangentes para los mapas de normales
func commit(lods := false) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for m in order:
		var st: SurfaceTool = tools[m]
		st.index()
		if not m.begins_with("pintura") and not m.begins_with("metal"):
			st.generate_tangents()
		st.commit(mesh)
		# Algunas superficies registradas traen shader propio
		mesh.surface_set_material(mesh.get_surface_count() - 1, _materials[m] if _materials.has(m) else material(m))
	if lods:
		return IslaFachadas.with_lods(mesh)
	return mesh


# --- Casas de tablas ----------------------------------------------------------------------

## Casa de Las Terrazas: tablas pintadas, techo de pizarra o lámina, ventanas de guillotina
## con marco blanco y escalinata o porche hasta la banqueta. Devuelve [malla, ancho, fondo].
static func casa(seed_value: int, w: float, d: float, suelo: Callable) -> ArrayMesh:
	var t := IslaTaller.new()
	t.rng.seed = seed_value
	t._casa(w, d, suelo)
	return t.commit()


func _casa(w: float, d: float, suelo: Callable) -> void:
	var floors := 2 if rng.randf() < 0.55 else 3
	if w < 5.6:
		floors = maxi(floors, 3)
	var fh := 2.9
	var top := floors * fh
	var hw := w * 0.5
	var roll := rng.randf()
	var siding := "tablas"
	if roll < 0.12:
		siding = "tablas_viejas"
	elif roll < 0.22:
		siding = "tejamanil"
	var color: Color = CASAS[rng.randi() % CASAS.size()]
	if siding != "tablas":
		color = Color(1, 1, 1).lerp(color, 0.15)
	var trim: Color = MOLDURAS[rng.randi() % MOLDURAS.size()]
	if trim.v < 0.5 and color.v < 0.45:
		trim = MOLDURAS[0]
	var door_color: Color = PUERTAS[rng.randi() % PUERTAS.size()]
	var glass: String = ["vidrio_a", "vidrio_b", "vidrio_c", "vidrio_c"][rng.randi() % 4]
	var shutters := Color(0, 0, 0, 0)
	if rng.randf() < 0.3:
		shutters = door_color if door_color.v < 0.6 else Color("2c3e2f")
	var roof_kind: String = ["dos_aguas", "dos_aguas", "frontal", "frontal", "mansarda", "plano", "saltbox"][rng.randi() % 7]
	if floors == 3 and roof_kind == "mansarda":
		roof_kind = "plano"
	var roof_mat: String = ["pizarra", "pizarra", "pizarra_escama", "teja_negra", "lamina_galvanizada", "lamina_clara"][rng.randi() % 6]
	var roof_color := Color(1, 1, 1)
	if roof_mat == "lamina_clara":
		roof_color = [Color("c94b3c"), Color("3d6b8a"), Color("4c7a4c"), Color(1, 1, 1)][rng.randi() % 4]
	var origin := Vector3(-hw, 0, 0)
	# Cimiento de piedra hasta el terreno en todo el perímetro
	var corners: Array[Vector3] = [Vector3(-hw, 0, 0), Vector3(hw, 0, 0), Vector3(hw, 0, -d), Vector3(-hw, 0, -d)]
	var outs: Array[Vector3] = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]
	var stone := Color(0.72, 0.7, 0.66)
	for i in 4:
		footing("piedra", corners[i] + outs[i] * 0.06, corners[(i + 1) % 4] + outs[i] * 0.06, 0.35, stone, outs[i], suelo)
	# Muros de tablas
	for i in 4:
		wall(siding, corners[i], corners[(i + 1) % 4], 0.3, top, color, outs[i], origin)
	# Esquineros y faja entre pisos
	for c in corners:
		box("pintura", c + Vector3(0, top * 0.5 + 0.15, 0), Vector3(0.22, top - 0.3, 0.22), trim)
	for f in range(1, floors):
		box("pintura", Vector3(0, f * fh, 0.04), Vector3(w + 0.1, 0.16, 0.1), trim)
	box("pintura", Vector3(0, 0.36, 0.05), Vector3(w + 0.12, 0.14, 0.12), trim)
	# Ventanas del frente; la puerta va en un extremo o al centro
	var bays := maxi(2, int(w / 2.0))
	var door_bay := 0 if rng.randf() < 0.6 else bays - 1
	if bays >= 3 and rng.randf() < 0.3:
		door_bay = bays / 2
	var win_w := 0.95 if bays > 2 else 1.05
	var win_h := 1.65
	var bay_window := w >= 5.6 and rng.randf() < 0.45
	var bay_at := bays - 1 if door_bay == 0 else 0
	var porch := rng.randf() < 0.35
	for f in floors:
		for b in bays:
			var x := -hw + (b + 0.5) * w / bays
			var y := f * fh + 1.55
			if f == 0 and b == door_bay:
				continue
			if bay_window and b == bay_at and f < 2:
				continue
			var mull := 2 if (bays == 2 and w > 6.0) else 1
			t_window(Vector3(x, y, 0.0), Vector3.RIGHT, Vector3.BACK, win_w * (1.35 if mull == 2 else 1.0), win_h, trim, glass, shutters, mull)
	# Costados y fondo con menos ventanas
	for f in floors:
		var y := f * fh + 1.55
		var count := maxi(1, int(d / 3.6))
		for k in count:
			var z := -d * (k + 0.5) / count
			if rng.randf() < 0.7:
				t_window(Vector3(hw, y, z), Vector3.FORWARD, Vector3.RIGHT, 0.85, 1.4, trim, glass)
			if rng.randf() < 0.7:
				t_window(Vector3(-hw, y, z), Vector3.BACK, Vector3.LEFT, 0.85, 1.4, trim, glass)
		for b in bays:
			if rng.randf() < 0.6:
				t_window(Vector3(hw - (b + 0.5) * w / bays, y, -d), Vector3.LEFT, Vector3.FORWARD, 0.85, 1.4, trim, glass)
	# Mirador saliente de dos pisos
	if bay_window:
		var bx := -hw + (bay_at + 0.5) * w / bays
		var bw := minf(w / bays + 0.6, 2.8)
		var levels := mini(2, floors)
		var by := 0.6
		var bt := levels * fh - 0.1
		var depth := 0.75
		footing("piedra", Vector3(bx - bw * 0.5, 0, depth), Vector3(bx + bw * 0.5, 0, depth), by, stone, Vector3.BACK, suelo)
		wall(siding, Vector3(bx - bw * 0.5, 0, depth), Vector3(bx + bw * 0.5, 0, depth), by, bt, color, Vector3.BACK, origin)
		wall(siding, Vector3(bx + bw * 0.5, 0, depth), Vector3(bx + bw * 0.5, 0, 0), by, bt, color, Vector3.RIGHT, origin)
		wall(siding, Vector3(bx - bw * 0.5, 0, 0), Vector3(bx - bw * 0.5, 0, depth), by, bt, color, Vector3.LEFT, origin)
		for f in levels:
			var y := f * fh + 1.6
			t_window(Vector3(bx, y, depth), Vector3.RIGHT, Vector3.BACK, bw - 0.7, 1.55, trim, glass, Color(0, 0, 0, 0), 2)
			t_window(Vector3(bx + bw * 0.5, y, depth * 0.5), Vector3.FORWARD, Vector3.RIGHT, 0.4, 1.45, trim, glass)
			t_window(Vector3(bx - bw * 0.5, y, depth * 0.5), Vector3.BACK, Vector3.LEFT, 0.4, 1.45, trim, glass)
		box("pintura", Vector3(bx, bt + 0.12, depth * 0.5), Vector3(bw + 0.3, 0.24, depth + 0.3), trim)
		box(roof_mat, Vector3(bx, bt + 0.32, depth * 0.5), Vector3(bw + 0.1, 0.16, depth + 0.1), roof_color)
	# Puerta, escalinata y porche
	var dx := -hw + (door_bay + 0.5) * w / bays
	_door(Vector3(dx, 0.36, 0), door_color, trim, glass)
	var ground_front := float(suelo.call(dx, 1.2))
	if porch:
		_porch(w, hw, dx, trim, color, roof_mat, roof_color, suelo)
	else:
		_stoop(dx, 0.36, ground_front, trim, stone, suelo)
		# Tejadillo sobre la puerta con ménsulas
		box(roof_mat, Vector3(dx, 2.95, 0.55), Vector3(1.9, 0.12, 1.1), roof_color, Basis(Vector3.RIGHT, 0.25))
		for side: float in [-1.0, 1.0]:
			box("pintura", Vector3(dx + side * 0.8, 2.7, 0.3), Vector3(0.12, 0.45, 0.6), trim)
	# Techo
	match roof_kind:
		"dos_aguas":
			_gable_side(w, d, top, d * rng.randf_range(0.32, 0.42), siding, color, roof_mat, roof_color, trim, glass, 0.5)
		"saltbox":
			_gable_side(w, d, top, d * 0.38, siding, color, roof_mat, roof_color, trim, glass, 0.34)
		"frontal":
			_gable_front(w, d, top, w * rng.randf_range(0.45, 0.6), siding, color, roof_mat, roof_color, trim, glass)
		"mansarda":
			_mansard(w, d, top, roof_mat, roof_color, trim, glass)
		_:
			_flat(w, d, top, trim, color)
	# Chimenea de ladrillo
	if rng.randf() < 0.55:
		var cx := (hw - 0.7) * (1.0 if rng.randf() < 0.5 else -1.0)
		var cz := -d * rng.randf_range(0.3, 0.7)
		var ch := top + (d * 0.45 if roof_kind != "plano" else 0.0) + 1.4
		box("ladrillo", Vector3(cx, (top + ch) * 0.5, cz), Vector3(0.7, ch - top, 0.9), Color(0.85, 0.75, 0.7))
		box("piedra", Vector3(cx, ch + 0.06, cz), Vector3(0.85, 0.12, 1.05), Color(0.6, 0.6, 0.6))


func t_window(at: Vector3, along: Vector3, out: Vector3, w: float, h: float, trim: Color, glass: String, shutters := Color(0, 0, 0, 0), mullions := 1) -> void:
	window(at, along, out, w, h, trim, glass, shutters, mullions)


func _door(at: Vector3, door_color: Color, trim: Color, glass: String) -> void:
	var w := 1.0
	var h := 2.15
	face("pintura", [at + Vector3(-w * 0.5, 0, 0.03), at + Vector3(w * 0.5, 0, 0.03), at + Vector3(w * 0.5, h, 0.03), at + Vector3(-w * 0.5, h, 0.03)], door_color, Vector3.BACK)
	# Tableros, perilla y luceta
	for k in 2:
		box("pintura", at + Vector3(0, 0.5 + k * 0.95, 0.05), Vector3(0.7, 0.7, 0.04), door_color.lightened(0.08))
	box("metal", at + Vector3(0.36, 1.05, 0.08), Vector3(0.06, 0.06, 0.06), Color("c9a24a"))
	face(glass, [at + Vector3(-w * 0.5, h + 0.1, 0.03), at + Vector3(w * 0.5, h + 0.1, 0.03), at + Vector3(w * 0.5, h + 0.45, 0.03), at + Vector3(-w * 0.5, h + 0.45, 0.03)], Color.WHITE, Vector3.BACK, Vector3.ZERO, true)
	box("pintura", at + Vector3(-w * 0.5 - 0.08, (h + 0.5) * 0.5, 0.07), Vector3(0.16, h + 0.5, 0.14), trim)
	box("pintura", at + Vector3(w * 0.5 + 0.08, (h + 0.5) * 0.5, 0.07), Vector3(0.16, h + 0.5, 0.14), trim)
	box("pintura", at + Vector3(0, h + 0.05, 0.07), Vector3(w, 0.1, 0.12), trim)
	box("pintura", at + Vector3(0, h + 0.56, 0.1), Vector3(w + 0.5, 0.14, 0.2), trim)


## Escalones desde el umbral hasta la banqueta; cada peldaño es un bloque que llega al suelo
func _stoop(x: float, floor_y: float, _ground: float, trim: Color, stone: Color, suelo: Callable) -> void:
	var landing_z := 1.0
	box("sillar", Vector3(x, (floor_y + float(suelo.call(x, 0.5)) - 0.4) * 0.5, landing_z * 0.5), Vector3(1.6, floor_y - float(suelo.call(x, 0.5)) + 0.4, landing_z), stone)
	var y := floor_y
	var z := landing_z
	var guard := 0
	while guard < 24:
		guard += 1
		var g := float(suelo.call(x, z + 0.15))
		if y - g < 0.12:
			break
		var rise := minf(0.18, y - g)
		var top := y - rise
		var bottom := minf(float(suelo.call(x, z + 0.3)), g) - 0.35
		box("sillar", Vector3(x, (top + bottom) * 0.5, z + 0.15), Vector3(1.4, top - bottom, 0.3), stone)
		y = top
		z += 0.3
	# Barandal de hierro a los lados cuando hay más de tres escalones
	if z - landing_z > 0.9:
		for side: float in [-0.75, 0.75]:
			var a := Vector3(x + side, floor_y + 0.9, 0.2)
			var b := Vector3(x + side, y + 0.9, z)
			var mid := (a + b) * 0.5
			var run := a.distance_to(b)
			box("metal", mid, Vector3(0.05, 0.05, run), Color("1c1d1f"), Basis.looking_at(b - a, Vector3.UP))
			for k in 3:
				var p := a.lerp(b, (k + 0.5) / 3.0)
				box("metal", Vector3(p.x, p.y - 0.45, p.z), Vector3(0.04, 0.9, 0.04), Color("1c1d1f"))


func _porch(w: float, hw: float, dx: float, trim: Color, color: Color, roof_mat: String, roof_color: Color, suelo: Callable) -> void:
	var depth := 2.2
	var deck := 0.36
	# Piso de tablas sobre pilares que llegan al suelo
	box("tablas_viejas", Vector3(0, deck - 0.08, depth * 0.5), Vector3(w, 0.16, depth), Color(0.85, 0.8, 0.72))
	footing("tablas_viejas", Vector3(-hw, 0, depth), Vector3(hw, 0, depth), deck - 0.16, color.darkened(0.35), Vector3.BACK, suelo)
	footing("tablas_viejas", Vector3(hw, 0, depth), Vector3(hw, 0, 0), deck - 0.16, color.darkened(0.35), Vector3.RIGHT, suelo)
	footing("tablas_viejas", Vector3(-hw, 0, 0), Vector3(-hw, 0, depth), deck - 0.16, color.darkened(0.35), Vector3.LEFT, suelo)
	# Columnas, barandal y techo de un agua
	var posts := maxi(2, int(w / 2.4) + 1)
	for k in posts:
		var x := -hw + 0.15 + (w - 0.3) * k / (posts - 1)
		box("pintura", Vector3(x, deck + 1.35, depth - 0.15), Vector3(0.2, 2.7, 0.2), trim)
		if k < posts - 1:
			var nx := -hw + 0.15 + (w - 0.3) * (k + 1) / (posts - 1)
			var mx := (x + nx) * 0.5
			if absf(mx - dx) > 0.9:
				box("pintura", Vector3(mx, deck + 0.9, depth - 0.15), Vector3(nx - x, 0.08, 0.08), trim)
				for b in int((nx - x) / 0.25):
					box("pintura", Vector3(x + 0.2 + b * 0.25, deck + 0.47, depth - 0.15), Vector3(0.05, 0.8, 0.05), trim)
	box("pintura", Vector3(0, deck + 2.75, depth - 0.15), Vector3(w + 0.2, 0.22, 0.26), trim)
	box(roof_mat, Vector3(0, deck + 3.05, depth * 0.5 + 0.1), Vector3(w + 0.4, 0.12, depth + 0.5), roof_color, Basis(Vector3.RIGHT, 0.22))
	# Escalones del porche hasta la banqueta
	_stoop(dx, deck, 0.0, trim, Color(0.72, 0.7, 0.66), func(x: float, z: float) -> float: return float(suelo.call(x, z + depth - 1.0)) if z > 0.0 else -10.0)


## Techo de dos aguas con la cumbrera paralela a la calle. `split` es la parte del fondo
## donde queda la cumbrera (0.5 simétrico, menos para un techo "saltbox")
func _gable_side(w: float, d: float, top: float, rise: float, siding: String, color: Color, roof_mat: String, roof_color: Color, trim: Color, glass: String, split: float) -> void:
	var hw := w * 0.5
	var over := 0.45
	var ridge_z := -d * split
	var ridge_y := top + rise
	# Hastiales de tablas
	for side: float in [-1.0, 1.0]:
		var x := hw * side
		face(siding, [Vector3(x, top, 0), Vector3(x, top, -d), Vector3(x, ridge_y, ridge_z)], color, Vector3(side, 0, 0), Vector3(-hw, 0, 0))
		# Ventanita del ático en el hastial
		window(Vector3(x, top + rise * 0.42, ridge_z), Vector3.FORWARD * side, Vector3(side, 0, 0), 0.6, 0.8, trim, glass)
	var slope_front := Vector3(0, rise, ridge_z).normalized()
	var front_out := Vector3(0, -ridge_z, rise).normalized()
	var back_out := Vector3(0, d + ridge_z, rise).normalized()
	var drop_f := over * rise / maxf(-ridge_z, 0.1)
	var drop_b := over * rise / maxf(d + ridge_z, 0.1)
	var th := 0.14
	var a := Vector3(-hw - over, top - drop_f, over)
	var b := Vector3(hw + over, top - drop_f, over)
	var c := Vector3(hw + over, ridge_y, ridge_z)
	var e := Vector3(-hw - over, ridge_y, ridge_z)
	face(roof_mat, [a + front_out * th, b + front_out * th, c + front_out * th, e + front_out * th], roof_color, front_out)
	face("pintura", [a, b, c, e], trim.darkened(0.3), -front_out)
	var f := Vector3(-hw - over, top - drop_b, -d - over)
	var g := Vector3(hw + over, top - drop_b, -d - over)
	face(roof_mat, [e + back_out * th, c + back_out * th, g + back_out * th, f + back_out * th], roof_color, back_out)
	face("pintura", [e, c, g, f], trim.darkened(0.3), -back_out)
	# Tapas y canes de las orillas
	face("pintura", [a, b, b + front_out * th, a + front_out * th], trim, Vector3(0, -0.2, 1))
	face("pintura", [g, f, f + back_out * th, g + back_out * th], trim, Vector3(0, -0.2, -1))
	for side: float in [-1.0, 1.0]:
		var x := (hw + over) * side
		var p1 := Vector3(x, top - drop_f, over)
		var p2 := Vector3(x, ridge_y, ridge_z)
		var p3 := Vector3(x, top - drop_b, -d - over)
		face("pintura", [p1, p2, p2 + front_out * th, p1 + front_out * th], trim, Vector3(side, 0, 0))
		face("pintura", [p2, p3, p3 + back_out * th, p2 + back_out * th], trim, Vector3(side, 0, 0))
	box("pintura", Vector3(0, ridge_y + th + 0.03, ridge_z), Vector3(w + over * 2.0, 0.1, 0.2), roof_color.darkened(0.25))
	# Buhardillas al frente en los techos altos
	if rise > 2.6 and slope_front.length() > 0.0 and rng.randf() < 0.6:
		var count := 1 if w < 6.5 else 2
		for k in count:
			var x := -hw + w * (k + 0.5) / count
			var dz := -0.9
			var dy := top + rise * (-dz / maxf(-ridge_z, 0.1)) + 0.2
			_dormer(Vector3(x, dy, dz), siding, color, roof_mat, roof_color, trim, glass)


func _dormer(at: Vector3, siding: String, color: Color, roof_mat: String, roof_color: Color, trim: Color, glass: String) -> void:
	var w := 1.5
	var h := 1.5
	wall(siding, at + Vector3(-w * 0.5, 0, 0.0), at + Vector3(w * 0.5, 0, 0.0), at.y - 0.6, at.y + h, color, Vector3.BACK)
	wall(siding, at + Vector3(w * 0.5, 0, 0), at + Vector3(w * 0.5, 0, -1.8), at.y - 0.6, at.y + h, color, Vector3.RIGHT)
	wall(siding, at + Vector3(-w * 0.5, 0, -1.8), at + Vector3(-w * 0.5, 0, 0), at.y - 0.6, at.y + h, color, Vector3.LEFT)
	window(at + Vector3(0, h * 0.5 - 0.05, 0), Vector3.RIGHT, Vector3.BACK, 0.85, 1.0, trim, glass)
	var peak := at + Vector3(0, h + 0.75, 0.25)
	var l := at + Vector3(-w * 0.5 - 0.2, h, 0.25)
	var r := at + Vector3(w * 0.5 + 0.2, h, 0.25)
	face(siding, [at + Vector3(-w * 0.5, h, 0), at + Vector3(w * 0.5, h, 0), at + Vector3(0, h + 0.7, 0)], color, Vector3.BACK)
	var back := Vector3(0, 0, -2.0)
	face(roof_mat, [l, peak, peak + back, l + back], roof_color, (peak - l).cross(back).normalized() * -1.0 if (peak - l).cross(back).y < 0 else (peak - l).cross(back).normalized())
	face(roof_mat, [peak, r, r + back, peak + back], roof_color, (r - peak).cross(back).normalized() * (-1.0 if (r - peak).cross(back).y < 0 else 1.0))
	box("pintura", (l + peak) * 0.5 + Vector3(0, 0.02, 0.02), Vector3(0.1, 0.1, 0.1), trim)


## Techo de dos aguas con el hastial hacia la calle, como las casas angostas de puerto
func _gable_front(w: float, d: float, top: float, rise: float, siding: String, color: Color, roof_mat: String, roof_color: Color, trim: Color, glass: String) -> void:
	var hw := w * 0.5
	var over := 0.4
	var ridge_y := top + rise
	for z: float in [0.0, -d]:
		var out := Vector3.BACK if z == 0.0 else Vector3.FORWARD
		face(siding, [Vector3(-hw, top, z), Vector3(hw, top, z), Vector3(0, ridge_y, z)], color, out, Vector3(-hw, 0, 0))
		window(Vector3(0, top + rise * 0.38, z), Vector3.RIGHT if z == 0.0 else Vector3.LEFT, out, 0.8 if rise > 2.4 else 0.55, 1.1 if rise > 2.4 else 0.6, trim, glass)
	var drop := over * rise / hw
	var th := 0.14
	var left_out := Vector3(-rise, hw, 0).normalized()
	var right_out := Vector3(rise, hw, 0).normalized()
	var lf := Vector3(-hw - over, top - drop, over)
	var lb := Vector3(-hw - over, top - drop, -d - over)
	var rf := Vector3(hw + over, top - drop, over)
	var rb := Vector3(hw + over, top - drop, -d - over)
	var pf := Vector3(0, ridge_y, over)
	var pb := Vector3(0, ridge_y, -d - over)
	face(roof_mat, [lf + left_out * th, pf + left_out * th, pb + left_out * th, lb + left_out * th], roof_color, left_out)
	face(roof_mat, [pf + right_out * th, rf + right_out * th, rb + right_out * th, pb + right_out * th], roof_color, right_out)
	face("pintura", [lf, pf, pb, lb], trim.darkened(0.3), -left_out)
	face("pintura", [pf, rf, rb, pb], trim.darkened(0.3), -right_out)
	# Tablas de la orilla del hastial
	for z: float in [over, -d - over]:
		var out := Vector3.BACK if z > 0.0 else Vector3.FORWARD
		face("pintura", [Vector3(-hw - over, top - drop, z), Vector3(0, ridge_y, z), Vector3(0, ridge_y + th + 0.1, z), Vector3(-hw - over, top - drop + th + 0.1, z)], trim, out)
		face("pintura", [Vector3(0, ridge_y, z), Vector3(hw + over, top - drop, z), Vector3(hw + over, top - drop + th + 0.1, z), Vector3(0, ridge_y + th + 0.1, z)], trim, out)
	face("pintura", [lf, lb, lb + left_out * th, lf + left_out * th], trim, Vector3.LEFT)
	face("pintura", [rb, rf, rf + right_out * th, rb + right_out * th], trim, Vector3.RIGHT)
	# Remate de cornisa con canes bajo el hastial
	box("pintura", Vector3(0, top + 0.08, 0.12), Vector3(w + 0.2, 0.18, 0.26), trim)


## Mansarda de pizarra con buhardillas y azotea al centro
func _mansard(w: float, d: float, top: float, roof_mat: String, roof_color: Color, trim: Color, glass: String) -> void:
	var hw := w * 0.5
	var inset := 0.9
	var h := 2.7
	var mat := roof_mat if roof_mat.begins_with("pizarra") or roof_mat == "teja_negra" else "pizarra_escama"
	box("pintura", Vector3(0, top + 0.12, -d * 0.5), Vector3(w + 0.5, 0.24, d + 0.5), trim)
	var lo := [Vector3(-hw - 0.15, top + 0.24, 0.15), Vector3(hw + 0.15, top + 0.24, 0.15), Vector3(hw + 0.15, top + 0.24, -d - 0.15), Vector3(-hw - 0.15, top + 0.24, -d - 0.15)]
	var hi := [Vector3(-hw + inset, top + h, -inset * 0.5), Vector3(hw - inset, top + h, -inset * 0.5), Vector3(hw - inset, top + h, -d + inset * 0.5), Vector3(-hw + inset, top + h, -d + inset * 0.5)]
	for i in 4:
		var a: Vector3 = lo[i]
		var b: Vector3 = lo[(i + 1) % 4]
		var c: Vector3 = hi[(i + 1) % 4]
		var e: Vector3 = hi[i]
		var n := (b - a).cross(e - a).normalized()
		if n.y < 0.0:
			n = -n
		face(mat, [a, b, c, e], roof_color, n)
	face("concreto", hi, Color(0.55, 0.55, 0.55), Vector3.UP)
	box("pintura", Vector3(0, top + h + 0.08, -d * 0.5), Vector3(w - inset * 2.0 + 0.3, 0.16, d - inset + 0.3), trim)
	var count := maxi(1, int(w / 2.6))
	for k in count:
		var x := -hw + w * (k + 0.5) / count
		_dormer(Vector3(x, top + 0.7, 0.05), "pintura", trim, mat, roof_color, trim, glass)


## Azotea con cornisa de canes, a la italiana
func _flat(w: float, d: float, top: float, trim: Color, _color: Color) -> void:
	var hw := w * 0.5
	face("concreto", [Vector3(-hw, top + 0.6, 0), Vector3(hw, top + 0.6, 0), Vector3(hw, top + 0.6, -d), Vector3(-hw, top + 0.6, -d)], Color(0.5, 0.5, 0.5), Vector3.UP)
	box("pintura", Vector3(0, top + 0.25, 0.0), Vector3(w + 0.1, 0.5, 0.16), trim)
	box("pintura", Vector3(0, top + 0.62, 0.22), Vector3(w + 0.7, 0.22, 0.6), trim)
	for side: float in [-1.0, 1.0]:
		box("pintura", Vector3(hw * side, top + 0.62, -d * 0.5), Vector3(0.6, 0.22, d + 0.6), trim)
	box("pintura", Vector3(0, top + 0.62, -d - 0.2), Vector3(w + 0.7, 0.22, 0.5), trim)
	var count := int(w / 0.8)
	for k in count + 1:
		box("pintura", Vector3(-hw + w * k / maxf(count, 1), top + 0.38, 0.2), Vector3(0.14, 0.3, 0.42), trim)


# --- Hoteles de aplanado ------------------------------------------------------------------

const HOTELES := [Color("f1e3c6"), Color("cfe0e6"), Color("f2d4c9"), Color("e8ecd8"), Color("f6f2ea"), Color("d9cfe6")]

## Hotel de playa: aplanado claro, balcones con barandal en cada piso, marquesina a la calle
## y azotea con pérgola
static func hotel(seed_value: int, w: float, d: float, floors: int, suelo: Callable) -> ArrayMesh:
	var t := IslaTaller.new()
	t.rng.seed = seed_value
	t._hotel(w, d, floors, suelo)
	return t.commit()


func _hotel(w: float, d: float, floors: int, suelo: Callable) -> void:
	var hw := w * 0.5
	var fh := 3.1
	var top := floors * fh
	var color: Color = HOTELES[rng.randi() % HOTELES.size()]
	var accent: Color = [Color("2f6f8f"), Color("b5523b"), Color("3f7f6a"), Color("27364f")][rng.randi() % 4]
	var trim := Color("f7f5ef")
	var glass: String = ["vidrio_a", "vidrio_b", "vidrio_c"][rng.randi() % 3]
	var corners: Array[Vector3] = [Vector3(-hw, 0, 0), Vector3(hw, 0, 0), Vector3(hw, 0, -d), Vector3(-hw, 0, -d)]
	var outs: Array[Vector3] = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]
	for i in 4:
		footing("piedra", corners[i] + outs[i] * 0.05, corners[(i + 1) % 4] + outs[i] * 0.05, 0.3, Color(0.7, 0.68, 0.64), outs[i], suelo)
		wall("aplanado", corners[i], corners[(i + 1) % 4], 0.3, top + 0.9, color, outs[i])
	# Planta baja con vitrinas y marquesina de lona
	var bays := maxi(3, int(w / 3.2))
	for b in bays:
		var x := -hw + (b + 0.5) * w / bays
		if b == bays / 2:
			_door(Vector3(x, 0.3, 0), accent, trim, glass)
		else:
			window(Vector3(x, 1.6, 0), Vector3.RIGHT, Vector3.BACK, w / bays - 0.9, 2.0, accent, glass, Color(0, 0, 0, 0), 2)
	box("pintura", Vector3(0, 3.05, 0.9), Vector3(w * 0.8, 0.12, 1.8), accent, Basis(Vector3.RIGHT, 0.12))
	# Pisos con balcones corridos o sueltos
	var corridos := rng.randf() < 0.5
	for f in range(1, floors):
		var y := f * fh
		box("pintura", Vector3(0, y, 0.05), Vector3(w + 0.1, 0.18, 0.12), trim)
		for b in bays:
			var x := -hw + (b + 0.5) * w / bays
			window(Vector3(x, y + 1.35, 0), Vector3.RIGHT, Vector3.BACK, 1.3, 2.1, trim, glass, Color(0, 0, 0, 0), 2)
			if not corridos:
				_balcony(Vector3(x, y, 0), 2.2, accent)
		if corridos:
			_balcony(Vector3(0, y, 0), w - 0.4, accent)
		for k in maxi(1, int(d / 4.0)):
			var z := -d * (k + 0.5) / maxi(1, int(d / 4.0))
			window(Vector3(hw, y + 1.4, z), Vector3.FORWARD, Vector3.RIGHT, 1.0, 1.5, trim, glass)
			window(Vector3(-hw, y + 1.4, z), Vector3.BACK, Vector3.LEFT, 1.0, 1.5, trim, glass)
	# Pretil, cornisa y pérgola en la azotea
	box("pintura", Vector3(0, top + 0.95, -d * 0.5), Vector3(w + 0.4, 0.2, d + 0.4), trim)
	face("concreto", [Vector3(-hw, top + 0.2, 0), Vector3(hw, top + 0.2, 0), Vector3(hw, top + 0.2, -d), Vector3(-hw, top + 0.2, -d)], Color(0.6, 0.6, 0.6), Vector3.UP)
	var px := rng.randf_range(-hw * 0.4, hw * 0.4)
	for i in 4:
		box("pintura", Vector3(px + (i % 2 * 2 - 1) * 1.8, top + 1.4, -d * 0.3 - (i / 2) * 2.4), Vector3(0.16, 2.4, 0.16), trim)
	for k in 7:
		box("tablas_viejas", Vector3(px, top + 2.62, -d * 0.3 - 1.2 + (k - 3) * 0.5), Vector3(4.2, 0.1, 0.14), Color(0.8, 0.7, 0.6))
	# Letrero vertical del hotel
	box("pintura", Vector3(hw - 0.2, top * 0.6, 0.45), Vector3(0.2, top * 0.5, 0.9), accent)


func _balcony(at: Vector3, w: float, color: Color) -> void:
	box("concreto", at + Vector3(0, 0.05, 0.65), Vector3(w, 0.16, 1.3), Color(0.82, 0.82, 0.8), Basis.IDENTITY, false)
	box("metal", at + Vector3(0, 1.0, 1.28), Vector3(w, 0.06, 0.06), color)
	for side: float in [-1.0, 1.0]:
		box("metal", at + Vector3(side * w * 0.5, 1.0, 0.65), Vector3(0.06, 0.06, 1.3), color)
	var bars := int(w / 0.16)
	for k in bars + 1:
		box("metal", at + Vector3(-w * 0.5 + w * k / maxf(bars, 1), 0.55, 1.28), Vector3(0.025, 0.9, 0.025), color)


# --- Naves de lámina ----------------------------------------------------------------------

## Nave de Los Almacenes: muros de lámina, techo de arco o dos aguas, portones de cortina,
## ventanas altas y escaleras de servicio
static func nave(seed_value: int, w: float, d: float, suelo: Callable) -> ArrayMesh:
	var t := IslaTaller.new()
	t.rng.seed = seed_value
	t._nave(w, d, suelo)
	return t.commit()


func _nave(w: float, d: float, suelo: Callable) -> void:
	var hw := w * 0.5
	var h := rng.randf_range(6.5, 9.5)
	var skin: String = ["lamina_clara", "lamina_galvanizada", "lamina_oxidada", "lamina_clara"][rng.randi() % 4]
	var color := Color(1, 1, 1)
	if skin == "lamina_clara":
		color = [Color("e8eef0"), Color("9fc4d6"), Color("e0c27a"), Color("b7d1a4"), Color("d68a6a")][rng.randi() % 5]
	var base := Color(0.62, 0.62, 0.6)
	var corners: Array[Vector3] = [Vector3(-hw, 0, 0), Vector3(hw, 0, 0), Vector3(hw, 0, -d), Vector3(-hw, 0, -d)]
	var outs: Array[Vector3] = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]
	for i in 4:
		footing("concreto", corners[i] + outs[i] * 0.05, corners[(i + 1) % 4] + outs[i] * 0.05, 1.1, base, outs[i], suelo)
		wall(skin, corners[i], corners[(i + 1) % 4], 1.1, h, color, outs[i])
	# Portones de cortina y puerta de servicio
	var doors := maxi(1, int(w / 9.0))
	for k in doors:
		var x := -hw + w * (k + 0.5) / doors
		var dw := minf(5.0, w / doors - 2.0)
		face("lamina_galvanizada", [Vector3(x - dw * 0.5, 0.05, 0.06), Vector3(x + dw * 0.5, 0.05, 0.06), Vector3(x + dw * 0.5, 4.6, 0.06), Vector3(x - dw * 0.5, 4.6, 0.06)], Color(0.75, 0.78, 0.8), Vector3.BACK)
		box("metal", Vector3(x, 4.85, 0.3), Vector3(dw + 0.4, 0.5, 0.6), Color("3a3f44"))
		box("metal", Vector3(x - dw * 0.5 - 0.1, 2.35, 0.12), Vector3(0.2, 4.7, 0.24), Color("f0c419"))
		box("metal", Vector3(x + dw * 0.5 + 0.1, 2.35, 0.12), Vector3(0.2, 4.7, 0.24), Color("f0c419"))
	# Ventanas altas corridas en los costados
	for side: float in [-1.0, 1.0]:
		var count := int(d / 4.0)
		for k in count:
			var z := -d * (k + 0.5) / count
			window(Vector3(hw * side, h - 1.5, z), Vector3.FORWARD * side, Vector3(side, 0, 0), 2.6, 1.0, Color("3a3f44"), "vidrio_c", Color(0, 0, 0, 0), 3)
	# Techo
	if rng.randf() < 0.5:
		# Bóveda de lámina con tímpanos
		var rise := w * 0.18
		var steps := 10
		for s in steps:
			var a0 := PI * s / steps
			var a1 := PI * (s + 1) / steps
			var p0 := Vector3(-cos(a0) * (hw + 0.3), h + sin(a0) * rise, 0)
			var p1 := Vector3(-cos(a1) * (hw + 0.3), h + sin(a1) * rise, 0)
			var n := Vector3(-cos((a0 + a1) * 0.5) / (hw + 0.3), sin((a0 + a1) * 0.5) / rise, 0).normalized()
			face(skin, [p0 + Vector3(0, 0, 0.4), p1 + Vector3(0, 0, 0.4), p1 + Vector3(0, 0, -d - 0.4), p0 + Vector3(0, 0, -d - 0.4)], color.darkened(0.1), n)
			for z: float in [0.0, -d]:
				var out := Vector3.BACK if z == 0.0 else Vector3.FORWARD
				face(skin, [Vector3(p0.x, h, z), Vector3(p1.x, h, z), Vector3(p1.x, p1.y, z), Vector3(p0.x, p0.y, z)], color, out)
	else:
		var rise := w * 0.16
		for z: float in [0.0, -d]:
			var out := Vector3.BACK if z == 0.0 else Vector3.FORWARD
			face(skin, [Vector3(-hw, h, z), Vector3(hw, h, z), Vector3(0, h + rise, z)], color, out)
		var lo_l := Vector3(-hw - 0.5, h - 0.1, 0.5)
		var lo_r := Vector3(hw + 0.5, h - 0.1, 0.5)
		var peak := Vector3(0, h + rise + 0.05, 0.5)
		var back := Vector3(0, 0, -d - 1.0)
		face("lamina_galvanizada", [lo_l, peak, peak + back, lo_l + back], Color(0.85, 0.85, 0.85), Vector3(-rise, hw, 0).normalized())
		face("lamina_galvanizada", [peak, lo_r, lo_r + back, peak + back], Color(0.85, 0.85, 0.85), Vector3(rise, hw, 0).normalized())
		# Linternilla de ventilación en la cumbrera
		box("lamina_galvanizada", Vector3(0, h + rise + 0.5, -d * 0.5), Vector3(1.6, 0.8, d * 0.6), Color(0.7, 0.7, 0.7))
	# Escalera de servicio al techo
	var lx := hw + 0.25
	for k in int(h / 0.35):
		box("metal", Vector3(lx, 0.3 + k * 0.35, -1.5), Vector3(0.05, 0.05, 0.5), Color("2a2d30"))
	for side: float in [-1.0, 1.0]:
		box("metal", Vector3(lx, h * 0.5, -1.5 + side * 0.25), Vector3(0.06, h, 0.06), Color("2a2d30"))
	# Letrero pintado de la naviera
	box("pintura", Vector3(0, h - 1.0, 0.08), Vector3(minf(w * 0.6, 14.0), 1.2, 0.06), [Color("1f3b5a"), Color("8a1f1f"), Color("f4f1ea")][rng.randi() % 3])


# --- Torres del distrito ------------------------------------------------------------------

const PIEDRAS := [Color("d8d2c4"), Color("b9b2a6"), Color("8c8f94"), Color("e6dfcf"), Color("6e6a66")]

## Torre del distrito: dos pisos de vitrinas y cantera abajo, fachada fotográfica arriba con
## uno o dos remetimientos, cornisa y casetas en la azotea
static func torre(seed_value: int, w: float, d: float, floors: int, facade: String, suelo: Callable) -> ArrayMesh:
	var t := IslaTaller.new()
	t.rng.seed = seed_value
	t._torre(w, d, floors, facade, suelo)
	return t.commit(true)


func _torre(w: float, d: float, floors: int, facade: String, suelo: Callable) -> void:
	var hw := w * 0.5
	var podium := 7.0
	var stone: Color = PIEDRAS[rng.randi() % PIEDRAS.size()]
	var accent: Color = [Color("1d2b44"), Color("2a2a2c"), Color("5a2a22"), Color("23443a"), Color("6e5a3a")][rng.randi() % 5]
	var corners: Array[Vector3] = [Vector3(-hw, 0, 0), Vector3(hw, 0, 0), Vector3(hw, 0, -d), Vector3(-hw, 0, -d)]
	var outs: Array[Vector3] = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]
	for i in 4:
		footing("piedra", corners[i] + outs[i] * 0.05, corners[(i + 1) % 4] + outs[i] * 0.05, 0.2, stone.darkened(0.15), outs[i], suelo)
		wall("sillar", corners[i], corners[(i + 1) % 4], 0.2, podium, stone, outs[i])
	# Vitrinas de la planta baja con marquesina y pilastras
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var out: Vector3 = outs[i]
		var along := (b - a).normalized()
		var length := a.distance_to(b)
		var bays := maxi(1, int(length / 4.2))
		for k in bays:
			var c := a + along * (length * (k + 0.5) / bays)
			if i == 0 or i == 2 or rng.randf() < 0.5:
				window(c + Vector3(0, 2.0, 0), along, out, length / bays - 1.2, 3.0, accent, "vidrio_a" if (k + i) % 2 == 0 else "vidrio_b", Color(0, 0, 0, 0), 3)
			window(c + Vector3(0, 5.3, 0), along, out, length / bays - 1.6, 1.9, stone.darkened(0.2), "vidrio_c", Color(0, 0, 0, 0), 2)
		for k in bays + 1:
			var c := a + along * (length * k / bays) + out * 0.15
			box("sillar", c + Vector3(0, podium * 0.5, 0), Vector3(0.6, podium, 0.3), stone.lightened(0.08), Basis(along, Vector3.UP, out))
		box("sillar", a.lerp(b, 0.5) + out * 0.35 + Vector3(0, podium, 0), Vector3(length + 0.8, 0.5, 0.7), stone.lightened(0.1), Basis(along, Vector3.UP, out))
		if i == 0:
			box("metal", a.lerp(b, 0.5) + out * 1.2 + Vector3(0, 3.7, 0), Vector3(length * 0.5, 0.2, 2.4), accent)
	# Cuerpo con fachada fotográfica y remetimientos
	var tiers := 1 if floors < 9 else (2 if floors < 16 else 3)
	var y := podium
	var inset := 0.0
	var tint := Color(1, 1, 1).lerp(stone, 0.15)
	var tower_h := (floors - 2) * 3.4
	for tier in tiers:
		var shares: Array = [1.0] if tiers == 1 else ([0.62, 0.38] if tiers == 2 else [0.5, 0.3, 0.2])
		var tier_h: float = tower_h * float(shares[tier])
		var x0 := -hw + inset
		var x1 := hw - inset
		var z0 := -inset
		var z1 := -d + inset
		var pts: Array[Vector3] = [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)]
		for i in 4:
			wall(facade, pts[i], pts[(i + 1) % 4], y, y + tier_h, tint, outs[i], Vector3(pts[i].x, y, pts[i].z))
			# Arista de piedra en las esquinas
			box("sillar", pts[i] + Vector3(0, y + tier_h * 0.5, 0), Vector3(0.5, tier_h, 0.5), stone)
		y += tier_h
		# Cornisa y azotea del escalón
		box("sillar", Vector3(0, y + 0.3, -d * 0.5), Vector3(x1 - x0 + 0.8, 0.6, (z0 - z1) + 0.8), stone.lightened(0.05))
		face("concreto", [Vector3(x0, y + 0.61, z0), Vector3(x1, y + 0.61, z0), Vector3(x1, y + 0.61, z1), Vector3(x0, y + 0.61, z1)], Color(0.5, 0.5, 0.5), Vector3.UP)
		inset += minf(w, d) * 0.12
	# Casetas, antenas o remate de lámina en la azotea
	var roll := rng.randf()
	if roll < 0.4:
		box("sillar", Vector3(rng.randf_range(-hw * 0.3, hw * 0.3), y + 2.0, -d * 0.5), Vector3(w * 0.3, 3.0, d * 0.3), stone.darkened(0.1))
		box("metal", Vector3(0, y + 6.0, -d * 0.5), Vector3(0.3, 9.0, 0.3), Color("cfd3d6"))
	elif roll < 0.7:
		var cw := w - inset * 2.0 + 0.6
		var cd := d - inset * 2.0 + 0.6
		for i in 4:
			var p: Vector3 = [Vector3(-cw * 0.5, 0, 0), Vector3(cw * 0.5, 0, 0), Vector3(0, 0, cd * 0.5), Vector3(0, 0, -cd * 0.5)][i]
			var size: Vector3 = Vector3(0.25, 2.4, cd) if i < 2 else Vector3(cw, 2.4, 0.25)
			box("metal", p + Vector3(0, y + 1.8, -d * 0.5), size, accent)
	else:
		for k in 3:
			box("metal", Vector3(rng.randf_range(-hw * 0.4, hw * 0.4), y + 1.4, -d * rng.randf_range(0.3, 0.7)), Vector3(2.2, 1.6, 1.4), Color("9aa0a4"))


# --- Mobiliario ---------------------------------------------------------------------------

static var _banca: ArrayMesh

## Banca de tablas con patas de hierro colado, la de los parques y el malecón de la isla
static func banca() -> ArrayMesh:
	if _banca != null:
		return _banca
	var t := IslaTaller.new()
	var wood := Color(0.78, 0.6, 0.42)
	var iron := Color("1d2124")
	for k in 4:
		t.box("tablas_viejas", Vector3(0, 0.46, -0.2 + k * 0.13), Vector3(1.9, 0.05, 0.11), wood)
	for k in 3:
		t.box("tablas_viejas", Vector3(0, 0.66 + k * 0.14, -0.31 - k * 0.025), Vector3(1.9, 0.11, 0.04), wood, Basis(Vector3.RIGHT, -0.18))
	for x: float in [-0.78, 0.78]:
		t.box("metal", Vector3(x, 0.22, 0.12), Vector3(0.07, 0.46, 0.07), iron)
		t.box("metal", Vector3(x, 0.22, -0.22), Vector3(0.07, 0.46, 0.07), iron)
		t.box("metal", Vector3(x, 0.44, -0.05), Vector3(0.07, 0.06, 0.5), iron)
		t.box("metal", Vector3(x, 0.72, -0.33), Vector3(0.07, 0.6, 0.06), iron, Basis(Vector3.RIGHT, -0.18))
		t.box("metal", Vector3(x, 0.62, 0.05), Vector3(0.07, 0.05, 0.36), iron)
	_banca = t.commit()
	return _banca


## Cúpula de lámina con costillas y la ranura del telescopio abierta hacia `slit_dir`
func dome(center: Vector3, radius: float, color: Color, slit_yaw: float, segments := 28, rings := 8) -> void:
	var slit_half := 0.16
	for r in rings:
		var a0 := PI * 0.5 * r / rings
		var a1 := PI * 0.5 * (r + 1) / rings
		for k in segments:
			var b0 := TAU * k / segments
			var b1 := TAU * (k + 1) / segments
			var mid := wrapf((b0 + b1) * 0.5 - slit_yaw, -PI, PI)
			var open := absf(mid) < slit_half * TAU / 2.0 and r < rings - 1
			var p := func(a: float, b: float) -> Vector3: return center + Vector3(cos(a) * sin(b), sin(a), cos(a) * cos(b)) * radius
			var n := Vector3(cos((a0 + a1) * 0.5) * sin((b0 + b1) * 0.5), sin((a0 + a1) * 0.5), cos((a0 + a1) * 0.5) * cos((b0 + b1) * 0.5))
			if open:
				# La ranura deja ver el interior oscuro
				var inset := 0.8
				face("pintura", [center + (p.call(a0, b0) - center) * inset, center + (p.call(a0, b1) - center) * inset, center + (p.call(a1, b1) - center) * inset, center + (p.call(a1, b0) - center) * inset], Color("17191c"), n)
				continue
			face("metal", [p.call(a0, b0), p.call(a0, b1), p.call(a1, b1), p.call(a1, b0)], color, n)
	# Costillas
	for k in 12:
		var b := TAU * k / 12.0
		for r in rings:
			var a := PI * 0.5 * (r + 0.5) / rings
			var at := center + Vector3(cos(a) * sin(b), sin(a), cos(a) * cos(b)) * (radius + 0.06)
			box("metal", at, Vector3(0.14, 0.14, radius * PI * 0.5 / rings + 0.05), color.darkened(0.25), Basis.looking_at(Vector3(-sin(a) * sin(b), cos(a), -sin(a) * cos(b)), Vector3(sin(b), 0, cos(b))))


## Tambor cilíndrico de muro
func drum(center: Vector3, radius: float, height: float, m: String, color: Color, segments := 28) -> void:
	for k in segments:
		var b0 := TAU * k / segments
		var b1 := TAU * (k + 1) / segments
		var p0 := center + Vector3(sin(b0), 0, cos(b0)) * radius
		var p1 := center + Vector3(sin(b1), 0, cos(b1)) * radius
		var n := Vector3(sin((b0 + b1) * 0.5), 0, cos((b0 + b1) * 0.5))
		face(m, [p0, p1, p1 + Vector3.UP * height, p0 + Vector3.UP * height], color, n, Vector3(center.x, center.y, center.z))


## Observatorio del Mirador: edificio de cantera de dos pisos con pórtico, la cúpula grande de
## cobre verde con la ranura abierta, una cúpula chica y la terraza de observación
static func observatorio(suelo: Callable) -> ArrayMesh:
	var t := IslaTaller.new()
	t.rng.seed = 77
	var stone := Color(0.86, 0.83, 0.77)
	var copper := Color("5f9a86")
	var trim := Color(0.95, 0.93, 0.88)
	# Planta en T: nave de 26 x 12 al frente y torre circular atrás
	var w := 26.0
	var d := 12.0
	var hw := w * 0.5
	var corners: Array[Vector3] = [Vector3(-hw, 0, 0), Vector3(hw, 0, 0), Vector3(hw, 0, -d), Vector3(-hw, 0, -d)]
	var outs: Array[Vector3] = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]
	for i in 4:
		t.footing("piedra", corners[i] + outs[i] * 0.05, corners[(i + 1) % 4] + outs[i] * 0.05, 0.6, stone.darkened(0.2), outs[i], suelo)
		t.wall("sillar", corners[i], corners[(i + 1) % 4], 0.6, 8.4, stone, outs[i])
	for f in 2:
		for k in 6:
			var x := -hw + (k + 0.5) * w / 6.0
			if f == 0 and (k == 2 or k == 3):
				continue
			t.window(Vector3(x, 2.4 + f * 3.8, 0), Vector3.RIGHT, Vector3.BACK, 1.3, 2.3, trim, "vidrio_b" if f == 0 else "vidrio_c", Color(0, 0, 0, 0), 2)
			t.window(Vector3(-x, 2.4 + f * 3.8, -d), Vector3.LEFT, Vector3.FORWARD, 1.3, 2.3, trim, "vidrio_c", Color(0, 0, 0, 0), 2)
	t.box("sillar", Vector3(0, 8.7, -d * 0.5), Vector3(w + 1.0, 0.6, d + 1.0), trim)
	t.box("sillar", Vector3(0, 4.3, 0.1), Vector3(w + 0.2, 0.25, 0.3), trim)
	t.face("concreto", [Vector3(-hw, 9.0, 0), Vector3(hw, 9.0, 0), Vector3(hw, 9.0, -d), Vector3(-hw, 9.0, -d)], Color(0.55, 0.55, 0.55), Vector3.UP)
	# Pórtico de cuatro columnas con frontón y escalinata
	for k in 4:
		var x := -4.2 + k * 2.8
		t.drum(Vector3(x, 0.6, 3.0), 0.42, 6.6, "sillar", trim, 12)
		t.box("sillar", Vector3(x, 0.75, 3.0), Vector3(1.2, 0.3, 1.2), trim)
		t.box("sillar", Vector3(x, 7.25, 3.0), Vector3(1.1, 0.3, 1.1), trim)
	t.box("sillar", Vector3(0, 7.7, 1.7), Vector3(10.6, 0.7, 3.4), trim)
	t.face("sillar", [Vector3(-5.3, 8.05, 3.4), Vector3(5.3, 8.05, 3.4), Vector3(0, 10.0, 3.4)], trim, Vector3.BACK)
	t.face("pizarra", [Vector3(-5.6, 8.0, 3.6), Vector3(0, 10.2, 3.6), Vector3(0, 10.2, 0), Vector3(-5.6, 8.0, 0)], Color(0.8, 0.8, 0.8), Vector3(-2.2, 5.6, 0).normalized())
	t.face("pizarra", [Vector3(0, 10.2, 3.6), Vector3(5.6, 8.0, 3.6), Vector3(5.6, 8.0, 0), Vector3(0, 10.2, 0)], Color(0.8, 0.8, 0.8), Vector3(2.2, 5.6, 0).normalized())
	t._door(Vector3(0, 0.6, 0), Color("27364f"), trim, "vidrio_a")
	var y := 0.6
	var z := 3.6
	for s in 6:
		var g := float(suelo.call(0.0, z + 0.25))
		var top := y - 0.12 * (s + 1)
		if top < g + 0.05:
			break
		t.box("sillar", Vector3(0, (top + g - 0.4) * 0.5, z + 0.25), Vector3(9.0, top - g + 0.4, 0.5), stone)
		z += 0.5
	t.box("sillar", Vector3(0, (0.6 + float(suelo.call(0.0, 2.0)) - 0.4) * 0.5, 1.8), Vector3(10.0, 0.6 - float(suelo.call(0.0, 2.0)) + 0.4, 3.6), stone)
	# Torre de la cúpula grande detrás de la nave
	var tower := Vector3(0, 0, -d - 5.5)
	t.drum(tower + Vector3(0, float(suelo.call(0.0, -d - 5.5)) - 1.0, 0), 7.5, 12.4 - float(suelo.call(0.0, -d - 5.5)) + 1.0, "sillar", stone)
	for k in 8:
		var b := TAU * k / 8.0 + PI / 8.0
		t.window(tower + Vector3(sin(b) * 7.52, 6.5, cos(b) * 7.52), Vector3(cos(b), 0, -sin(b)), Vector3(sin(b), 0, cos(b)), 0.9, 2.0, trim, "vidrio_c")
	t.drum(tower + Vector3(0, 11.4, 0), 8.3, 0.5, "sillar", trim)
	t.face("concreto", _disc(tower + Vector3(0, 11.9, 0), 8.3, 28), Color(0.6, 0.6, 0.6), Vector3.UP)
	# Barandal de la terraza de observación alrededor de la cúpula
	for k in 36:
		var b := TAU * k / 36.0
		t.box("metal", tower + Vector3(sin(b) * 8.1, 12.4, cos(b) * 8.1), Vector3(0.06, 1.0, 0.06), Color("22262a"))
	t.drum(tower + Vector3(0, 12.85, 0), 8.12, 0.06, "metal", Color("22262a"))
	t.drum(tower + Vector3(0, 11.9, 0), 6.6, 0.8, "metal", copper.darkened(0.2))
	t.dome(tower + Vector3(0, 12.7, 0), 6.6, copper, PI * 0.15)
	# Tubo del telescopio asomando por la ranura
	t.box("metal", tower + Vector3(sin(PI * 0.15) * 3.0, 16.6, cos(PI * 0.15) * 3.0), Vector3(1.0, 1.0, 6.0), Color("d8d8d2"), Basis.looking_at(Vector3(sin(PI * 0.15), 0.9, cos(PI * 0.15)), Vector3.UP))
	# Cúpula chica sobre la nave
	t.drum(Vector3(-hw + 4.0, 9.0, -d * 0.5), 2.6, 1.6, "sillar", stone)
	t.dome(Vector3(-hw + 4.0, 10.6, -d * 0.5), 2.6, Color("c9ccd0"), -PI * 0.6, 18, 6)
	return t.commit()


static func _disc(center: Vector3, radius: float, segments: int) -> Array:
	var pts: Array = []
	for k in segments:
		var b := -TAU * k / segments
		pts.append(center + Vector3(sin(b), 0, cos(b)) * radius)
	return pts
