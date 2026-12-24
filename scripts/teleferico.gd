extends Node3D

const Cabins := preload("res://scripts/cabinas.gd")
const TRACK := 2.25
const SAG := 1.5
const COUNT := 10
const SPEED := 4.5
const STEPS := 16

var _path := Curve3D.new()
var _cars: Array[MultiMesh] = []
var _travel := 0.0
var _elapsed := 0.0


func build(planner: LotPlanner) -> void:
	name = "TelefericoLaLoma"
	var lower := StreetLayouts.CABLE_LOW
	var upper := StreetLayouts.CABLE_HIGH
	var mid := lower.lerp(upper, 0.53)
	planner.reserve_circle(lower, 12)
	planner.reserve_circle(upper, 12)
	planner.reserve_circle(mid, 4)
	var g := GeoBatch.new()
	var along := (upper - lower).normalized()
	var axes := Basis(Vector3.UP, atan2(along.x, along.y))
	var a := _station(g, lower, axes, "LA LOMA")
	var c := _station(g, upper, axes.rotated(Vector3.UP, PI), "LA CRUZ")
	# El cable sale horizontal hasta que toda la cabina haya librado el techo.
	var exit_a := a + axes.z * 7.5
	var exit_c := c - axes.z * 7.5
	# Levantar la polea intermedia hasta dejar un pasillo sobre las azoteas.
	var b := CityGrid.lift(Vector3(mid.x, 18, mid.y))
	for end: Vector3 in [exit_a, exit_c]:
		for i in range(3, STEPS):
			var t := i / float(STEPS)
			var p := end.lerp(b, t)
			var ground := CityGrid.ground_y(p.x, p.z)
			var clearance := lerpf(9, 17, smoothstep(0, 0.45, t))
			var gap := ground + clearance + 4.0 * SAG * t * (1.0 - t) - p.y
			b.y += maxf(0.0, gap / t)
	_pylon(g, mid, axes, b)
	var rail := g.material(Color("2e383e"), 0.4, 0.6)
	# Misma curva para el cable fijo y las cabinas. Los semicírculos de
	# retorno quedan ocultos bajo las techumbres de las estaciones.
	for s: float in [1, -1]:
		var offset := axes.x * TRACK * s
		var start := a if s > 0 else c
		var end := c if s > 0 else a
		var departure := exit_a if s > 0 else exit_c
		var arrival := exit_c if s > 0 else exit_a
		_path.add_point(start + offset)
		g.cable(start + offset, departure + offset, 0, 1, rail)
		_span(g, departure + offset, b + offset, rail)
		_span(g, b + offset, arrival + offset, rail)
		_path.add_point(arrival + offset)
		g.cable(arrival + offset, end + offset, 0, 1, rail)
		for j in 12:
			var theta := j * PI / 12.0
			_path.add_point(end + offset * cos(theta) + axes.z * s * TRACK * sin(theta))
	_path.add_point(_path.get_point_position(0))
	_path.bake_interval = 0.35
	g.commit(self, 540.0, false)
	for color: String in ["e84136", "f6b731"]:
		_cars.append(Cabins.batch(self, COUNT / 2, color, 0.8))
	_move_cabins()


func _span(g: GeoBatch, a: Vector3, b: Vector3, key: String) -> void:
	g.cable(a, b, SAG, STEPS, key)
	g.cable(a + Vector3.UP * 0.18, b + Vector3.UP * 0.18, SAG, STEPS, key)
	for i in STEPS:
		var t := float(i) / STEPS
		_path.add_point(a.lerp(b, t) + Vector3.DOWN * (4.0 * SAG * t * (1.0 - t)))


func _station(g: GeoBatch, p: Vector2, axes: Basis, title: String) -> Vector3:
	var at := Transform3D(axes, CityGrid.lift(Vector3(p.x, 0, p.y)))
	var steel := g.material(Color("203847"))
	var stone := g.material(Color("e3c89f"))
	var paint := g.material(Color("cc4032"))
	var glow := g.material(Color("ffe097"), 0.3, 0.0, 1.0)
	g.box(Vector3(11, 11, 10), at.translated_local(Vector3(0, 0.5, -1)), stone, true)
	g.box(Vector3(11.3, 2.1, 10.3), at.translated_local(Vector3(0, 4.6, -1)), steel)
	g.box(Vector3(12, 0.6, 11.5), at.translated_local(Vector3(0, 6.1, -1)), paint, true)
	g.box(Vector3(13, 1.1, 13), at.translated_local(Vector3(0, 11, -0.8)), paint, true)
	g.box(Vector3(13.25, 0.14, 13.25), at.translated_local(Vector3(0, 10.55, -0.8)), glow)
	g.cyl(TRACK, TRACK, 0.42, at.translated_local(Vector3(0, 9.65, 0)), steel, 20)
	g.box(Vector3(6.2, 0.32, 3.4), at.translated_local(Vector3(0, 10.31, 6.35)), steel)
	for s: float in [-1, 1]:
		var pulley := at.translated_local(Vector3(s * TRACK, 9.92, 7.5)).rotated_local(Vector3.BACK, PI / 2)
		g.cyl(0.27, 0.27, 0.4, pulley, paint, 10)
		for z: float in [-5, 3.5]:
			g.box(Vector3(0.44, 5, 0.44), at.translated_local(Vector3(s * 5, 8.4, z)), steel)
		var sign_at := at.translated_local(Vector3(s * 5.73, 4.7, -1)).rotated_local(Vector3.UP, s * PI / 2.0)
		g.text(title, 1.05, 0.06, sign_at, glow)
		g.box(Vector3(1.75, 3.6, 0.2), at.translated_local(Vector3(s * 1.1, 1.8, 4.05)), steel)
	return at * Vector3(0, 9.65, 0)


func _pylon(g: GeoBatch, p: Vector2, axes: Basis, top: Vector3) -> void:
	var ground := CityGrid.ground_y(p.x, p.y)
	var h := top.y - ground
	var steel := g.material(Color("52616b"), 0.4, 0.55)
	var head := Transform3D(axes, top)
	g.cyl(0.44, 1.1, h, head.translated_local(Vector3.DOWN * h * 0.5), steel, 10, true)
	g.box(Vector3(6.8, 0.55, 1.65), head.translated_local(Vector3.UP * 0.55), steel)
	for s: float in [-1, 1]:
		var sheave := head.translated_local(Vector3(s * TRACK, 0.26, 0)).rotated_local(Vector3.BACK, PI / 2)
		g.cyl(0.26, 0.26, 0.38, sheave, g.material(Color("f3b949")), 12)


func _physics_process(delta: float) -> void:
	_travel = fposmod(_travel + SPEED * delta, _path.get_baked_length())
	_elapsed += delta
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var pos := camera.global_position
	var gap := Vector2(pos.x, pos.z).distance_to(StreetLayouts.CABLE_LOW.lerp(StreetLayouts.CABLE_HIGH, 0.5))
	if gap > 510 or (gap > 170 and _elapsed < 0.08):
		return
	_elapsed = 0.0
	_move_cabins()


func _move_cabins() -> void:
	var length := _path.get_baked_length()
	for i in COUNT:
		var t := fposmod(_travel + length * i / COUNT, length)
		var point := _path.sample_baked(t)
		var ahead := _path.sample_baked(fposmod(t + 0.4, length))
		var yaw := atan2(ahead.x - point.x, ahead.z - point.z)
		_cars[i % 2].set_instance_transform(i / 2, Transform3D(Basis(Vector3.UP, yaw), point))
