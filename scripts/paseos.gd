extends "res://scripts/escenario.gd"


func cinema() -> void:
	box(Vector3(0, 0.012, 0), Vector3(33, 0.024, 33), "4d5355")
	for s: float in [-1, 1]:
		box(Vector3(s * 16.15, 1.06, 0), Vector3(0.45, 2.12, 32), INK, true)
		box(Vector3(s * 10, 4, -14.5), Vector3(0.82, 8, 0.85), STEEL, true)
		beam(Vector3(s * 10, 0, -10.5), Vector3(s * 10, 9, -14.5), 0.44, STEEL, true)
	box(Vector3(0, 9.5, -14.5), Vector3(29, 13.8, 0.7), INK, true)
	box(Vector3(0, 16.35, -14.5), Vector3(29.3, 0.26, 0.86), PINK)
	signboard("AUTOCINEMA BAHÍA", Vector3(0, 9.5, -14.95), 2.0, WARM, PI)
	var projection := MeshInstance3D.new()
	var screen := QuadMesh.new()
	screen.size = Vector2(27.5, 12.95)
	projection.mesh = screen
	projection.position = Vector3(0, 9.5, -14.08)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/autocine.gdshader")
	projection.material_override = mat
	projection.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	projection.visibility_range_end = 260
	root.add_child(projection)
	for z: float in [-4, 6]:
		parking(-14, z, 3)
		parking(4.7, z, 3)
		for x: float in [-12.45, 9.35]:
			_classic(Vector3(x + (3.1 if z > 0 else 0.0), 0.035, z), "cd5038" if x * z < 0 else "5dbcb9")
	box(Vector3(0, 2.7, 15), Vector3(0.46, 5.4, 0.46), STEEL, true)
	box(Vector3(0, 1.2, 14.55), Vector3(2.9, 2.4, 2.6), COPPER, true)
	box(Vector3(0, 1.76, 15.87), Vector3(2.4, 0.85, 0.08), GLASS)
	box(Vector3(0, 5.35, 15), Vector3(15, 2.3, 0.45), INK, true)
	signboard("AUTOCINEMA", Vector3(0, 5.35, 15.3), 1.74, PINK)


func _classic(p: Vector3, color: String) -> void:
	vehicle(p, color)
	for s: float in [-1, 1]:
		g.prism(Vector3(0.22, 0.54, 1.95), at(p + Vector3(s * 0.91, 1.45, 1.55)), paint(color))
		trim(p + Vector3(s * 1.04, 0.87, 0), Vector3(0.08, 0.11, 4.8), IVORY)
		trim(p + Vector3(0.86 * s, 1.36, 2.5), Vector3(0.16, 0.31, 0.15), COPPER)
	trim(p + Vector3(0, 0.53, 2.57), Vector3(2.1, 0.18, 0.12), STEEL)


func motel() -> void:
	box(Vector3(0, 0.012, 0), Vector3(33, 0.024, 33), "5a5855")
	for side: float in [-1, 1]:
		for row in 4:
			var z := -7.6 + row * 5.55
			var room := at(Vector3(side * 12.4, 0, z), -side * PI / 2)
			g.box(Vector3(5.48, 4.18, 7.2), room.translated_local(Vector3(0, 2.09, 0)), paint("e2a37f" if row % 2 else "e48a7e"), true)
			g.box(Vector3(5.58, 0.39, 9.5), room.translated_local(Vector3(0, 4.21, 0.95)), paint(INK), true)
			g.box(Vector3(5.58, 0.14, 0.18), room.translated_local(Vector3(0, 4.23, 5.8)), paint(PINK))
			g.box(Vector3(1.45, 2.85, 0.14), room.translated_local(Vector3(-1.32, 1.44, 3.64)), paint("265665"))
			g.box(Vector3(2.12, 1.44, 0.14), room.translated_local(Vector3(1.04, 2.03, 3.64)), paint(GLASS))
			var number := row + (1 if side < 0 else 5)
			detail.text("0%d" % number, 0.46, 0.03, room.translated_local(Vector3(-1.31, 2.24, 3.76)), paint(WARM))
			for dx: float in [-1.62, 1.62]:
				trim(Vector3(side * 5.95, 0.04, z + dx), Vector3(5.44, 0.025, 0.09), IVORY)
	box(Vector3(0, 2.54, -13.2), Vector3(32, 5.1, 5.4), "f1c293", true)
	box(Vector3(0, 2.1, -10.4), Vector3(14, 3.9, 0.18), GLASS)
	signboard("RECEPCIÓN", Vector3(0, 4.53, -10.35), 0.93, INK)
	box(Vector3(-12, 6, 13.9), Vector3(0.68, 12, 0.68), STEEL, true)
	box(Vector3(-12, 9, 13.9), Vector3(6.7, 10.8, 0.55), INK)
	for i in 5:
		signboard("MOTEL".substr(i, 1), Vector3(-12, 12.85 - i * 1.94, 14.25), 2.34, PINK)
	box(Vector3(-12, 3.4, 14), Vector3(9, 1.87, 0.61), "96425a")
	signboard("LA SIRENA", Vector3(-12, 3.4, 14.4), 1.38, WARM)


func arena() -> void:
	drum(Vector3(0, 6, -2), 14.65, 14.65, 12, "702d39", true, 24)
	g.dome(14.9, 5.9, at(Vector3(0, 12, -2)), paint("c9ba94"), 24)
	for y: float in [5.5, 11.8]:
		drum(Vector3(0, y, -2), 14.94, 14.94, 0.46, WARM, false, 24)
	for i in 20:
		var frame := at(Vector3(0, 0, -2), TAU * i / 20)
		g.box(Vector3(0.64, 11.5, 0.55), frame.translated_local(Vector3(0, 5.75, 14.48)), paint(INK))
	box(Vector3(0, 6.4, 11.6), Vector3(23, 12.8, 5), "294a60", true)
	box(Vector3(0, 4.4, 14.5), Vector3(24.2, 0.64, 4.1), "b93936", true)
	signboard("ARENA COBRE", Vector3(0, 10.8, 14.24), 2.46, WARM)
	signboard("LUCHA LIBRE", Vector3(0, 8.1, 14.24), 1.37, IVORY)
	for i in range(-2, 3):
		box(Vector3(i * 2.2, 1.75, 14.18), Vector3(1.97, 3.5, 0.16), INK)
	for s: float in [-1, 1]:
		var face := Vector3(s * 8.9, 7.54, 14.42)
		var mask := "d12f35" if s < 0 else "167bac"
		g.sphere(1, at(face).scaled_local(Vector3(2.36, 2.72, 0.72)), paint(mask), 16)
		for eye: float in [-1, 1]:
			var rim := at(face + Vector3(eye * 0.94, 0.35, 0.64)).rotated_local(Vector3.BACK, eye * 0.35)
			g.sphere(1, rim.scaled_local(Vector3(0.95, 0.52, 0.16)), paint(IVORY), 10)
			g.sphere(1, rim.translated_local(Vector3(0, 0, 0.1)).scaled_local(Vector3(0.62, 0.28, 0.12)), paint(INK), 10)
			beam(face + Vector3(0, 0.8, 0.77), face + Vector3(eye * 1.35, 2, 0.42), 0.29, WARM)
		box(face + Vector3(0, -1.23, 0.67), Vector3(1.36, 0.51, 0.12), INK)
		var poster := Vector3(8.36 * s, 1.95, 14.24)
		box(poster, Vector3(5.25, 3.56, 0.15), mask)
		detail.text("EL RAYO" if s < 0 else "TIBURÓN", 0.92, 0.025, at(poster + Vector3(0, 0.38, 0.13)), paint(IVORY))
		detail.text("VIERNES   9 PM", 0.53, 0.025, at(poster + Vector3(0, -0.61, 0.13)), paint(WARM))
	for i in 30:
		detail.sphere(0.105, at(Vector3(-11.6 + i * 0.8, 4.42, 16.58)), paint(WARM), 6)


func carousel() -> Node3D:
	var hub := Vector3(-7.9, 0, -5.8)
	drum(hub + Vector3.UP * 0.44, 7.2, 7.2, 0.88, COPPER, true, 28)
	drum(hub + Vector3.UP * 3.4, 1.65, 1.65, 6.8, "ae3e38", true)
	var moving := GeoBatch.new()
	moving.cyl(7, 7, 0.18, at(Vector3(0, 0.97, 0)), paint("c39058"), 28)
	for i in 16:
		var axis := at(Vector3.ZERO, TAU * i / 16)
		var a := axis * Vector3(0, 6.2, 7.35)
		var b := axis.rotated_local(Vector3.UP, TAU / 16) * Vector3(0, 6.2, 7.35)
		var top := Vector3(0, 9.35, 0)
		moving.quad(a, b, top, top, Vector3.UP, paint(IVORY if i % 2 else COPPER))
		moving.quad(a, b, top, top, Vector3.DOWN, paint("9b5e3e"))
		var edge := axis.rotated_local(Vector3.UP, PI / 16)
		moving.box(Vector3(2.9, 0.68, 0.27), edge.translated_local(Vector3(0, 6.06, 7.18)), paint(COPPER if i % 2 else IVORY))
		moving.sphere(0.17, edge.translated_local(Vector3(0, 6.02, 7.35)), paint(WARM), 8)
		var post := axis.translated_local(Vector3(0, 0, 4 if i % 2 else 5.8))
		moving.cyl(0.067, 0.067, 5.74, post.translated_local(Vector3(0, 3.86, 0)), paint("e8b14b"), 6)
		var horse := post.translated_local(Vector3(0, 2.08 + (i % 3) * 0.28, 0))
		var coat := paint(IVORY if i % 3 else "ac6036")
		moving.sphere(1, horse.scaled_local(Vector3(0.92, 0.51, 0.39)), coat, 8)
		moving.box(Vector3(0.41, 1.04, 0.4), horse.translated_local(Vector3(0.66, 0.35, 0)).rotated_local(Vector3.BACK, -0.37), coat)
		moving.sphere(1, horse.translated_local(Vector3(1.05, 0.78, 0)).scaled_local(Vector3(0.48, 0.32, 0.3)), coat, 8)
		moving.box(Vector3(0.79, 0.25, 0.83), horse.translated_local(Vector3(-0.13, 0.38, 0)), paint(INK))
		for s: float in [-1, 1]:
			moving.box(Vector3(0.18, 0.8, 0.38), horse.translated_local(Vector3(0.58 * s, -0.5, 0)).rotated_local(Vector3.BACK, 0.52 * s), coat)
	moving.sphere(0.46, at(Vector3(0, 9.47, 0)), paint(WARM))
	var ride := moving.commit(root, 350, false)
	ride.position = hub
	return ride


func swings() -> Node3D:
	var hub := Vector3(8.2, 0, -5.8)
	drum(hub + Vector3.UP * 0.49, 6.8, 6.8, 0.96, "257877", true, 28)
	drum(hub + Vector3.UP * 7.5, 0.78, 1.45, 15, IVORY, true)
	var moving := GeoBatch.new()
	moving.cyl(1, 4.94, 2.2, at(Vector3(0, 15.3, 0)), paint("e8af36"), 24)
	moving.cyl(4.94, 4.94, 1.12, at(Vector3(0, 13.7, 0)), paint("225e78"), 24)
	moving.torus(4.86, 5.14, at(Vector3(0, 13.6, 0)), paint(MINT), 24)
	for i in 12:
		var arm := at(Vector3.ZERO, TAU * i / 12)
		for s: float in [-1, 1]:
			var chain := arm.translated_local(Vector3(s * 0.59, 10.04, 5.65)).rotated_local(Vector3.RIGHT, -0.43)
			moving.box(Vector3(0.065, 7.8, 0.065), chain, paint(STEEL))
		moving.box(Vector3(1.34, 0.24, 1.06), arm.translated_local(Vector3(0, 6.55, 7.2)), paint(COPPER if i % 2 else MINT))
		moving.box(Vector3(0.16, 0.92, 1.06), arm.translated_local(Vector3(0.6, 6.95, 7.2)), paint(IVORY))
	var ride := moving.commit(root, 350, false)
	ride.position = hub
	return ride


func fair() -> void:
	for i in 5:
		var x := (i - 2) * 6.2
		var tone: String = [COPPER, "247488", "bd4583", "e59b2f", "36835a"][i]
		box(Vector3(x, 0.74, 7.5), Vector3(5.5, 1.48, 3.4), tone, true)
		box(Vector3(x, 2.25, 6), Vector3(5.4, 2.2, 0.17), INK)
		for j in 9:
			var col := x - 2.52 + j * 0.63
			box(Vector3(col, 3.6, 7.5), Vector3(0.63, 0.4, 4.5), tone if j % 2 else IVORY)
			detail.sphere(0.23, at(Vector3(col, 2.57, 6.24)), paint(WARM if j % 2 else PINK), 8)
		var names := ["CHURROS", "TIRO", "BOLETOS", "ELOTES", "PREMIOS"]
		detail.text(names[i], 0.78, 0.03, at(Vector3(x, 0.82, 9.27)), paint(IVORY))
	for s: float in [-1, 1]:
		box(Vector3(s * 10, 3.52, 15), Vector3(0.72, 7.04, 0.72), COPPER, true)
	box(Vector3(0, 6.85, 15), Vector3(21.45, 2.94, 0.55), INK, true)
	signboard("FERIA DEL PUERTO", Vector3(0, 6.85, 15.37), 2.04, WARM)
	for i in 28:
		detail.sphere(0.13, at(Vector3(-10.24 + i * 0.76, 8.17, 15.34)), paint(MINT if i % 2 else PINK), 8)
