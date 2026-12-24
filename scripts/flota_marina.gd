extends RefCounted

const TIPOS := ["brisa", "coral", "fondeo", "bahia"]

static func colocar(padre: Node3D, barco: String, sitio: Transform3D, alcance: float) -> void:
	var pieza := MeshInstance3D.new()
	pieza.mesh = load("res://assets/flota/" + barco + ".res")
	pieza.transform = sitio
	pieza.visibility_range_end = alcance
	pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(pieza)


static func amarre(padre: Node3D, g: GeoBatch, sitio: Transform3D, fila: int, lugar: int) -> void:
	sitio.origin.y += .105
	var tipo: int = [[0,1,2,3], [2,0,3,1], [1,3,2,0]][fila][lugar]
	var rumbo := PI * (0.5 if (fila + lugar) % 3 else -0.5)
	sitio.basis = Basis(Vector3.UP, rumbo)
	colocar(padre, TIPOS[tipo], sitio, 280.0)
	g.collider_box(Vector3(6.6, 1.3, 2.48), sitio.translated_local(Vector3(-.34, .27, 0)))


static func lanchas(padre: Node3D, centro: Vector2, nivel: float, rng: RandomNumberGenerator, abierta: bool) -> void:
	# El muelle mide 3.6 m de ancho. Se amarran por el costado, fuera del entablado.
	for i in 3:
		for j in 3:
			if i == 2 and j > 0:
				continue
			var p := Vector3(centro.x - 23 + i * 22 - 3.65, nivel, centro.y - 32 + j * 9.4)
			var rumbo := PI * (0.5 if j % 2 else -0.5) + rng.randf_range(-.1, .1)
			colocar(padre, "toldo" if (i+j)%2 else "panga", Transform3D(Basis(Vector3.UP, rumbo), p), 220.0)
	var libre := Vector3(centro.x + (9 if abierta else -8), nivel, centro.y + (2 if abierta else 5))
	colocar(padre, "panga", Transform3D(Basis(Vector3.UP, .3), libre), 220.0)


static func crucero(padre: Node3D, g: GeoBatch) -> void:
	colocar(padre, "reina", Transform3D.IDENTITY, 540.0)
	g.collider_box(Vector3(48, 5.8, 12.7), Transform3D(Basis.IDENTITY, Vector3(-4, 2.3, 0)))
	g.collider_box(Vector3(6, 5.8, 8.2), Transform3D(Basis.IDENTITY, Vector3(23, 2.3, 0)))
	g.collider_box(Vector3(3, 5.8, 3.4), Transform3D(Basis.IDENTITY, Vector3(27.5, 2.3, 0)))
	for i in 4:
		var largo: float = [41.8, 39.1, 34.2, 29.8][i]
		var x: float = [1.6, 2.7, 2.85, 3.55][i]
		var centro := Vector3(x, 6.425 + i * 2.45, 0)
		g.collider_box(Vector3(largo, 2.45, 11.5 - .55 * i), Transform3D(Basis.IDENTITY, centro))
	g.collider_box(Vector3(5.6, 4.8, 3.9), Transform3D(Basis.IDENTITY, Vector3(-4.5, 17.4, 0)))


static func galeon(padre: Node3D, kits: KitBatch, centro: Vector2, nivel: float, abierta: bool) -> void:
	var sitio := Vector3(centro.x + (-18 if abierta else 23), nivel, centro.y + (8 if abierta else 12))
	colocar(padre, "galeon", Transform3D(Basis(Vector3.UP, PI), sitio), 440.0)
	kits.collider(Vector3(18.4, 4.7, 7.5), Transform3D(Basis.IDENTITY, sitio + Vector3(1.5, 1.57, 0)))
	kits.collider(Vector3(3.1, 4.9, 4.3), Transform3D(Basis.IDENTITY, sitio + Vector3(-9.25, 1.67, 0)))
	kits.collider(Vector3(6.2, 2.93, 6.44), Transform3D(Basis.IDENTITY, sitio + Vector3(9, 5.385, 0)))


## Los pilotes y cabos quedan fuera del paso. El tablero conserva su única caja lisa.
static func pantalan(g: GeoBatch, base: Transform3D, abierto: bool) -> void:
	var largo := 37.0 if abierto else 43.0
	var inicio := -16.0 if abierto else -21.5
	var madera := g.material(Color("b78258"))
	var sombra := g.material(Color("583f37"))
	var goma := g.material(Color("1d3541"))
	var marfil := g.material(Color("e9dfc5"))
	var cabo := g.material(Color("d7b887"))
	for i in int(largo * 2):
		var centro := base.translated_local(Vector3(0, .828, inicio + i * .5 + .25))
		g.box(Vector3(3.58, .026, .474), centro, madera if i%5 else g.material(Color("ac7952")))
	for lado: float in [-1, 1]:
		g.box(Vector3(.12, .16, largo), base.translated_local(Vector3(lado*1.81, .68, inicio + largo*.5)), sombra)
		for j in 5:
			var z := inicio + .48 + (largo - .96) * j * .25
			var p := base.translated_local(Vector3(lado*1.89, 0, z))
			g.cyl(.16, .16, 2.25, p, sombra, 8)
			g.cyl(.18, .18, .19, p.translated_local(Vector3.UP*1.22), marfil, 8)
			g.cyl(.235, .235, .38, p.translated_local(Vector3.UP*.47), goma, 8)
			if lado < 0:
				continue
			var amarre := p.origin + Vector3.UP*.95
			if j < 4:
				var proa := base.origin + Vector3(5.52, 1.06, -13 + j*9.4 - 2.4)
				var tramo := proa - amarre
				var t := Transform3D(Basis.looking_at(tramo), (amarre + proa)*.5)
				g.box(Vector3(.036, .036, tramo.length()), t, cabo)
