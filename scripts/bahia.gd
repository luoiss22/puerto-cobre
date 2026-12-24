extends Node3D

const Cabins := preload("res://scripts/cabinas.gd")
const RADIUS := 22.0
const COUNT := 20
const PERIOD := 75.0
const HUB := Vector3(0, 27, 0)
var _wheel: MeshInstance3D
var _cars: Array[MultiMesh] = []
var _angle := 0.0
var _elapsed := 0.0


func build() -> void:
	name = "BahiaEsmeralda"
	_casino()
	var p := StreetLayouts.WHEEL
	position = CityGrid.lift(Vector3(p.x, 0, p.y))
	rotation.y = PI / 2.0
	_supports()
	_rotor()
	for color: String in ["ed5736", "16b4ab"]:
		_cars.append(Cabins.batch(self, COUNT / 2, color, 0.52))
	_turn()


func _physics_process(delta: float) -> void:
	_angle = fposmod(_angle + delta * TAU / PERIOD, TAU)
	_elapsed += delta
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var distance := camera.global_position.distance_to(to_global(HUB))
	if distance > 640.0 or (distance > 180.0 and _elapsed < 0.08):
		return
	_elapsed = 0.0
	_turn()


func _turn() -> void:
	_wheel.rotation.z = _angle
	# Solo gira el punto de suspensión. Las cabinas cuelgan a plomo.
	for i in COUNT:
		var pin := HUB + Vector3.UP.rotated(Vector3.BACK, _angle + i * TAU / COUNT) * RADIUS
		_cars[i % 2].set_instance_transform(i / 2, Transform3D(Basis.IDENTITY, pin))


func _beam(g: GeoBatch, a: Vector3, b: Vector3, width: float, key: String, solid := false) -> void:
	var axis := b - a
	var frame := Basis.looking_at(axis.normalized(), Vector3.BACK if absf(axis.normalized().y) > 0.99 else Vector3.UP)
	g.box(Vector3(width, width, axis.length()), Transform3D(frame, (a + b) * 0.5), key, solid)


func _supports() -> void:
	var g := GeoBatch.new()
	var enamel := g.material(Color("f5e9cf"))
	var base := g.material(Color("1d4254"))
	var light := g.material(Color("ffbf55"), 0.3, 0.0, 1.0)
	g.box(Vector3(32, 0.5, 15), Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)), base, true)
	for s: float in [-1, 1]:
		for x: float in [-11, 11]:
			var foot := Vector3(x, 0.5, s * 5.4)
			_beam(g, foot, HUB + Vector3(0, 0, s * 3), 1.05, enamel, true)
			g.box(Vector3(2.7, 1.5, 2.5), Transform3D(Basis.IDENTITY, foot), base, true)
		var sign_at := Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3(0, 7.5, s * 5))
		g.box(Vector3(16.5, 2.8, 0.6), sign_at, base)
		g.text("GRAN NORIA", 1.95, 0.08, sign_at.translated_local(Vector3(0, 0, 0.36)), light)
		g.box(Vector3(15, 0.28, 2.8), sign_at.translated_local(Vector3(0, -1.5, 0.6)), enamel)
		for x: float in [-5.5, 5.5]:
			var booth := sign_at.translated_local(Vector3(x, -5.4, 0.45))
			g.box(Vector3(3.7, 3.9, 2.6), booth, g.material(Color("d1573d")), true)
			g.box(Vector3(3.2, 1.5, 0.12), booth.translated_local(Vector3(0, 0.2, 1.35)), base)
			g.text("BOLETOS", 0.47, 0.02, booth.translated_local(Vector3(0, 1.43, 1.34)), enamel)
	var axle := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), HUB)
	g.cyl(1.65, 1.65, 8.2, axle, base, 20, true)
	# El disco no gira en física. Deja libre el paso bajo la rueda.
	var disk := CylinderShape3D.new()
	disk.radius = RADIUS
	disk.height = 2.9
	var collider := CollisionShape3D.new()
	collider.shape = disk
	collider.transform = axle
	var body := StaticBody3D.new()
	body.add_child(collider)
	add_child(body)
	g.commit(self, 620, false)


func _rotor() -> void:
	var g := GeoBatch.new()
	var steel := g.material(Color("d4d8ca"), 0.4, 0.5)
	var gold := g.material(Color("ffbd54"), 0.3, 0.0, 1.0)
	var cyan := g.material(Color("3ee5e7"), 0.3, 0.0, 1.0)
	for side: float in [-1, 1]:
		var axis := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, side * 1.45))
		g.torus(RADIUS - 0.29, RADIUS + 0.29, axis, steel, 60)
		g.torus(RADIUS - 2.0, RADIUS - 1.74, axis, cyan, 60)
		g.torus(3.8, 4.3, axis, gold, 40)
		for i in COUNT:
			var angle := TAU * i / COUNT
			var pin := axis.origin + Vector3.UP.rotated(Vector3.BACK, angle) * RADIUS
			var next := axis.origin + Vector3.UP.rotated(Vector3.BACK, angle + PI / COUNT) * (RADIUS - 1.85)
			_beam(g, axis.origin, pin, 0.16, steel)
			_beam(g, pin, next, 0.2, gold)
			_beam(g, next, axis.origin + Vector3.UP.rotated(Vector3.BACK, angle + TAU / COUNT) * RADIUS, 0.2, gold)
			if side > 0:
				_beam(g, pin, pin + Vector3.FORWARD * 2.9, 0.2, steel)
	_wheel = g.commit(self, 620.0, false)
	_wheel.position = HUB


## La fachada mira al estanque. Los cuerpos escalonados y el remate de
## abanico se distinguen desde la costera, incluso detrás de las palmeras.
func _casino() -> void:
	var p := StreetLayouts.CASINO
	var base := Transform3D(Basis(Vector3.UP, PI / 2.0), CityGrid.lift(Vector3(p.x, 0.04, p.y)))
	var g := GeoBatch.new()
	var detail := GeoBatch.new()
	var jade := g.material(Color("123947"))
	var glass := g.material(Color("23303e"), 0.22, 0.5)
	var stone := g.material(Color("e7ceb0"))
	var brass := g.material(Color("d58c40"), 0.45, 0.55)
	var gold := g.material(Color("ffbc51"), 0.3, 0.0, 1.0)
	var pink := g.material(Color("ff4986"), 0.3, 0.0, 1.0)
	g.box(Vector3(34, 0.24, 32), base.translated_local(Vector3(0, -0.09, 5)), stone)
	g.box(Vector3(32, 12, 16), base.translated_local(Vector3(0, 5, -2)), jade, true)
	for side: float in [-1, 1]:
		var wing := base.translated_local(Vector3(side * 11.6, 0, -1))
		g.box(Vector3(8.8, 18, 17), wing.translated_local(Vector3(0, 8, 0)), stone, true)
		g.box(Vector3(9.2, 0.5, 17.5), wing.translated_local(Vector3(0, 17, 0)), brass)
		for floor_index in 4:
			var y := 3.1 + floor_index * 3.6
			g.box(Vector3(8.95, 2.5, 17.15), wing.translated_local(Vector3(0, y, 0)), glass)
			g.box(Vector3(9.12, 0.16, 17.4), wing.translated_local(Vector3(0, y - 1.2, 0)), pink)
		for x: float in [-3.6, -1.8, 0, 1.8, 3.6]:
			detail.box(Vector3(0.24, 16.5, 0.44), wing.translated_local(Vector3(x, 8.4, 7.8)), brass)
		g.cyl(2.6, 2.6, 19.0, wing.translated_local(Vector3(side * 1.6, 9.3, 7)), jade, 16, true)
		for y: float in [17.5, 18.1, 18.7]:
			g.cyl(2.69, 2.69, 0.16, wing.translated_local(Vector3(side * 1.6, y, 7)), gold, 16)
	# Torre central con aletas, abanico dorado y marquesina.
	for i in 3:
		var h := 20.0 + i * 4.0
		g.box(Vector3(14 - i * 3, h, 17 - i * 3), base.translated_local(Vector3(0, h * 0.5, -0.7)), jade, true)
		for side: float in [-1, 1]:
			var x := side * (6.85 - i * 1.5)
			g.box(Vector3(0.35, h, 0.35), base.translated_local(Vector3(x, h * 0.5, 7.95 - i * 1.5)), gold)
	for i in range(-5, 6):
		var start := base * Vector3(0, 17.2, 8.15)
		var tip := start + base.basis * Vector3.UP.rotated(Vector3.BACK, i * 0.14) * (11.7 - absf(i) * 0.7)
		_beam(g, start, tip, 0.25, gold)
	g.box(Vector3(15.6, 6.2, 0.7), base.translated_local(Vector3(0, 14, 8.35)), glass)
	g.text("CASINO", 3.1, 0.15, base.translated_local(Vector3(0, 15, 8.82)), pink)
	g.text("I M P E R I A L", 1.45, 0.1, base.translated_local(Vector3(0, 12.4, 8.82)), gold)
	g.box(Vector3(16, 1.2, 5), base.translated_local(Vector3(0, 6, 10)), brass)
	for y: float in [5.5, 6.5]:
		g.box(Vector3(16.2, 0.16, 5.15), base.translated_local(Vector3(0, y, 10)), pink)
	for i in range(-2, 3):
		var door := base.translated_local(Vector3(i * 2.4, 2.5, 8.05))
		detail.box(Vector3(2.25, 5, 0.24), door, glass)
		detail.box(Vector3(0.08, 4.9, 0.31), door, brass)
		for j in 6:
			detail.sphere(0.12, door.translated_local(Vector3(-1 + j * 0.4, 2.86, 4.32)), gold, 6)
	# Tres vasos concéntricos con chorros en arco.
	var fountain := base.translated_local(Vector3(0, 0, 16.7))
	var water := g.material(Color("39bacc"), 0.2, 0.45)
	for i in 3:
		var r := 3.75 - i * 1.3
		var y := 0.53 + i * 1.32
		g.cyl(r, r - 0.32, 0.56, fountain.translated_local(Vector3(0, y - 0.29, 0)), jade, 24, true)
		g.cyl(r - 0.09, r - 0.09, 0.05, fountain.translated_local(Vector3(0, y, 0)), water, 24)
		g.torus(r - 0.12, r + 0.04, fountain.translated_local(Vector3(0, y, 0)), gold)
	g.cyl(0.32, 0.65, 3.7, fountain.translated_local(Vector3(0, 1.95, 0)), brass, 12, true)
	for i in 18:
		var jet := fountain.rotated_local(Vector3.UP, i * TAU / 18.0)
		detail.cable(jet * Vector3(0, 3.8, 0), jet * Vector3(0, 0.52, 3.45), -2.35, 10, water)
	g.commit(get_parent(), 510, false)
	detail.commit(get_parent(), 135, false)
