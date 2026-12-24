extends IslaTaller

## Taller de Isla Brasa. Hereda las caras, cajas y muros de IslaTaller y agrega lo que esta isla
## usa y las otras no: plantas curvas, bóvedas, cascarones de revolución, tubos, arcos y fachadas
## recortadas contra la roca. Los materiales son piedra volcánica, tezontle, concreto, corten y cal.
##
## `frame` coloca lo que se arma en el mundo; cada método recibe medidas locales con el frente en
## +Z. Todo es fachada: detrás de los vidrios no hay cuartos.

const SB := "res://assets/isla_brasa/superficies/"
## Metros que cubre una repetición de cada textura propia
const METROS := {"basalto": 3.0, "seco": 4.4, "tezontle": 2.6, "hormigon": 4.8, "corten": 3.6, "adoquin": 3.4,
	"corte": 7.0, "escoria": 3.2, "picon": 3.4}
## Las piedras de Poly Haven son oscuras: se aclaran para que el tinte de cada muro se note
const BRILLO := {"basalto": Color(1.7, 1.75, 1.85), "seco": Color(1.0, 1.22, 1.7), "tezontle": Color(1.15, 0.92, 1.0),
	"hormigon": Color(1.45, 1.45, 1.45), "corten": Color(0.95, 0.95, 1.1), "adoquin": Color(1.6, 1.6, 1.65),
	"corte": Color(0.95, 0.72, 0.68), "escoria": Color(1.35, 1.2, 1.15), "picon": Color(1.0, 0.98, 1.03)}

## Materiales de IslaTaller que usa esta isla
const HEREDADOS := ["aplanado", "pintura", "metal", "tablas", "tablas_viejas", "tejamanil", "pizarra", "pizarra_escama", "teja_negra",
	"lamina_clara", "lamina_galvanizada", "lamina_oxidada", "piedra", "sillar", "ladrillo", "concreto", "vidrio_a", "vidrio_b", "vidrio_c"]

const W := Color.WHITE
const CAL := Color("f4efe4")
const CENIZA := Color("8f8b88")
const NEGRO := Color("4a4848")
const HIERRO := Color("24262a")
const VERDE := Color("2f5d46")
const MADERA := Color("8a5a38")

static var accents: Array[StandardMaterial3D] = []

var frame := Transform3D.IDENTITY
var solids: Array[Array] = []


## Registra los materiales de la isla junto a los de IslaTaller, una sola vez
static func prepare() -> void:
	if _materials.has("basalto"):
		return
	for name: String in METROS:
		var m := StandardMaterial3D.new()
		m.resource_name = "brasa_" + name
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.albedo_texture = load(SB + name + "_diff.jpg")
		m.albedo_color = BRILLO[name]
		# Los suelos de la ladera solo traen color
		if ResourceLoader.exists(SB + name + "_nor.jpg"):
			m.normal_enabled = true
			m.normal_texture = load(SB + name + "_nor.jpg")
			m.normal_scale = 1.0
		m.roughness = 0.9
		if name == "corten":
			m.roughness = 0.7
			m.metallic = 0.25
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_materials[name] = m
	for name: String in ["luz_ambar", "luz_lava", "luz_agua", "luz_roja"]:
		var m := StandardMaterial3D.new()
		var tint: Color = {"luz_ambar": Color("ffc471"), "luz_lava": Color("ff5a1c"), "luz_agua": Color("5fe0d2"), "luz_roja": Color("ff3b30")}[name]
		m.albedo_color = tint
		m.emission_enabled = true
		m.emission = tint
		m.emission_energy_multiplier = 1.6
		_materials[name] = m
		if name == "luz_ambar" or name == "luz_agua":
			accents.append(m)
	var falls := ShaderMaterial.new()
	falls.shader = preload("res://shaders/brasa_cascada.gdshader")
	_materials["lava_viva"] = falls
	# El mismo asfalto de las carreteras de la isla, para el puente
	var road := StandardMaterial3D.new()
	road.albedo_texture = load("res://assets/isla/edificios/T_Concrete_Asphalt_BaseColor.png")
	road.vertex_color_use_as_albedo = true
	road.vertex_color_is_srgb = true
	road.roughness = 0.9
	road.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_materials["asfalto"] = road
	# Ventana encendida: el mismo cuarto pintado de las otras islas, con luz propia
	var warm := StandardMaterial3D.new()
	warm.albedo_texture = load(EDI + "T_lit_interior_1.png")
	warm.emission_enabled = true
	warm.emission_texture = warm.albedo_texture
	warm.emission = Color("ffb35c")
	warm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	warm.roughness = 0.2
	_materials["ventana_viva"] = warm
	accents.append(warm)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("1b2a30")
	dark.roughness = 0.08
	dark.metallic = 0.55
	_materials["cristal"] = dark
	var water := StandardMaterial3D.new()
	water.albedo_color = Color("2fb6ad")
	water.emission_enabled = true
	water.emission = Color("14756f")
	water.emission_energy_multiplier = 0.25
	water.roughness = 0.05
	water.metallic = 0.2
	_materials["alberca"] = water
	var leaf := StandardMaterial3D.new()
	leaf.vertex_color_use_as_albedo = true
	leaf.vertex_color_is_srgb = true
	leaf.roughness = 0.8
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials["hoja"] = leaf
	# Los heredados también se crean ya: después los leen a la vez el hilo que arma la isla y el
	# principal, y el diccionario no debe cambiar en ese momento
	for name: String in HEREDADOS:
		material(name)


func _tile(m: String) -> Vector2:
	if m == "asfalto":
		return Vector2.ONE * 7.0
	if METROS.has(m):
		return Vector2.ONE * float(METROS[m])
	return super(m)


# --- Caras y mallas ----------------------------------------------------------------------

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
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	if uv_box:
		for p: Vector3 in pts:
			var q := Vector2(p.dot(u_axis), p.dot(v_axis))
			lo = lo.min(q)
			hi = hi.max(q)
	var world_n := frame.basis * n
	for i in range(1, pts.size() - 1):
		var tri: Array = [a, pts[i], pts[i + 1]] if not flip else [a, pts[i + 1], pts[i]]
		for p: Vector3 in tri:
			st.set_color(color)
			st.set_normal(world_n)
			if uv_box:
				var q := Vector2(p.dot(u_axis), p.dot(v_axis))
				st.set_uv(Vector2((q.x - lo.x) / maxf(hi.x - lo.x, 0.01), 1.0 - (q.y - lo.y) / maxf(hi.y - lo.y, 0.01)))
			else:
				var r := p - origin
				st.set_uv(Vector2(r.dot(u_axis) / tile.x, -r.dot(v_axis) / tile.y))
			st.add_vertex(frame * p)


## Superficie curva a partir de renglones de puntos, con normales suaves. La cara visible mira
## lejos de `inner`; sin él, lejos del centro de la figura.
func sheet(m: String, rows: Array, color: Color, inner := Vector3.INF, both := false) -> void:
	var rn := rows.size()
	var cn: int = rows[0].size()
	var closed: bool = (rows[rn / 2][0] as Vector3).distance_to(rows[rn / 2][cn - 1]) < 0.001
	var hub := inner
	if hub == Vector3.INF:
		hub = Vector3.ZERO
		for row: Array in rows:
			for p: Vector3 in row:
				hub += p
		hub /= float(rn * cn)
	var normals := []
	var lean := 0.0
	for r in rn:
		var line := []
		for c in cn:
			var left: Vector3 = rows[r][c - 1] if c > 0 else (rows[r][cn - 2] if closed else rows[r][c])
			var right: Vector3 = rows[r][c + 1] if c < cn - 1 else (rows[r][1] if closed else rows[r][c])
			var up: Vector3 = rows[mini(r + 1, rn - 1)][c]
			var down: Vector3 = rows[maxi(r - 1, 0)][c]
			var n := (right - left).cross(up - down)
			if n.length_squared() < 0.0000001:
				# Punta de una cúpula o de un cono
				n = (rows[r][c] as Vector3) - hub
				if r > 0 and r == rn - 1 or r == 0:
					n = Vector3(0, signf(n.y) if absf(n.y) > 0.001 else 1.0, 0)
				line.append([n.normalized()])
				continue
			n = n.normalized()
			lean += n.dot((rows[r][c] as Vector3) - hub)
			line.append(n)
		normals.append(line)
	var sign := 1.0 if lean >= 0.0 else -1.0
	for r in rn:
		for c in cn:
			var n: Variant = normals[r][c]
			normals[r][c] = (n[0] as Vector3) if n is Array else (n as Vector3) * sign
	var tile := _tile(m)
	var st := _st(m)
	var us := [0.0]
	var mid: Array = rows[rn / 2]
	for c in range(1, cn):
		us.append(float(us[c - 1]) + (mid[c] as Vector3).distance_to(mid[c - 1]))
	var v := 0.0
	for r in rn - 1:
		var next := v + (rows[r][0] as Vector3).distance_to(rows[r + 1][0])
		for c in cn - 1:
			var quad := [[r, c, v], [r, c + 1, v], [r + 1, c + 1, next], [r + 1, c, next]]
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				var p0: Vector3 = rows[quad[tri[0]][0]][quad[tri[0]][1]]
				var p1: Vector3 = rows[quad[tri[1]][0]][quad[tri[1]][1]]
				var p2: Vector3 = rows[quad[tri[2]][0]][quad[tri[2]][1]]
				var cross := (p2 - p0).cross(p1 - p0)
				if cross.length_squared() < 0.0000001:
					continue
				var mean: Vector3 = normals[quad[tri[0]][0]][quad[tri[0]][1]] + normals[quad[tri[1]][0]][quad[tri[1]][1]] + normals[quad[tri[2]][0]][quad[tri[2]][1]]
				var order: Array = tri if cross.dot(mean) >= 0.0 else [tri[0], tri[2], tri[1]]
				for side in (2 if both else 1):
					for k: int in (order if side == 0 else [order[0], order[2], order[1]]):
						var q: Array = quad[k]
						st.set_color(color)
						st.set_normal(frame.basis * (normals[q[0]][q[1]] as Vector3) * (1.0 if side == 0 else -1.0))
						st.set_uv(Vector2(float(us[q[1]]) / tile.x, -float(q[2]) / tile.y))
						st.add_vertex(frame * (rows[q[0]][q[1]] as Vector3))
		v = next


## Cuerpo de revolución: `profile` son pares (radio, altura) de abajo hacia arriba
func revolve(m: String, center: Vector3, profile: Array, color: Color, segments := 24, from := 0.0, to := TAU, both := false) -> void:
	var rows := []
	for q: Vector2 in profile:
		var row := []
		for k in segments + 1:
			var a := lerpf(from, to, float(k) / segments)
			row.append(center + Vector3(cos(a) * q.x, q.y, sin(a) * q.x))
		rows.append(row)
	var mid := ((profile[0] as Vector2).y + (profile[-1] as Vector2).y) * 0.5
	sheet(m, rows, color, center + Vector3(0, mid, 0), both)


func shell(m: String, center: Vector3, radius: float, height: float, color: Color, segments := 24, from := 0.0, to := TAU) -> void:
	var profile := []
	var rings := maxi(4, segments / 4)
	for i in rings + 1:
		var a := PI * 0.5 * i / rings
		profile.append(Vector2(cos(a) * radius, sin(a) * height))
	revolve(m, center, profile, color, segments, from, to)


## Mata redonda con bultos, hojas que asoman en la orilla y más oscura abajo. Ocupa lo mismo que un `shell` y su azar
## sale del lugar donde está, así que no mueve el de quien la llama.
func mata(center: Vector3, radius: float, height: float, color: Color, lados := 7) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = hash(center.snapped(Vector3.ONE * 0.01)) + int(radius * 1000.0)
	var st := _st("hoja")
	var fase := azar.randf() * TAU
	var en := func(sube: float, a: float, k: float) -> Vector3:
		var d := k * (1.0 + 0.1 * sin(3.0 * a + fase) + 0.07 * sin(2.0 * a - fase * 2.0 + sube * 3.0))
		return center + Vector3(cos(a) * cos(sube) * radius * d, sin(sube) * height * (d if sube < 1.3 else 1.0), sin(a) * cos(sube) * radius * d)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, plana := Vector3.ZERO) -> void:
		var fuera := (a + b + c) / 3.0 - center
		var orden := [a, c, b] if (b - a).cross(c - a).dot(fuera if plana.is_zero_approx() else plana) > 0.0 else [a, b, c]
		for p: Vector3 in orden:
			var alto := clampf((p.y - center.y) / height, -0.4, 1.0)
			st.set_color(color.darkened(0.3 * (1.0 - alto)) if alto < 0.55 else color.lightened((alto - 0.55) * 0.28))
			st.set_normal((frame.basis * ((p - center) / Vector3(radius, height, radius) if plana.is_zero_approx() else plana)).normalized())
			st.set_uv(Vector2.ZERO)
			st.add_vertex(frame * p)
	# Los anillos van corridos medio lado, para que no se noten gajos
	var anillos := [-0.45, 0.2, 0.75, 1.2]
	var filas := []
	for i in anillos.size():
		var fila := []
		for k in lados:
			fila.append(en.call(anillos[i], TAU * (k + 0.5 * (i % 2)) / lados + fase, azar.randf_range(0.93, 1.07)))
		filas.append(fila)
	var punta: Vector3 = center + Vector3.UP * height
	for i in filas.size():
		for k in lados:
			var j := (k + 1) % lados
			if i == filas.size() - 1:
				tri.call(filas[i][k], filas[i][j], punta)
			elif i % 2 == 0:
				tri.call(filas[i][k], filas[i][j], filas[i + 1][k])
				tri.call(filas[i][j], filas[i + 1][j], filas[i + 1][k])
			else:
				tri.call(filas[i][k], filas[i][j], filas[i + 1][j])
				tri.call(filas[i][k], filas[i + 1][j], filas[i + 1][k])
	var largo := clampf(radius * 0.42, 0.09, 0.34)
	for k in lados * 2:
		var sube := azar.randf_range(-0.2, 1.25)
		var a := azar.randf() * TAU
		var pie: Vector3 = en.call(sube, a, 0.94)
		var sale := ((pie - center) / Vector3(radius, height, radius)).normalized()
		var lado := sale.cross(Vector3(azar.randf_range(-1, 1), azar.randf_range(-1, 1), azar.randf_range(-1, 1))).normalized()
		var hacia := (sale * 0.7 + lado * 0.8 + Vector3.UP * 0.25).normalized() * largo * azar.randf_range(0.8, 1.25)
		var ancho := hacia.cross(sale).normalized() * largo * 0.36
		tri.call(pie + ancho, pie + hacia, pie - ancho, sale)


## Tubo que sigue un camino de puntos
func tube(m: String, path: Array, radius: float, color: Color, sides := 8) -> void:
	var rows := []
	for i in path.size():
		var p: Vector3 = path[i]
		var ahead: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var side := ahead.cross(Vector3.UP)
		if side.length() < 0.1:
			side = Vector3.RIGHT
			if i > 0 and i < path.size() - 1:
				side = ((path[i + 1] as Vector3) - (path[i - 1] as Vector3)).cross(Vector3.BACK).normalized()
		side = side.normalized()
		var up := side.cross(ahead).normalized()
		var row := []
		for k in sides + 1:
			var a := TAU * k / sides
			row.append(p + (side * cos(a) + up * sin(a)) * radius)
		rows.append(row)
	# Cada tramo por su lado: un tubo que da vuelta no tiene un solo centro
	for i in rows.size() - 1:
		sheet(m, [rows[i], rows[i + 1]], color, ((path[i] as Vector3) + (path[i + 1] as Vector3)) * 0.5)


func beam(m: String, a: Vector3, b: Vector3, thick: float, color: Color, deep := 0.0) -> void:
	var dir := b - a
	var up := Vector3.RIGHT if absf(dir.normalized().y) > 0.98 else Vector3.UP
	box(m, (a + b) * 0.5, Vector3(thick, deep if deep > 0.0 else thick, dir.length()), color, Basis.looking_at(dir, up), false)


## Bóveda de cañón a lo largo de Z, con sus dos tímpanos
func vault(m: String, x: float, y: float, z0: float, z1: float, half: float, rise: float, color: Color, end_m := "", end_color := W, thick := 0.0, segments := 14) -> void:
	var rows := []
	for z: float in [z0, z1]:
		var row := []
		for k in segments + 1:
			var a := PI * k / segments
			row.append(Vector3(x - cos(a) * half, y + sin(a) * rise, z))
		rows.append(row)
	sheet(m, rows, color, Vector3(x, y - 0.5, (z0 + z1) * 0.5))
	for i in 2:
		var out := Vector3.BACK if (i == 0) == (z0 > z1) else Vector3.FORWARD
		if end_m != "":
			face(end_m, rows[i], end_color, out)
		if thick > 0.0:
			# Canto del cascarón, para que la bóveda se lea con grueso
			for k in segments:
				var p: Vector3 = rows[i][k]
				var q: Vector3 = rows[i][k + 1]
				var c := Vector3(x, y, p.z)
				var s := (half + thick) / half
				face(m, [p, q, c + (q - c) * s, c + (p - c) * s], color, out)


## Muros de una planta cualquiera (puntos x, z), con su losa arriba si se pide
func extrude(m: String, plan: PackedVector2Array, y0: float, y1: float, color: Color, top := "", top_color := W, bottom := false) -> void:
	var area := 0.0
	var n := plan.size()
	for i in n:
		area += plan[i].cross(plan[(i + 1) % n])
	for i in n:
		var a := plan[i]
		var b := plan[(i + 1) % n]
		var out := Vector2(b.y - a.y, a.x - b.x) * signf(area)
		face(m, [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)], color, Vector3(out.x, 0, out.y))
	if top == "" and not bottom:
		return
	var tris := Geometry2D.triangulate_polygon(plan)
	for i in range(0, tris.size(), 3):
		var pts := []
		for k in 3:
			pts.append(plan[tris[i + k]])
		if top != "":
			face(top, pts.map(func(q: Vector2) -> Vector3: return Vector3(q.x, y1, q.y)), top_color, Vector3.UP)
		if bottom:
			face(m, pts.map(func(q: Vector2) -> Vector3: return Vector3(q.x, y0, q.y)), color.darkened(0.25), Vector3.DOWN)


## Silueta recortada en el plano de la fachada (puntos x, y), con grueso de z0 a z1
func cutout(m: String, outline: PackedVector2Array, z0: float, z1: float, color: Color, edge_m := "", edge_color := W) -> void:
	var tris := Geometry2D.triangulate_polygon(outline)
	for i in range(0, tris.size(), 3):
		var pts := []
		for k in 3:
			var q := outline[tris[i + k]]
			pts.append(Vector3(q.x, q.y, z1))
		face(m, pts, color, Vector3.BACK)
	var area := 0.0
	var n := outline.size()
	for i in n:
		area += outline[i].cross(outline[(i + 1) % n])
	for i in n:
		var a := outline[i]
		var b := outline[(i + 1) % n]
		var out := Vector2(b.y - a.y, a.x - b.x) * signf(area)
		if absf(a.y) < 0.01 and absf(b.y) < 0.01:
			continue
		face(edge_m if edge_m != "" else m, [Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1)], edge_color if edge_m != "" else color, Vector3(out.x, out.y, 0))


## Franja de cristal que sigue una línea en planta, con parteluces en cada quiebre
func glazing(line: PackedVector2Array, y0: float, y1: float, center: Vector2, inward: bool, glass: String, bar_m: String, bar: Color, every := 1, lit := 0) -> void:
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var out := (a + b) * 0.5 - center
		if inward:
			out = -out
		var n := Vector2(b.y - a.y, a.x - b.x).normalized()
		if n.dot(out) < 0.0:
			n = -n
		var o := Vector3(n.x, 0, n.y)
		var g := "ventana_viva" if lit > 0 and (i * 7 + int(y0 * 3.0)) % lit == 0 else glass
		face(g, [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)], W, o, Vector3.ZERO, true)
		if i % every == 0:
			box(bar_m, Vector3(a.x, (y0 + y1) * 0.5, a.y) + o * 0.1, Vector3(0.12, y1 - y0, 0.3), bar, Basis(Vector3.UP.cross(o), Vector3.UP, o))


# --- Piezas ------------------------------------------------------------------------------

func solid(center: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	solids.append([size, frame * Transform3D(basis, center)])


## Colisión con la forma de un casco convexo: para plantas que una caja no sigue
func casco(points: Array) -> void:
	solids.append([PackedVector3Array(points), frame])


## Casco de una planta (puntos x, z) entre dos alturas
func prisma(plan: PackedVector2Array, y0: float, y1: float) -> void:
	var points := []
	for q in plan:
		points.append(Vector3(q.x, y0, q.y))
		points.append(Vector3(q.x, y1, q.y))
	casco(points)


## Viga que también estorba el paso
func viga(m: String, a: Vector3, b: Vector3, thick: float, color: Color, deep := 0.0) -> void:
	beam(m, a, b, thick, color, deep)
	var dir := b - a
	solid((a + b) * 0.5, Vector3(thick, deep if deep > 0.0 else thick, dir.length()), Basis.looking_at(dir, Vector3.RIGHT if absf(dir.normalized().y) > 0.98 else Vector3.UP))


func block(m: String, center: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
	box(m, center, size, color, basis)
	solid(center, size, basis)


func disc(center: Vector3, radius: float, segments := 24) -> PackedVector2Array:
	var plan := PackedVector2Array()
	for k in segments:
		plan.append(Vector2(center.x, center.z) + Vector2.from_angle(TAU * k / segments) * radius)
	return plan


## Sector de corona circular en planta, alrededor del origen local
static func sector(a0: float, a1: float, r0: float, r1: float, steps: int) -> PackedVector2Array:
	var plan := PackedVector2Array()
	for k in steps + 1:
		plan.append(Vector2.from_angle(lerpf(a0, a1, float(k) / steps)) * r0)
	for k in range(steps, -1, -1):
		plan.append(Vector2.from_angle(lerpf(a0, a1, float(k) / steps)) * r1)
	return plan


static func arc(a0: float, a1: float, r: float, steps: int, center := Vector2.ZERO) -> PackedVector2Array:
	var line := PackedVector2Array()
	for k in steps + 1:
		line.append(center + Vector2.from_angle(lerpf(a0, a1, float(k) / steps)) * r)
	return line


## Volumen de azotea hundida: muros, pretil con canto y piso de la azotea
func cube(m: String, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, color: Color, lip := 0.24, lip_m := "", lip_color := W) -> void:
	var c := Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5)
	var wide := absf(x1 - x0)
	var deep := absf(z1 - z0)
	var zf := maxf(z0, z1)
	var zb := minf(z0, z1)
	wall(m, Vector3(x0, 0, zf), Vector3(x1, 0, zf), y0, y1, color, Vector3.BACK)
	wall(m, Vector3(x0, 0, zb), Vector3(x1, 0, zb), y0, y1, color, Vector3.FORWARD)
	wall(m, Vector3(x0, 0, zf), Vector3(x0, 0, zb), y0, y1, color, Vector3.LEFT)
	wall(m, Vector3(x1, 0, zf), Vector3(x1, 0, zb), y0, y1, color, Vector3.RIGHT)
	face("hormigon", [Vector3(x0, y1 - 0.35, zf), Vector3(x1, y1 - 0.35, zf), Vector3(x1, y1 - 0.35, zb), Vector3(x0, y1 - 0.35, zb)], Color(0.62, 0.6, 0.58), Vector3.UP)
	var lm := lip_m if lip_m != "" else m
	var lc := lip_color if lip_m != "" else color
	for z: float in [zf - lip * 0.5, zb + lip * 0.5]:
		box(lm, Vector3(c.x, y1 - 0.15, z), Vector3(wide + 0.04, 0.5, lip + 0.04), lc)
	for x: float in [x0 + lip * 0.5, x1 - lip * 0.5]:
		box(lm, Vector3(x, y1 - 0.15, c.z), Vector3(lip + 0.04, 0.5, deep + 0.04), lc)
	solid(Vector3(c.x, (y0 + y1) * 0.5, c.z), Vector3(wide, y1 - y0, deep))


## Contorno de un vano con remate de medio punto, centrado en x con la base en y
static func arch_line(x: float, y: float, w: float, h: float, segments := 10) -> PackedVector2Array:
	var line := PackedVector2Array([Vector2(x - w * 0.5, y)])
	var spring := h - w * 0.5
	for k in segments + 1:
		var a := PI - PI * k / segments
		line.append(Vector2(x + cos(a) * w * 0.5, y + spring + sin(a) * w * 0.5))
	line.append(Vector2(x + w * 0.5, y))
	return line


## Vano sobre un muro. `at` es el centro de su base; `kind`: caja, arco, ojo, postigo o celosia
func opening(at: Vector3, along: Vector3, out: Vector3, w: float, h: float, kind: String, glass: String, trim_m: String, trim: Color, wood := VERDE) -> void:
	var basis := Basis(along, Vector3.UP, out)
	var put := func(p: Vector3) -> Vector3: return at + basis * p
	match kind:
		"arco":
			var line := arch_line(0.0, 0.0, w, h)
			face(glass, Array(line).map(func(q: Vector2) -> Vector3: return put.call(Vector3(q.x, q.y, 0.04))), W, out, Vector3.ZERO, true)
			var c := Vector2(0, h - w * 0.5)
			for i in line.size() - 1:
				var a := line[i]
				var b := line[i + 1]
				var mid := (a + b) * 0.5
				var n := (mid - c).normalized() if mid.y > c.y else Vector2(signf(mid.x), 0)
				var dir := (b - a).normalized()
				var turned := basis * Basis(Vector3(dir.x, dir.y, 0), Vector3(n.x, n.y, 0), Vector3(dir.x, dir.y, 0).cross(Vector3(n.x, n.y, 0)))
				box(trim_m, put.call(Vector3(mid.x + n.x * 0.11, mid.y + n.y * 0.11, 0.1)), Vector3(a.distance_to(b) + 0.05, 0.22, 0.28), trim, turned, false)
			box("pintura", put.call(Vector3(0, h * 0.5, 0.07)), Vector3(0.07, h, 0.07), wood, basis)
			box("pintura", put.call(Vector3(0, h - w * 0.5, 0.07)), Vector3(w, 0.07, 0.07), wood, basis)
		"ojo":
			var ring := []
			for k in 16:
				var a := TAU * k / 16.0
				ring.append(put.call(Vector3(cos(a) * w * 0.5, h * 0.5 + sin(a) * w * 0.5, 0.05)))
				var b := a + PI / 16.0
				box(trim_m, put.call(Vector3(cos(b) * (w * 0.5 + 0.07), h * 0.5 + sin(b) * (w * 0.5 + 0.07), 0.1)), Vector3(0.18, w * 0.21, 0.26), trim, basis * Basis(Vector3.BACK, b), false)
			face(glass, ring, W, out, Vector3.ZERO, true)
		_:
			face(glass, [put.call(Vector3(-w * 0.5, 0, 0.04)), put.call(Vector3(w * 0.5, 0, 0.04)), put.call(Vector3(w * 0.5, h, 0.04)), put.call(Vector3(-w * 0.5, h, 0.04))], W, out, Vector3.ZERO, true)
			var t := 0.2 if kind == "caja" else 0.1
			var deep := 0.5 if kind == "caja" else 0.18
			for s: float in [-1.0, 1.0]:
				box(trim_m, put.call(Vector3(s * (w + t) * 0.5, h * 0.5, deep * 0.5)), Vector3(t, h + t * 2.0, deep), trim, basis, false)
			box(trim_m, put.call(Vector3(0, h + t * 0.5, deep * 0.5)), Vector3(w + 0.02, t, deep), trim, basis, false)
			box(trim_m, put.call(Vector3(0, -t * 0.5, deep * 0.5)), Vector3(w + 0.02, t, deep), trim, basis, false)
			if kind == "postigo":
				for s: float in [-1.0, 1.0]:
					box("pintura", put.call(Vector3(s * (w * 0.75 + 0.14), h * 0.5, 0.06)), Vector3(w * 0.48, h + 0.1, 0.07), wood, basis)
				box("pintura", put.call(Vector3(0, h * 0.5, 0.07)), Vector3(0.07, h, 0.06), wood, basis)
			elif kind == "celosia":
				var bars := maxi(3, int(h / 0.2))
				for k in bars:
					box("pintura", put.call(Vector3(0, h * (k + 0.5) / bars, 0.12)), Vector3(w, 0.09, 0.07), wood, basis * Basis(Vector3.RIGHT, 0.5), false)


func door(at: Vector3, along: Vector3, out: Vector3, w: float, h: float, color: Color, arched: bool, trim_m: String, trim: Color) -> void:
	var basis := Basis(along, Vector3.UP, out)
	var line := arch_line(0.0, 0.0, w, h) if arched else PackedVector2Array([Vector2(-w * 0.5, 0), Vector2(-w * 0.5, h), Vector2(w * 0.5, h), Vector2(w * 0.5, 0)])
	face("tablas_viejas", Array(line).map(func(q: Vector2) -> Vector3: return at + basis * Vector3(q.x, q.y, 0.05)), color.lightened(0.15), out)
	for k in 3:
		box("metal", at + basis * Vector3(0, h * (0.18 + 0.27 * k), 0.07), Vector3(w * 0.92, 0.07, 0.05), HIERRO, basis)
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var dir := (b - a).normalized()
		var n := Vector2(-dir.y, dir.x)
		if n.dot((a + b) * 0.5 - Vector2(0, h * 0.4)) < 0.0:
			n = -n
		var turned := basis * Basis(Vector3(dir.x, dir.y, 0), Vector3(n.x, n.y, 0), Vector3(dir.x, dir.y, 0).cross(Vector3(n.x, n.y, 0)))
		var mid := (a + b) * 0.5 + n * 0.12
		box(trim_m, at + basis * Vector3(mid.x, mid.y, 0.12), Vector3(a.distance_to(b) + 0.06, 0.24, 0.3), trim, turned, false)


## Escalera maciza de `a` (abajo) a `b` (arriba) con su rampa de colisión
func stairs(a: Vector3, b: Vector3, width: float, m: String, color: Color, base_y := INF) -> void:
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var rise := b.y - a.y
	var count := maxi(2, roundi(rise / 0.2))
	var run := flat.length() / count
	var dir := flat.normalized()
	var basis := Basis(Vector3.UP.cross(dir), Vector3.UP, dir)
	for i in count:
		var top := a.y + rise * (i + 1) / count
		var low := (a.y if base_y == INF else base_y) if base_y != INF else maxf(a.y, top - 1.1)
		box(m, Vector3(a.x, (top + low) * 0.5, a.z) + dir * run * (i + 0.5), Vector3(width, top - low, run + 0.02), color, basis, false)
	var slope := b - a
	solid((a + b) * 0.5 + Vector3(0, -0.08, 0), Vector3(width, 0.2, slope.length()), Basis.looking_at(slope, Vector3.UP))
	if base_y != INF:
		# Las de base maciza tampoco se atraviesan de lado
		var across := basis.x * width * 0.5
		var wedge := []
		for s: float in [-1.0, 1.0]:
			wedge.append_array([Vector3(a.x, base_y, a.z) + across * s, Vector3(b.x, base_y, b.z) + across * s, Vector3(b.x, b.y - 0.2, b.z) + across * s, Vector3(a.x, maxf(base_y + 0.02, a.y - 0.2), a.z) + across * s])
		casco(wedge)


func railing(path: Array, height: float, color: Color, gap := 1.6, m := "metal") -> void:
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var length := a.distance_to(b)
		if length < 0.05:
			continue
		for y: float in [height, height * 0.5]:
			beam(m, a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.06, color)
		var posts := maxi(1, int(length / gap))
		for k in posts:
			box(m, a.lerp(b, float(k) / posts) + Vector3(0, height * 0.5, 0), Vector3(0.07, height, 0.07), color)
		solid((a + b) * 0.5 + Vector3(0, height * 0.5, 0), Vector3(0.1, height, length), Basis.looking_at(Vector3(b.x - a.x, 0, b.z - a.z), Vector3.UP) if Vector2(b.x - a.x, b.z - a.z).length() > 0.05 else Basis.IDENTITY)


static var _letters := {}

func sign_text(words: String, at: Vector3, size: float, m: String, color: Color, basis := Basis.IDENTITY, depth := 0.12) -> void:
	var id := "%s|%s|%s" % [words, size, depth]
	if not _letters.has(id):
		var t := TextMesh.new()
		t.text = words
		t.font = load("res://assets/fonts/barlow-condensed.ttf")
		t.font_size = 64
		t.pixel_size = size / 64.0
		t.depth = depth
		t.curve_step = 3.0
		_letters[id] = t
	var arrays: Array = (_letters[id] as TextMesh).get_mesh_arrays()
	var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var ids: Variant = arrays[Mesh.ARRAY_INDEX]
	var st := _st(m)
	var count: int = (ids as PackedInt32Array).size() if ids != null and (ids as PackedInt32Array).size() > 0 else vs.size()
	var full := frame * Transform3D(basis, at)
	for i in count:
		var k: int = ids[i] if ids != null and (ids as PackedInt32Array).size() > 0 else i
		st.set_color(color)
		st.set_normal(full.basis * ns[k])
		st.set_uv(Vector2(vs[k].x, vs[k].y))
		st.add_vertex(full * vs[k])


## Junta lo armado en una malla y un cuerpo sólido bajo `parent`. La malla se arma aquí mismo,
## en el hilo que llama; los nodos se crean cuando `parent` les da turno en el hilo principal.
func raise(parent: Node3D, distance := 320.0, shadows := true) -> void:
	var mesh := commit()
	var boxes := solids.duplicate()
	tools.clear()
	order.clear()
	solids.clear()
	var place := func() -> void:
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.visibility_range_end = distance
		instance.visibility_range_end_margin = 14.0
		if not shadows:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(instance)
		if boxes.is_empty():
			return
		var body := StaticBody3D.new()
		for item: Array in boxes:
			var collider := CollisionShape3D.new()
			if item[0] is PackedVector3Array:
				var hull := ConvexPolygonShape3D.new()
				hull.points = item[0]
				collider.shape = hull
			else:
				var shape := BoxShape3D.new()
				shape.size = (item[0] as Vector3).abs()
				collider.shape = shape
			collider.transform = item[1]
			body.add_child(collider)
		parent.add_child(body)
	if parent.has_method("en_turno"):
		parent.call("en_turno", place)
	else:
		place.call()
