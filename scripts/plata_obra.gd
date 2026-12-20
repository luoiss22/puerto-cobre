extends RefCounted
## Un lote usa metros locales con el frente en +Z. Cada conjunto se hornea por
## material y conserva las colisiones de los elementos transitables.

const Plata := preload("res://scripts/plata.gd")
const GOLD := "c79650"
const INK := "172533"
const CREAM := "f6e8cb"
const GLASS := "29556a"
const JADE := "12796f"
const HONEY := "ffca79"
const ICE := "68e7ec"
const ROSE := "ff537e"
const WOOD := "935839"
const HALF := PI * 0.5

var city: Plata
var g := GeoBatch.new()
var frame := Transform3D.IDENTITY


func _init(services: Plata) -> void:
	city = services


func site(x: float, z: float, yaw := 0.0, level := INF) -> void:
	var h := CityGrid.ground_y(x, z) if level == INF else level
	frame = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, h, z))


func finish(distance := 250.0) -> void:
	var mesh := g.commit(city, distance).mesh
	for i in mesh.get_surface_count():
		var material := mesh.surface_get_material(i) as StandardMaterial3D
		if material != null and material.emission_enabled:
			city.accents.append(material)
	g = GeoBatch.new()


func pose(p: Vector3, yaw := 0.0) -> Transform3D:
	return frame * Transform3D(Basis(Vector3.UP, yaw), p)


func paint(color: String) -> String:
	if color.begins_with("+"):
		return g.material(Color(color.substr(1)), 0.3, 0.0, 1.0)
	if color.begins_with("*"):
		return g.masonry(Color(color.substr(1)))
	return g.material(Color(color), 0.3 if color in [GLASS, GOLD, JADE, "457883", "233d55"] else 0.82)


func box(p: Vector3, size: Vector3, color: String, solid := false, yaw := 0.0) -> void:
	g.box(size, pose(p, yaw), paint(color), solid)


func post(p: Vector3, radius: float, h: float, color: String, solid := false, sides := 12) -> void:
	g.cyl(radius, radius, h, pose(p), paint(color), sides, solid)


func signboard(title: String, p: Vector3, size: float, color := HONEY, yaw := 0.0) -> void:
	g.text(title, size, 0.04, pose(p, yaw), paint("+" + color))


func beam(a: Vector3, b: Vector3, width: float, color: String) -> void:
	var up := Vector3.RIGHT if absf((b - a).normalized().y) > 0.99 else Vector3.UP
	g.box(Vector3(width, width, a.distance_to(b)), frame * Transform3D(Basis.looking_at(b - a, up), (a + b) * 0.5), paint(color))


func palm(x: float, z: float) -> void:
	var p := frame * Vector3(x, 0, z)
	city.palms.append(Vector3(p.x, -0.08, p.z))


func lamp(p: Vector3, color := HONEY, radius := 10.0, permanent := false) -> void:
	var light := OmniLight3D.new()
	light.position = frame * p
	light.light_color = Color(color)
	light.omni_range = radius
	light.light_energy = 2.4
	light.distance_fade_enabled = true
	light.distance_fade_begin = 55.0
	light.distance_fade_length = 22.0
	light.visible = permanent
	if not permanent:
		city.lights.append(light)
	city.add_child(light)


func car(p: Vector3, yaw: float, model: VehicleDefinition) -> void:
	city.cars.append({"model": model, "pose": pose(p + Vector3.UP * 0.3, yaw)})


func stop(p: Vector3, title: String, action: String, price := 0, destination := Vector3.ZERO) -> void:
	city.stops.append({"pos": frame * p, "title": title, "action": action, "price": price, "destination": destination})
	g.torus(0.84, 0.92, pose(p + Vector3.UP * 0.085), paint("+" + ICE))


func screen(p: Vector3, w: float, yaw := 0.0) -> void:
	var panel := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(w, w / 1.9)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/cine_luz.gdshader")
	panel.mesh = mesh
	panel.material_override = material
	panel.transform = pose(p, yaw)
	panel.visibility_range_end = 145.0
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	city.add_child(panel)


func planter(p: Vector3, w: float, depth := 1.1) -> void:
	box(p + Vector3.UP * 0.3, Vector3(w, 0.6, depth), "*cdb898", true)
	box(p + Vector3.UP * 0.76, Vector3(w - 0.18, 0.46, depth - 0.16), "356542")
	for i in int(w):
		g.sphere(0.32, pose(p + Vector3(i - w * 0.5 + 0.55, 0.95, 0)), paint("58824c"), 6)


func terrace(p: Vector3, color: String) -> void:
	post(p + Vector3.UP * 0.4, 0.11, 0.8, INK)
	post(p + Vector3.UP * 0.81, 0.78, 0.1, WOOD, true)
	post(p + Vector3.UP * 1.7, 0.055, 1.9, GOLD)
	g.cyl(0.12, 1.85, 0.57, pose(p + Vector3.UP * 2.75), paint(color), 10)
	g.cyl(1.85, 1.85, 0.12, pose(p + Vector3.UP * 2.42), paint(CREAM), 10)
	for s: float in [-1, 1]:
		box(p + Vector3(s * 1.16, 0.25, 0), Vector3(0.55, 0.5, 0.62), WOOD)
		box(p + Vector3(s * 1.4, 0.76, 0), Vector3(0.1, 0.52, 0.62), color)


## Frente abierto al público con barra, repisas, copas y toldo a rayas.
func counter(p: Vector3, title: String, color: String, price: int, item: String, action := "food") -> void:
	box(p + Vector3(0, 1.65, -1.4), Vector3(6, 3.4, 0.35), INK, true)
	box(p + Vector3(0, 0.55, 0.9), Vector3(5.6, 1.1, 0.7), WOOD, true)
	box(p + Vector3(0, 1.12, 0.9), Vector3(5.9, 0.13, 0.86), CREAM)
	for s: float in [-1, 1]:
		box(p + Vector3(s * 2.9, 1.55, 0), Vector3(0.18, 3.2, 3.0), color, true)
	for k in 10:
		var x := (k - 4.5) * 0.62
		box(p + Vector3(x, 3.24, 0.4), Vector3(0.62, 0.18, 4.2), color if k % 2 else CREAM)
		box(p + Vector3(x, 1.77, -1.05), Vector3(0.22, 0.45, 0.24), [GOLD, JADE, ROSE][k % 3])
	box(p + Vector3(0, 1.5, -1.04), Vector3(5.8, 0.1, 0.4), GOLD)
	box(p + Vector3(0, 3.76, 0.92), Vector3(6.1, 1.02, 0.28), INK)
	signboard(title, p + Vector3(0, 3.78, 1.1), 0.61)
	stop(p + Vector3(0, 0, 2.65), item, action, price)
	lamp(p + Vector3(0, 2.7, 1.6), HONEY, 6.0)

