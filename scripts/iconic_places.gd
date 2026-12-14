extends Node3D

## Lugares que dan carácter al centro y a la costa: el zócalo con su kiosco y la bandera,
## la parroquia frente a él, el mercado municipal y el faro sobre su peñasco.
## Todo está hecho con piezas simples juntadas en pocas mallas para que pese poco.

const TOP := CityGrid.SIDEWALK_Y
const FAR := 460.0

var _g := GeoBatch.new()


func build(specials: Array[Vector2], border: float) -> void:
	for center in specials:
		match CityGrid.special_kind(center):
			"zocalo":
				_zocalo(center)
			"parroquia":
				_parroquia(center)
			"mercado":
				_mercado(center)
		# Cada lugar va en su propia malla para que se descarte solo cuando no se ve
		_g.commit(self, FAR)
	_faro(border)
	_g.commit(self, 900.0)


func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


# ---------------------------------------------------------------- zócalo

func _zocalo(c: Vector2) -> void:
	var stone := _g.material(Color("cdbb9b"), 0.95)
	var border_stone := _g.material(Color("a8977a"), 0.95)
	var lawn := _g.material(Color("5f8a4a"), 1.0)
	var earth := _g.material(Color("6e5a43"), 1.0)
	_g.box(Vector3(31.6, 0.06, 31.6), _at(c.x, TOP + 0.03, c.y), stone)
	# Cuatro jardineras con laureles de la India en las esquinas, separadas por andadores
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var bx: float = c.x + sx * 10.0
			var bz: float = c.y + sz * 10.0
			_g.box(Vector3(9.6, 0.35, 9.6), _at(bx, TOP + 0.175, bz), border_stone, true)
			_g.box(Vector3(9.0, 0.06, 9.0), _at(bx, TOP + 0.36, bz), lawn)
			for t in [Vector2(-2.3, -2.3), Vector2(2.4, 2.1)]:
				_laurel(Vector3(bx + t.x * sx, TOP + 0.36, bz + t.y * sz), 0.9 + absf(t.x) * 0.05)
			_g.box(Vector3(1.4, 0.07, 1.4), _at(bx - sx * 3.2, TOP + 0.37, bz + sz * 3.0), earth)
	# Bancas de hierro alrededor del kiosco, mirando hacia él
	for i in range(8):
		var angle := TAU * (float(i) + 0.5) / 8.0
		var spot := Vector3(c.x + cos(angle) * 8.2, TOP, c.y + sin(angle) * 8.2)
		_iron_bench(Transform3D(Basis(Vector3.UP, -angle - PI * 0.5), spot))
	# Faroles de tres globos en las esquinas de los andadores
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_farol(Vector3(c.x + sx * 4.6, TOP, c.y + sz * 15.0))
			_farol(Vector3(c.x + sx * 15.0, TOP, c.y + sz * 4.6))
	_kiosco(Vector3(c.x, TOP, c.y))
	_asta(Vector3(c.x + 13.8, TOP, c.y - 13.8))


func _laurel(base: Vector3, size: float) -> void:
	var bark := _g.material(Color("5b4634"), 1.0)
	var leaves := _g.material(Color("3f6a34"), 1.0)
	var leaves_dark := _g.material(Color("355b2c"), 1.0)
	_g.cyl(0.22 * size, 0.32 * size, 2.6 * size, _at(base.x, base.y + 1.3 * size, base.z), bark, 7, true)
	# Copa recortada en forma redonda, como los podan en las plazas
	_g.sphere(2.4 * size, Transform3D(Basis.from_scale(Vector3(1.0, 0.8, 1.0)), base + Vector3(0, 3.9 * size, 0)), leaves, 9)
	_g.sphere(1.6 * size, _at(base.x + 1.1 * size, base.y + 4.6 * size, base.z - 0.6 * size), leaves_dark, 8)
	_g.sphere(1.5 * size, _at(base.x - 1.0 * size, base.y + 4.4 * size, base.z + 0.8 * size), leaves, 8)


func _iron_bench(where: Transform3D) -> void:
	var iron := _g.material(Color("2c3a33"), 0.6, 0.5)
	var wood := _g.material(Color("8a5a35"), 0.8)
	for side in [-0.75, 0.75]:
		_g.box(Vector3(0.08, 0.45, 0.5), where * _at(side, 0.225, 0.0), iron)
		_g.box(Vector3(0.08, 0.5, 0.06), where * _at(side, 0.7, 0.24), iron)
	for k in range(3):
		_g.box(Vector3(1.7, 0.04, 0.12), where * _at(0.0, 0.47, -0.16 + k * 0.15), wood)
	for k in range(2):
		_g.box(Vector3(1.7, 0.1, 0.04), where * _at(0.0, 0.66 + k * 0.2, 0.26), wood)
	_g.collider_box(Vector3(1.7, 0.9, 0.6), where * _at(0.0, 0.45, 0.0))


func _farol(base: Vector3) -> void:
	var iron := _g.material(Color("1f2826"), 0.55, 0.6)
	var glass := _g.material(Color("fff1c4"), 0.3, 0.0, 1.6)
	_g.cyl(0.12, 0.2, 0.5, _at(base.x, base.y + 0.25, base.z), iron, 8, true)
	_g.cyl(0.07, 0.09, 3.6, _at(base.x, base.y + 2.2, base.z), iron, 6)
	for k in range(3):
		var a := TAU * float(k) / 3.0
		var arm := Vector3(cos(a) * 0.45, 0.0, sin(a) * 0.45)
		_g.box(Vector3(0.9, 0.05, 0.05), Transform3D(Basis(Vector3.UP, -a), base + Vector3(0, 3.85, 0) + arm * 0.5), iron)
		_g.sphere(0.2, Transform3D(Basis.IDENTITY, base + Vector3(0, 4.05, 0) + arm), glass, 8)
	_g.sphere(0.2, _at(base.x, base.y + 4.3, base.z), glass, 8)


func _kiosco(base: Vector3) -> void:
	var cantera := _g.material(Color("d9c7a4"), 0.9)
	var step := _g.material(Color("b8a586"), 0.95)
	var green := _g.material(Color("2f5a48"), 0.55, 0.45)
	var roof := _g.material(Color("5c7d6a"), 0.5, 0.4)
	var gold := _g.material(Color("c8a24a"), 0.35, 0.7)
	var floor_tile := _g.material(Color("9e4f3a"), 0.85)
	# Base octagonal de cantera con dos escalones
	_g.cyl(5.3, 5.3, 0.35, _at(base.x, base.y + 0.175, base.z), step, 8, true)
	_g.cyl(4.6, 4.6, 0.9, _at(base.x, base.y + 0.8, base.z), cantera, 8, true)
	_g.cyl(4.45, 4.45, 0.04, _at(base.x, base.y + 1.27, base.z), floor_tile, 8)
	var deck := base.y + 1.25
	# Ocho columnas de hierro, barandal entre ellas salvo en la escalera
	var r := 4.05
	for i in range(8):
		var a := TAU * float(i) / 8.0 + TAU / 16.0
		var p := Vector3(base.x + cos(a) * r, 0.0, base.z + sin(a) * r)
		_g.cyl(0.11, 0.13, 3.4, _at(p.x, deck + 1.7, p.z), green, 6)
		_g.collider_box(Vector3(0.3, 3.4, 0.3), _at(p.x, deck + 1.7, p.z))
		_g.cyl(0.22, 0.11, 0.35, _at(p.x, deck + 3.25, p.z), green, 6)
		if i == 0:
			continue
		var a2 := TAU * float(i + 1) / 8.0 + TAU / 16.0
		var q := Vector3(base.x + cos(a2) * r, 0.0, base.z + sin(a2) * r)
		var mid := (p + q) * 0.5
		var span := p.distance_to(q)
		var yaw := atan2(-(q.z - p.z), q.x - p.x)
		for h in [0.45, 0.95]:
			_g.box(Vector3(span, 0.06, 0.06), Transform3D(Basis(Vector3.UP, yaw), Vector3(mid.x, deck + h, mid.z)), green)
		for k in range(6):
			var t := (float(k) + 0.5) / 6.0
			var post := p.lerp(q, t)
			_g.box(Vector3(0.03, 0.5, 0.03), _at(post.x, deck + 0.7, post.z), green)
		# Arco calado bajo el techo
		_g.box(Vector3(span, 0.28, 0.08), Transform3D(Basis(Vector3.UP, yaw), Vector3(mid.x, deck + 3.2, mid.z)), green)
	# Escalinata hacia el este, donde falta el barandal
	var stair_dir := TAU / 8.0
	for k in range(3):
		var d := 4.9 + float(k) * 0.45
		var spot := Vector3(base.x + cos(stair_dir) * d, base.y + 0.15 * float(3 - k), base.z + sin(stair_dir) * d)
		_g.box(Vector3(0.45, 0.3 * float(3 - k), 2.6), Transform3D(Basis(Vector3.UP, -stair_dir), spot), step, true)
	# Techo de lámina en forma de pabellón con remate dorado
	_g.cyl(4.9, 4.9, 0.18, _at(base.x, deck + 3.55, base.z), green, 8)
	_g.cyl(0.6, 4.75, 1.9, _at(base.x, deck + 4.6, base.z), roof, 8)
	_g.cyl(0.45, 0.6, 0.7, _at(base.x, deck + 5.9, base.z), green, 8)
	_g.dome(0.55, 0.5, _at(base.x, deck + 6.25, base.z), roof, 8)
	_g.sphere(0.16, _at(base.x, deck + 6.95, base.z), gold, 8)
	_g.cyl(0.03, 0.03, 0.8, _at(base.x, deck + 7.3, base.z), gold, 4)


func _asta(base: Vector3) -> void:
	var metal := _g.material(Color("c9ccc8"), 0.35, 0.8)
	var stone := _g.material(Color("b8a586"), 0.95)
	_g.box(Vector3(2.4, 0.6, 2.4), _at(base.x, base.y + 0.3, base.z), stone, true)
	_g.cyl(0.09, 0.16, 16.0, _at(base.x, base.y + 8.6, base.z), metal, 8, true)
	_g.sphere(0.2, _at(base.x, base.y + 16.7, base.z), _g.material(Color("c8a24a"), 0.35, 0.7), 8)
	# Bandera tricolor ondeando hacia el oeste, con el escudo al centro
	var colors := [Color("1f6b3a"), Color("f2efe6"), Color("b52a2e")]
	for k in range(3):
		var x := base.x - 0.95 - 1.8 * float(k)
		_g.box(Vector3(1.8, 3.2, 0.05), Transform3D(Basis(Vector3.UP, sin(float(k)) * 0.06), Vector3(x, base.y + 14.8, base.z + float(k) * 0.08)), _g.material(colors[k], 0.9))
	_g.cyl(0.45, 0.45, 0.07, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(base.x - 2.75, base.y + 14.8, base.z + 0.12)), _g.material(Color("8a6a36"), 0.9), 10)


# ---------------------------------------------------------------- parroquia

func _parroquia(c: Vector2) -> void:
	var wall := _g.material(Color("e6d2a6"), 0.95)
	var trim := _g.material(Color("c39a63"), 0.9)
	var dark := _g.material(Color("2b221c"), 1.0)
	var wood := _g.material(Color("5a3a22"), 0.8)
	var tile := _g.material(Color("2d6aa0"), 0.4, 0.2)
	var tile_gold := _g.material(Color("e2b23c"), 0.35, 0.3)
	var stone := _g.material(Color("cbb995"), 0.95)
	var iron := _g.material(Color("2a2a2a"), 0.5, 0.7)
	# La fachada ve al oriente, hacia el zócalo; el atrio queda entre ambos
	var front := c.x + 11.5
	var x0 := c.x - 15.5
	_g.box(Vector3(31.0, 0.06, 31.0), _at(c.x, TOP + 0.03, c.y), stone)
	# Nave principal con techo plano y pretil
	var nave_len := front - x0
	_g.box(Vector3(nave_len, 12.0, 13.0), _at(x0 + nave_len * 0.5, TOP + 6.0, c.y), wall, true)
	_g.box(Vector3(nave_len, 0.5, 13.4), _at(x0 + nave_len * 0.5, TOP + 12.25, c.y), trim)
	# Contrafuertes a los lados
	for k in range(5):
		var x := x0 + 2.0 + float(k) * 4.6
		for side in [-1.0, 1.0]:
			_g.box(Vector3(1.2, 10.0, 1.0), _at(x, TOP + 5.0, c.y + side * 7.0), trim)
			# Ventanas altas
			_g.box(Vector3(1.1, 2.6, 0.1), _at(x + 2.3, TOP + 8.2, c.y + side * 6.52), dark)
	# Crucero y cúpula de azulejo
	var cross_x := c.x - 5.0
	_g.box(Vector3(9.0, 12.0, 20.0), _at(cross_x, TOP + 6.0, c.y), wall, true)
	_g.box(Vector3(9.4, 0.5, 20.4), _at(cross_x, TOP + 12.25, c.y), trim)
	_g.cyl(4.6, 4.6, 3.4, _at(cross_x, TOP + 14.2, c.y), wall, 16)
	for k in range(8):
		var a := TAU * float(k) / 8.0
		_g.box(Vector3(0.12, 1.6, 0.9), Transform3D(Basis(Vector3.UP, -a), Vector3(cross_x + cos(a) * 4.58, TOP + 14.3, c.y + sin(a) * 4.58)), dark)
	_g.cyl(4.75, 4.75, 0.3, _at(cross_x, TOP + 16.05, c.y), trim, 16)
	_g.dome(4.6, 4.2, _at(cross_x, TOP + 16.2, c.y), tile, 16)
	_g.cyl(0.8, 0.9, 1.6, _at(cross_x, TOP + 21.0, c.y), wall, 8)
	_g.dome(0.95, 0.8, _at(cross_x, TOP + 21.8, c.y), tile_gold, 8)
	_cross(Vector3(cross_x, TOP + 22.6, c.y), 1.6, iron)
	# Fachada: cuerpo central más alto con remate curvo
	_g.box(Vector3(1.6, 15.5, 12.2), _at(front - 0.6, TOP + 7.75, c.y), wall, true)
	_g.cyl(3.4, 3.4, 1.6, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(front - 0.6, TOP + 15.4, c.y)), wall, 16)
	_g.box(Vector3(1.8, 0.4, 12.6), _at(front - 0.5, TOP + 6.6, c.y), trim)
	_g.box(Vector3(1.8, 0.4, 12.6), _at(front - 0.5, TOP + 11.8, c.y), trim)
	# Portada: puerta de madera bajo arco, columnas y ventana del coro
	_g.box(Vector3(0.3, 5.0, 3.4), _at(front + 0.25, TOP + 2.5, c.y), wood)
	_g.cyl(1.7, 1.7, 0.3, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(front + 0.25, TOP + 5.0, c.y)), wood, 12)
	_g.box(Vector3(0.6, 7.2, 5.4), _at(front + 0.05, TOP + 3.6, c.y), trim)
	for side in [-1.0, 1.0]:
		_g.cyl(0.32, 0.36, 6.2, _at(front + 0.5, TOP + 3.1, c.y + side * 2.6), stone, 10)
		_g.cyl(0.26, 0.3, 4.0, _at(front + 0.5, TOP + 8.8, c.y + side * 2.0), stone, 10)
	_g.cyl(1.2, 1.2, 0.3, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(front + 0.2, TOP + 9.2, c.y)), dark, 14)
	_g.torus(1.2, 1.5, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(front + 0.25, TOP + 9.2, c.y)), trim, 18)
	# Reloj en el remate
	_g.cyl(0.9, 0.9, 0.2, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(front + 0.25, TOP + 14.0, c.y)), _g.material(Color("f3ecd8"), 0.6), 14)
	_g.box(Vector3(0.05, 0.7, 0.08), _at(front + 0.37, TOP + 14.25, c.y), iron)
	_g.box(Vector3(0.05, 0.08, 0.55), _at(front + 0.37, TOP + 14.0, c.y + 0.22), iron)
	_cross(Vector3(front - 0.6, TOP + 18.8, c.y), 2.0, iron)
	# Dos campanarios
	for side in [-1.0, 1.0]:
		_campanario(Vector3(front - 1.9, TOP, c.y + side * 8.4), wall, trim, dark, tile, tile_gold, iron)
	# Atrio con barda baja y reja, y un par de laureles
	for side in [-1.0, 1.0]:
		_g.box(Vector3(0.5, 0.8, 9.5), _at(c.x + 15.0, TOP + 0.4, c.y + side * 10.3), stone, true)
		_g.box(Vector3(3.2, 0.8, 0.5), _at(c.x + 13.6, TOP + 0.4, c.y + side * 15.3), stone, true)
		_laurel(Vector3(c.x + 13.6, TOP, c.y + side * 11.5), 0.8)
	_farol(Vector3(c.x + 15.0, TOP + 0.8, c.y + 5.6))
	_farol(Vector3(c.x + 15.0, TOP + 0.8, c.y - 5.6))


func _campanario(base: Vector3, wall: String, trim: String, dark: String, tile: String, gold: String, iron: String) -> void:
	_g.box(Vector3(4.6, 15.0, 4.6), _at(base.x, base.y + 7.5, base.z), wall, true)
	_g.box(Vector3(5.0, 0.4, 5.0), _at(base.x, base.y + 15.2, base.z), trim)
	# Cuerpo de campanas abierto: cuatro pilares y el hueco oscuro con la campana
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_g.box(Vector3(1.0, 4.4, 1.0), _at(base.x + sx * 1.6, base.y + 17.6, base.z + sz * 1.6), wall)
	_g.box(Vector3(2.4, 3.6, 2.4), _at(base.x, base.y + 17.2, base.z), dark)
	_g.cyl(0.25, 0.75, 1.1, _at(base.x, base.y + 17.4, base.z), _g.material(Color("9c7a3c"), 0.35, 0.8), 10)
	_g.box(Vector3(4.4, 0.4, 4.4), _at(base.x, base.y + 19.9, base.z), trim)
	_g.cyl(1.5, 1.7, 1.0, _at(base.x, base.y + 20.6, base.z), wall, 8)
	_g.dome(1.7, 1.6, _at(base.x, base.y + 21.1, base.z), tile, 10)
	_g.sphere(0.25, _at(base.x, base.y + 22.85, base.z), gold, 8)
	_cross(Vector3(base.x, base.y + 23.1, base.z), 1.2, iron)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_g.sphere(0.3, _at(base.x + sx * 2.1, base.y + 20.4, base.z + sz * 2.1), gold, 6)


func _cross(base: Vector3, height: float, material: String) -> void:
	_g.box(Vector3(0.12, height, 0.12), _at(base.x, base.y + height * 0.5, base.z), material)
	_g.box(Vector3(0.12, 0.12, height * 0.55), _at(base.x, base.y + height * 0.7, base.z), material)


# ---------------------------------------------------------------- mercado

func _mercado(c: Vector2) -> void:
	var wall := _g.material(Color("dcae8f"), 0.95)
	var trim := _g.material(Color("f1e6cf"), 0.9)
	var dark := _g.material(Color("2d2620"), 1.0)
	var roof := _g.material(Color("8e8f88"), 0.55, 0.5)
	var floor_mat := _g.material(Color("bfb4a2"), 0.95)
	var steel := _g.material(Color("3e5a5a"), 0.5, 0.6)
	# La entrada principal ve al norte, hacia el zócalo
	var front := c.y - 13.0
	_g.box(Vector3(31.0, 0.06, 31.0), _at(c.x, TOP + 0.03, c.y), floor_mat)
	_g.box(Vector3(30.0, 7.0, 26.0), _at(c.x, TOP + 3.5, c.y + 0.5), wall, true)
	_g.box(Vector3(30.6, 0.5, 26.6), _at(c.x, TOP + 7.2, c.y + 0.5), trim)
	# Tres naves con techo de dos aguas de lámina y ventilas corridas
	for k in range(3):
		var x := c.x - 10.0 + float(k) * 10.0
		_g.prism(Vector3(10.4, 3.0, 26.6), _at(x, TOP + 8.95, c.y + 0.5), roof)
		_g.box(Vector3(2.0, 0.6, 26.0), _at(x, TOP + 10.6, c.y + 0.5), steel)
		_g.prism(Vector3(2.6, 0.7, 26.4), _at(x, TOP + 11.25, c.y + 0.5), roof)
	# Fachada con pórtico de arcos
	_g.box(Vector3(30.0, 2.6, 0.6), _at(c.x, TOP + 8.6, front - 0.2), wall)
	for k in range(5):
		var x := c.x - 12.0 + float(k) * 6.0
		_g.box(Vector3(3.6, 4.2, 0.2), _at(x, TOP + 2.1, front - 0.05), dark)
		_g.cyl(1.8, 1.8, 0.2, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, TOP + 4.2, front - 0.05)), dark, 12)
		_g.torus(1.8, 2.15, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, TOP + 4.2, front - 0.1)), trim, 16)
		_g.box(Vector3(0.35, 4.2, 0.35), _at(x - 2.0, TOP + 2.1, front - 0.15), trim)
		_g.box(Vector3(0.35, 4.2, 0.35), _at(x + 2.0, TOP + 2.1, front - 0.15), trim)
	var sign := Label3D.new()
	sign.text = "MERCADO MUNICIPAL"
	sign.font_size = 96
	sign.pixel_size = 0.018
	sign.modulate = Color("6b2a20")
	sign.outline_size = 0
	sign.shaded = false
	sign.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	sign.position = Vector3(c.x, TOP + 8.6, front - 0.55)
	sign.rotation.y = PI
	sign.visibility_range_end = 160.0
	add_child(sign)
	# Toldos de lona a rayas y puestos en las banquetas laterales
	var stripes := [Color("c8453a"), Color("f0e6d0"), Color("2f7a8a"), Color("f0e6d0"), Color("e0a32e")]
	for side in [-1.0, 1.0]:
		for k in range(4):
			var z := c.y - 8.0 + float(k) * 6.0
			var x: float = c.x + side * 15.4
			var color: Color = stripes[(k + int(side + 1.0)) % stripes.size()]
			_g.box(Vector3(1.6, 0.06, 4.6), Transform3D(Basis(Vector3.FORWARD, side * 0.28), Vector3(x, TOP + 2.7, z)), _g.material(color, 0.95))
			for e in [-2.2, 2.2]:
				_g.box(Vector3(0.06, 2.4, 0.06), _at(x + side * 0.65, TOP + 1.2, z + e), steel)
			_g.box(Vector3(1.1, 0.9, 3.8), _at(x - side * 0.1, TOP + 0.45, z), _g.material(Color("7a5434"), 0.9), true)
			_crates(Vector3(x - side * 0.1, TOP + 0.9, z), k + int(side + 1.0))
	# Papel picado de colores atravesado frente a la entrada
	var paper := [Color("e8417a"), Color("f5c400"), Color("2aa6c9"), Color("7ac143"), Color("f07c1e"), Color("9b59d0")]
	for row in range(2):
		var y := TOP + 5.6 + float(row) * 0.6
		var z := front - 2.2 - float(row) * 1.6
		var count := 30
		for k in range(count):
			var t := float(k) / float(count - 1)
			var x := c.x - 14.0 + t * 28.0
			var sag := sin(t * PI * 3.0) * 0.25
			_g.box(Vector3(0.75, 0.5, 0.02), _at(x, y - absf(sag), z), _g.material(paper[(k + row) % paper.size()], 0.9))
		_g.box(Vector3(28.0, 0.02, 0.02), _at(c.x, y + 0.26, z), dark)


func _crates(top: Vector3, variant: int) -> void:
	var fruits := [Color("e9a23b"), Color("c7372f"), Color("6aa338"), Color("f2d13d"), Color("8c3f6e")]
	for k in range(3):
		var z := top.z - 1.2 + float(k) * 1.2
		_g.box(Vector3(0.8, 0.18, 1.0), _at(top.x, top.y + 0.09, z), _g.material(Color("a07a4c"), 0.9))
		_g.dome(0.45, 0.2, Transform3D(Basis.from_scale(Vector3(0.9, 1.0, 1.1)), Vector3(top.x, top.y + 0.17, z)), _g.material(fruits[(k + variant) % fruits.size()], 0.8), 8)


# ---------------------------------------------------------------- faro

func _faro(border: float) -> void:
	var rock := _g.material(Color("6f665a"), 1.0)
	var rock_dark := _g.material(Color("564f46"), 1.0)
	var white := _g.material(Color("f1efe8"), 0.7)
	var red := _g.material(Color("b33a31"), 0.7)
	var iron := _g.material(Color("262b2b"), 0.5, 0.7)
	var lamp := _g.material(Color("ffe39a"), 0.2, 0.0, 3.0)
	var base := Vector3(border + 34.0, -0.45, -border + 46.0)
	# Peñasco irregular y la escollera de rocas que lo une a tierra
	_g.dome(10.0, 4.5, Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.8)), base), rock, 9)
	_g.dome(6.5, 5.5, _at(base.x + 3.0, base.y, base.z - 2.5), rock_dark, 7)
	_g.dome(5.0, 3.0, _at(base.x - 5.5, base.y, base.z + 3.0), rock_dark, 7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var shore := Vector3(border + 1.5, -0.45, base.z)
	var along := shore
	while along.x < base.x - 8.0:
		var s := rng.randf_range(1.6, 2.6)
		var block := Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.5, rng.randf() * TAU, rng.randf() * 0.5)), along + Vector3(0, s * 0.25, rng.randf_range(-1.6, 1.6)))
		_g.box(Vector3(s, s * 0.8, s * 1.1), block, rock if rng.randf() < 0.5 else rock_dark)
		along.x += rng.randf_range(1.4, 2.2)
	# Torre blanca con franjas rojas
	var top := base.y + 4.0
	_g.cyl(3.0, 3.4, 1.4, _at(base.x, top + 0.7, base.z), white, 14)
	var h := 0.0
	var band := 0
	while h < 17.0:
		var r0 := lerpf(2.3, 1.55, h / 17.0)
		var r1 := lerpf(2.3, 1.55, (h + 2.8) / 17.0)
		_g.cyl(r1, r0, 2.8, _at(base.x, top + 1.4 + h + 1.4, base.z), red if band % 2 == 1 else white, 14)
		h += 2.8
		band += 1
	var deck := top + 1.4 + h
	_g.cyl(2.5, 2.5, 0.25, _at(base.x, deck + 0.12, base.z), iron, 14)
	for k in range(14):
		var a := TAU * float(k) / 14.0
		_g.box(Vector3(0.05, 1.0, 0.05), _at(base.x + cos(a) * 2.4, deck + 0.6, base.z + sin(a) * 2.4), iron)
	_g.torus(2.35, 2.45, _at(base.x, deck + 1.1, base.z), iron, 18)
	_g.cyl(1.15, 1.15, 2.0, _at(base.x, deck + 1.2, base.z), lamp, 12)
	_g.cyl(1.3, 1.3, 0.2, _at(base.x, deck + 2.3, base.z), iron, 12)
	_g.dome(1.3, 1.1, _at(base.x, deck + 2.4, base.z), red, 12)
	_g.cyl(0.05, 0.08, 1.0, _at(base.x, deck + 3.9, base.z), iron, 4)
	# Luz que barre el mar de noche
	var beam := OmniLight3D.new()
	beam.light_color = Color("ffe39a")
	beam.light_energy = 2.0
	beam.omni_range = 18.0
	beam.shadow_enabled = false
	beam.position = Vector3(base.x, deck + 1.2, base.z)
	beam.distance_fade_enabled = true
	beam.distance_fade_begin = 380.0
	beam.distance_fade_length = 60.0
	add_child(beam)
