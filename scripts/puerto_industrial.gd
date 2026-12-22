extends "res://scripts/escenario.gd"


func bridge(parent: Node3D, a: Vector2, b: Vector2, half: float) -> void:
	var mid := a.lerp(b, 0.5)
	var ya := CityGrid.deck_y(a.x, a.y)
	var yb := CityGrid.deck_y(b.x, b.y)
	site(parent, "Puente del Pacífico", mid, (ya + yb) * 0.5)
	var span := a.distance_to(b)
	var grade := (yb - ya) / span
	# Dos pórticos en las márgenes. Ningún tirante invade los carriles.
	for s: float in [-1, 1]:
		var z := s * span * 0.36
		var y := z * grade
		for side: float in [-1, 1]:
			var foot := Vector3(side * (half + 0.8), y - 2.0, z)
			var head := Vector3(side * 3.4, y + 36.0, z)
			beam(foot, head, 1.7, IVORY, true)
			beam(foot + Vector3(0, 0, s * 0.89), head + Vector3(0, 0, s * 0.89), 0.18, MINT)
			box(head, Vector3(1.84, 0.38, 1.84), WARM)
			for i in 6:
				for direction: float in [-1, 1]:
					var run := (3.0 + i * 2.14) * direction
					var anchor := Vector3(side * (half - 0.15), (z + run) * grade + 1.1, z + run)
					var top := foot.lerp(head, 0.5 + i * 0.083)
					beam(top, anchor, 0.115, "ecaa59")
					trim(anchor, Vector3(0.46, 0.58, 0.46), STEEL)
			beam(Vector3(side * half, y + 0.48, z), Vector3(side * half, (z + 14 * s) * grade + 0.48, z + 14 * s), 0.93, STEEL, true)
		box(Vector3(0, y + 32, z), Vector3(8.4, 1.65, 1.3), IVORY)
		box(Vector3(0, y + 11.3, z), Vector3(14.6, 1.8, 1.35), INK, true)
		signboard("PUENTE DEL PACÍFICO", Vector3(0, y + 11.3, z + s * 0.75), 1.1, WARM, 0 if s > 0 else PI)
	for s: float in [-1, 1]:
		beam(Vector3(s * half, ya - root.position.y, -span / 2), Vector3(s * half, yb - root.position.y, span / 2), 0.26, MINT)
	finish(640)


func refinery(parent: Node3D) -> Node3D:
	var p := StreetLayouts.REFINERY
	site(parent, "Refinería del Norte", p, CityGrid.ground_y(p.x, p.y))
	box(Vector3(0, -0.32, 0), Vector3(66, 0.8, 34), "837d72")
	for x: float in [-24, -10]:
		for z: float in [-8, 7]:
			var tank := Vector3(x, 0, z)
			drum(tank + Vector3.UP * 5.2, 6.15, 6.15, 10.4, "c5c4b8", true, 24)
			drum(tank + Vector3.UP * 10.95, 0.85, 6.28, 1.1, IVORY, false, 24)
			drum(tank + Vector3.UP * 7.4, 6.22, 6.22, 1.15, COPPER, false, 24)
			for y: float in [2, 5, 10]:
				detail.torus(6.06, 6.27, at(tank + Vector3.UP * y), paint(STEEL), 24)
			signboard("PC", tank + Vector3(0, 4.1, 6.22), 1.85, INK)
	for i in 3:
		var foot := Vector3(4 + 7.1 * i, 0, -6 + i * 4.5)
		var height := 26.0 + i * 5.0
		drum(foot + Vector3.UP * height / 2, 2.05, 2.25, height, STEEL, true)
		g.dome(2.05, 1.8, at(foot + Vector3.UP * height), paint("bcb8aa"))
		for level in range(4, int(height), 5):
			drum(foot + Vector3.UP * level, 2.89, 2.89, 0.36, "dda33c")
			detail.torus(2.76, 2.88, at(foot + Vector3.UP * (level + 1)), paint(IVORY), 16)
		trim(foot + Vector3(2.5, height / 2, 0), Vector3(0.34, height, 0.35), "e2b447")
		box(foot + Vector3.UP * (height + 1.95), Vector3(0.45, 0.35, 0.45), WARM)
	for i in 4:
		var z := 11.0 + i * 0.83
		var color := "d69d42" if i % 2 else STEEL
		beam(Vector3(-3, 4, z), Vector3(30, 4, z), 0.56, color)
		beam(Vector3(30, 4, z), Vector3(30, 4, -8), 0.43, color)
	for x in range(-3, 31, 6):
		box(Vector3(x, 1.9, 12.3), Vector3(0.5, 3.8, 3.5), STEEL, true)
	box(Vector3(8, 5.6, 14), Vector3(21, 3, 0.6), INK)
	signboard("REFINERÍA NORTE", Vector3(8, 5.6, 14.38), 1.83, WARM)
	var tip := Vector3(27, 49, -10)
	drum(tip * Vector3(1, 0.5, 1), 0.68, 1.3, 49, STEEL, true)
	for i in 5:
		drum(tip - Vector3.UP * (1 + i * 2), 0.97, 0.97, 1.7, COPPER if i % 2 else IVORY)
	for s: float in [-1, 1]:
		beam(tip + Vector3(4 * s, -49, 0), tip + Vector3(0, -12, 0), 0.46, STEEL)
	var fire := GeoBatch.new()
	fire.cyl(0.06, 1.36, 5.8, at(Vector3(0, 2.9, 0)), fire.material(Color("ff6f19"), 0.3, 0, 1), 8)
	fire.cyl(0.1, 1.5, 2.8, at(Vector3(0, 1.4, 0)), paint(WARM), 8)
	var flame := fire.commit(root, 570, false)
	flame.position = tip
	finish(620)
	return flame


## Silueta de cantera, con túnica plegada y brazos abiertos hacia la ciudad.
func statue(parent: Node3D) -> void:
	var p := StreetLayouts.CHRIST
	site(parent, "Cristo del Puerto", p, CityGrid.ground_y(p.x, p.y), 0.98)
	var stone := "eee7d5"
	drum(Vector3(0, 0.08, 0), 8.7, 9, 0.4, "ad9475", true, 24)
	drum(Vector3(0, 3.2, 0), 4.3, 5.8, 6, "896954", true, 12)
	drum(Vector3(0, 6.4, 0), 4.85, 4.85, 0.7, IVORY, true)
	drum(Vector3(0, 7, 0), 4.55, 4.55, 0.35, WARM)
	signboard("CRISTO DEL PUERTO", Vector3(0, 3.3, 5.3), 0.58, IVORY)
	drum(Vector3(0, 14.1, 0), 2.52, 4.2, 14, stone, true, 12)
	drum(Vector3(0, 23.1, 0), 3.45, 2.52, 4.2, stone, true, 12)
	for i in 14:
		var radial := Vector3.BACK.rotated(Vector3.UP, TAU * i / 14.0)
		beam(radial * 3.96 + Vector3.UP * 7.4, radial * 2.2 + Vector3.UP * 22.4, 0.52, "d5ccb8")
	for s: float in [-1, 1]:
		var shoulder := Vector3(s * 2.5, 24, 0)
		var wrist := Vector3(s * 13.0, 25.3, 0.7)
		var sleeve := Transform3D(Basis(Quaternion(Vector3.UP, (wrist - shoulder).normalized())), shoulder.lerp(wrist, 0.5))
		g.cyl(1.08, 2.23, 10.75, sleeve, paint(stone), 10, true)
		beam(shoulder + Vector3(0, -3.4, 0), wrist + Vector3(0, -0.9, 0), 0.85, stone)
		g.sphere(1, at(wrist + Vector3(0.86 * s, 0.18, 0)).scaled_local(Vector3(1.55, 0.58, 0.78)), paint(stone))
		beam(Vector3(s * 2.6, 24.6, 1.96), Vector3(0, 20.7, 2.54), 0.34, "d0c4aa")
		trim(Vector3(0.67 * s, 28.35, 1.88), Vector3(0.56, 0.12, 0.18), "af9984")
	drum(Vector3(0, 26, 0), 1.2, 1.5, 2.35, stone)
	g.sphere(2.1, at(Vector3(0, 28.45, -0.27)).scaled_local(Vector3(1.07, 1.25, 0.94)), paint("c6bda9"), 14)
	g.sphere(1.74, at(Vector3(0, 28, 0.65)).scaled_local(Vector3(0.93, 1.22, 0.79)), paint(stone), 14)
	trim(Vector3(0, 28.02, 2.02), Vector3(0.35, 0.64, 0.34), stone)
	drum(Vector3(0, 26.74, 1.06), 1.38, 0.54, 1.64, "d2c8b1")
	g.torus(3.2, 3.4, at(Vector3(0, 28.9, -1.9)).rotated_local(Vector3.RIGHT, PI / 2), paint(WARM), 32)
	finish(710)


func ship(parent: Node3D) -> void:
	var p := StreetLayouts.CRUISE
	site(parent, "Reina del Cobre", p, Isla.SEA_Y - 0.25 if Costa.activa() else CityGrid.ground_y(p.x, p.y) + 0.15)
	# El casco se estrecha hacia la proa. La cubierta superior lleva alberca a popa.
	var sections := [Vector2(-30, 4), Vector2(-27, 6.7), Vector2(19, 6.7), Vector2(26, 4.3), Vector2(31, 0.05)]
	for i in sections.size() - 1:
		var a: Vector2 = sections[i]
		var b: Vector2 = sections[i + 1]
		var a_top := Vector3(a.x, 5.2, a.y)
		var b_top := Vector3(b.x, 5.2, b.y)
		var mirror := Vector3(1, 1, -1)
		g.quad(a_top, b_top, b_top * mirror, a_top * mirror, Vector3.UP, paint("c9915f"))
		for s: float in [-1, 1]:
			var side := Vector3(1, 1, s)
			var base_a := Vector3(a.x * 0.94, -0.6, a.y * 0.79) * side
			var base_b := Vector3(b.x * 0.94, -0.6, b.y * 0.79) * side
			var upper_a := a_top * side
			var upper_b := b_top * side
			g.quad(base_a, base_b, upper_b, upper_a, Vector3.BACK * s, paint(INK))
			beam(upper_a, upper_b, 0.32, WARM)
			beam(upper_a + Vector3.UP, upper_b + Vector3.UP, 0.12, IVORY)
			for j in 7:
				var post := upper_a.lerp(upper_b, j / 7.0)
				trim(post + Vector3.UP * 0.5, Vector3(0.09, 1, 0.09), IVORY)
	g.quad(Vector3(-30, 5.2, -4), Vector3(-30, 5.2, 4), Vector3(-28.2, -0.6, 3.16), Vector3(-28.2, -0.6, -3.16), Vector3.LEFT, paint(INK))
	g.collider_box(Vector3(51, 5.2, 12.7), at(Vector3(-2, 2.6, 0)))
	g.collider_box(Vector3(6.5, 5.2, 6), at(Vector3(26, 2.6, 0)))
	for i in 4:
		var y := 6.4 + 2.45 * i
		var length := 43.0 - i * 4.5
		var width := 11.7 - i * 0.55
		box(Vector3(2, y, 0), Vector3(length, 2.42, width), IVORY, true)
		box(Vector3(2, y + 0.2, 0), Vector3(length + 0.08, 1.25, width + 0.08), GLASS)
		box(Vector3(2, y + 1.14, 0), Vector3(length + 0.95, 0.28, width + 0.92), IVORY)
		for s: float in [-1, 1]:
			for j in range(-8 + i, 9 - i):
				trim(Vector3(2 + j * 2.46, y, s * (width / 2 + 0.1)), Vector3(0.13, 2.2, 0.18), IVORY)
	for s: float in [-1, 1]:
		signboard("REINA DEL COBRE", Vector3(7, 3.58, 6.63 * s), 1.42, IVORY, 0 if s > 0 else PI)
		for x in range(-17, 18, 5):
			box(Vector3(x, 6.04, s * 6.38), Vector3(4.1, 0.94, 1.1), "f46a29")
			trim(Vector3(x, 6.58, s * 6.38), Vector3(3.55, 0.22, 1.1), IVORY)
		g.sphere(1.58, at(Vector3(10, 16.1, s * 2.6)), paint(IVORY), 12)
	box(Vector3(-24, 5.48, 0), Vector3(7, 0.6, 8.5), IVORY)
	box(Vector3(-24, 5.8, 0), Vector3(6, 0.08, 7.6), "1bc4cc")
	box(Vector3(-4, 16.7, 0), Vector3(6, 3.9, 4.5), COPPER, true)
	box(Vector3(-4, 18.72, 0), Vector3(6.3, 0.54, 4.7), INK)
	for x in [-6, -4, -2]:
		drum(Vector3(x, 19.4, 0), 0.77, 0.77, 1.25, STEEL)
	beam(Vector3(5, 14, 0), Vector3(5, 21.2, 0), 0.28, IVORY)
	box(Vector3(5, 20.8, 0), Vector3(0.4, 0.32, 5.3), IVORY)
	finish(540)


func mine() -> void:
	var rock := "655044"
	var timber := "96572f"
	# Los estribos y el techo forman dos galerías abiertas por ambos extremos.
	# La comunicación central deja siete metros para cambiar de galería.
	for s: float in [-1, 1]:
		box(Vector3(14.15 * s, 2.8, 0), Vector3(4.6, 5.7, 30), rock, true)
		box(Vector3(0, 2.8, s * 9.65), Vector3(6.2, 5.7, 10.7), rock, true)
		for x: float in [-7.5, 7.5]:
			for dx: float in [-4.1, 4.1]:
				box(Vector3(x + dx, 2.65, s * 15.05), Vector3(0.58, 5.3, 1), timber, true)
			box(Vector3(x, 5.18, s * 15), Vector3(9.3, 0.62, 1.15), timber, true)
			for dx: float in [-1, 1]:
				beam(Vector3(x + 4 * dx, 3.25, s * 15.5), Vector3(x + 2.38 * dx, 5.14, s * 15.5), 0.4, timber)
		box(Vector3(0, 7, s * 15.35), Vector3(19, 2.3, 0.55), "392e28")
		signboard("MINA LA ESPERANZA", Vector3(0, 7, s * 15.7), 1.47, IVORY, 0 if s > 0 else PI)
	box(Vector3(0, 6.9, 0), Vector3(32.9, 3, 30), rock, true)
	for i in 7:
		var x := -13.2 + 4.4 * i
		for j in 5:
			var h := 2.4 + 2.4 * sin(1.7 * i + j) + (3 - absf(i - 3)) * 1.45
			drum(Vector3(x, 8.2 + h * 0.5, j * 5.5 - 11), 1.72, 3.8, h + 0.45, "806049" if (i + j) % 2 else "947052", true, 7)
	for x: float in [-7.5, 7.5]:
		# Una vía por el borde deja el centro de cada túnel libre para circular.
		for z in range(-14, 15, 2):
			trim(Vector3(x - 2.35, 0.04, z), Vector3(2.1, 0.06, 0.24), timber)
		for offset: float in [-3, -1.7]:
			trim(Vector3(x + offset, 0.1, 0), Vector3(0.08, 0.09, 30), STEEL)
		for z in [-10, -5, 0, 5, 10]:
			trim(Vector3(x, 5.16, z), Vector3(8.76, 0.4, 0.52), timber)
			box(Vector3(x, 4.9, z), Vector3(1.2, 0.14, 0.34), WARM)
		for z in [-9, 9]:
			var cart := Vector3(x - 2.35, 0.97, z)
			box(cart, Vector3(1.52, 1.04, 2.56), "733c27", true)
			for s: float in [-1, 1]:
				for t: float in [-1, 1]:
					detail.cyl(0.34, 0.34, 0.16, at(cart + Vector3(s * 0.68, -0.62, t * 0.8)).rotated_local(Vector3.BACK, PI / 2), paint(STEEL), 8)
			g.dome(0.74, 0.43, at(cart + Vector3.UP * 0.45), paint("37312d"))
	# Castillete con polea y crucetas por encima del corte de roca.
	for s: float in [-1, 1]:
		for t: float in [-1, 1]:
			beam(Vector3(s * 4, 9, t * 5), Vector3(s * 2, 26, t * 2), 0.5, timber)
			beam(Vector3(s * 3, 16, t * 3.7), Vector3(-s * 2, 25, t * 2), 0.26, STEEL)
	box(Vector3(0, 25.7, 0), Vector3(6.5, 0.52, 5), timber, true)
	g.torus(1.82, 2.14, at(Vector3(0, 27, 0)).rotated_local(Vector3.RIGHT, PI / 2), paint(STEEL), 20)
	for i in 4:
		g.box(Vector3(0.15, 4, 0.15), at(Vector3(0, 27, 0)).rotated_local(Vector3.BACK, i * PI / 4), paint(STEEL))
