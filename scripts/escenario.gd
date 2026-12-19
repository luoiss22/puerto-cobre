extends RefCounted

## Coordenadas locales en metros. La fachada mira al sur antes de girar el sitio.
const IVORY := "f1e2c1"
const INK := "183744"
const STEEL := "59666a"
const COPPER := "bd5737"
const GLASS := "194558"
const WARM := "ffcf73"
const MINT := "41e4cf"
const PINK := "ff528b"

var root: Node3D
var g := GeoBatch.new()
var detail := GeoBatch.new()


func site(parent: Node3D, title: String, p: Vector2, y: float, yaw := 0.0) -> void:
	root = Node3D.new()
	root.name = title
	root.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, y, p.y))
	parent.add_child(root)


func finish(distance := 450.0) -> void:
	g.commit(root, distance, false)
	detail.commit(root, 145.0, false)


func at(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)


func paint(color: String) -> String:
	if color == WARM or color == MINT or color == PINK:
		return g.material(Color(color), 0.35, 0.0, 1.0)
	if color == GLASS or color == STEEL:
		return g.material(Color(color), 0.35, 0.45)
	return g.material(Color(color))


func box(p: Vector3, size: Vector3, color: String, solid := false, yaw := 0.0) -> void:
	g.box(size, at(p, yaw), paint(color), solid)


func trim(p: Vector3, size: Vector3, color: String, yaw := 0.0) -> void:
	detail.box(size, at(p, yaw), paint(color))


func drum(p: Vector3, top: float, bottom: float, h: float, color: String, solid := false, sides := 16) -> void:
	g.cyl(top, bottom, h, at(p), paint(color), sides, solid)


func beam(a: Vector3, b: Vector3, w: float, color: String, solid := false) -> void:
	var axis := (b - a).normalized()
	var up := Vector3.BACK if absf(axis.y) > 0.98 else Vector3.UP
	var frame := Transform3D(Basis.looking_at(axis, up), (a + b) * 0.5)
	g.box(Vector3(w, w, a.distance_to(b)), frame, paint(color), solid)


func signboard(words: String, p: Vector3, font_size: float, color := IVORY, yaw := 0.0) -> void:
	g.text(words, font_size, 0.055, at(p, yaw), paint(color))


func cross_mark(p: Vector3, span: float, color: String) -> void:
	box(p, Vector3(span, span * 0.3, 0.16), color)
	box(p, Vector3(span * 0.3, span, 0.15), color)


func parking(x: float, z: float, count: int) -> void:
	for i in count + 1:
		trim(Vector3(x + 3.1 * i, 0.044, z), Vector3(0.095, 0.018, 5.3), IVORY)


## Vehículos de exhibición, sin IA ni física de tráfico.
func vehicle(p: Vector3, color: String, coach := false, ambulance := false) -> void:
	var length := 10.5 if coach else 5.0
	var width := 2.55 if coach else 2.04
	var h := 3.35 if coach else 2.55 if ambulance else 1.64
	var end := length * 0.5
	var belt := 1.42 if coach or ambulance else 1.03
	box(p + Vector3.UP * ((belt + 0.3) / 2), Vector3(width, belt - 0.3, length), color, true)
	var roof := length - 0.24 if coach else length - 1.05 if ambulance else 2.75
	var center := p + Vector3(0, 0, 0.0 if coach else -0.5 if ambulance else -0.12)
	var cabin_width := width - (0.08 if coach or ambulance else 0.32)
	box(center + Vector3.UP * (h + belt) * 0.5, Vector3(cabin_width, h - belt, roof), GLASS, true)
	box(center + Vector3.UP * h, Vector3(cabin_width + 0.08, 0.14, roof), color)
	for s: float in [-1, 1]:
		for axle: float in [-1, 1]:
			var hub := at(p + Vector3(s * width * 0.49, 0.41, axle * length * 0.31)).rotated_local(Vector3.BACK, PI / 2)
			g.cyl(0.42, 0.42, 0.23, hub, paint("21282b"), 10)
			detail.cyl(0.22, 0.22, 0.25, hub, paint(STEEL), 8)
		trim(p + Vector3(s * 0.71, 0.77, end + 0.04), Vector3(0.42, 0.22, 0.09), WARM)
		if coach:
			for i in range(-4, 5):
				trim(p + Vector3(s * 1.24, 2.28, i * 1.06), Vector3(0.11, 1.92, 0.09), color)
			box(p + Vector3(s * 1.28, 1.15, 0), Vector3(0.05, 0.19, length), IVORY)
	if ambulance:
		box(p + Vector3(0, 1.9, -0.96), Vector3(width, 1.22, 3.05), IVORY)
		box(p + Vector3(0, h + 0.16, 0.85), Vector3(1.32, 0.25, 0.4), PINK)
		for s: float in [-1, 1]:
			box(p + Vector3(s * 1.04, 1.87, -1), Vector3(0.05, 0.94, 0.3), COPPER)
			box(p + Vector3(s * 1.04, 1.87, -1), Vector3(0.06, 0.3, 0.94), COPPER)
