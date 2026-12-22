extends "res://scripts/escenario.gd"


func build(p: Vector2) -> void:
	match p:
		StreetLayouts.PALACE:
			_palace()
		StreetLayouts.TERMINAL:
			_terminal()
		StreetLayouts.HOSPITAL:
			_hospital()
		StreetLayouts.CEMETERY:
			_cemetery()


## Los dos edificios vienen de tools/build_colonial.py; aquí quedan sus letreros
func _colonial(id: String) -> bool:
	if ColonialMundo.actual == null:
		return false
	ColonialMundo.actual.edificio(id, Vector2(root.position.x, root.position.z), 0.0, "plaza", CityGrid.SIDEWALK_Y, true)
	return true


func _palace() -> void:
	if _colonial("palacio"):
		signboard("PALACIO DE GOBIERNO", Vector3(0, 11.52, 13.58), 0.62, "3a3a36")
		return
	var stone := "d8bb8d"
	box(Vector3(0, 6, -3.9), Vector3(31, 12, 21.8), "b65b42", true)
	for y: float in [0.6, 6.15, 11.95]:
		box(Vector3(0, y, -3.9), Vector3(31.9, 0.65, 22.6), stone)
	for i in range(-4, 5):
		var x := i * 3.34
		for y: float in [3, 8.9]:
			box(Vector3(x, y, 7.08), Vector3(2.22, 4.1, 0.2), stone)
			box(Vector3(x, y, 7.23), Vector3(1.77, 3.7, 0.18), GLASS)
			trim(Vector3(x, y, 7.35), Vector3(0.09, 3.7, 0.08), IVORY)
			trim(Vector3(x, y + 0.8, 7.35), Vector3(1.8, 0.1, 0.08), IVORY)
		if absi(i) > 2:
			trim(Vector3(x, 7.18, 7.7), Vector3(2.55, 0.25, 1.4), stone)
			trim(Vector3(x, 8, 8.35), Vector3(2.5, 0.13, 0.12), INK)
			for k in range(-4, 5):
				trim(Vector3(x + k * 0.28, 7.6, 8.35), Vector3(0.06, 0.79, 0.06), INK)
	for i in 5:
		box(Vector3(0, 0.11 + i * 0.21, 10.9 - i * 0.37), Vector3(20 - 0.45 * i, 0.22, 8.8 - i * 0.74), stone, true)
	for i in 6:
		var x := -8 + i * 3.2
		drum(Vector3(x, 6.2, 10.8), 0.54, 0.74, 10.4, IVORY, true)
		for y: float in [1.48, 11.25]:
			box(Vector3(x, y, 10.8), Vector3(1.74, 0.68, 1.74), stone)
			drum(Vector3(x, y, 10.8), 1, 1, 0.19, IVORY)
	box(Vector3(0, 12, 9.45), Vector3(20.4, 1.55, 5.8), stone, true)
	signboard("PALACIO DE GOBIERNO", Vector3(0, 12.05, 12.43), 1.35, INK)
	g.prism(Vector3(21, 4.5, 6), at(Vector3(0, 15, 9.45)), paint(IVORY))
	g.cyl(1.19, 1.19, 0.25, at(Vector3(0, 14.4, 12.55)).rotated_local(Vector3.RIGHT, PI / 2), paint("bd8839"), 20)
	drum(Vector3(0, 14.35, -2), 6, 6.6, 4.5, stone, true)
	g.dome(6.1, 6.5, at(Vector3(0, 16.6, -2)), paint("267c72"), 24)
	drum(Vector3(0, 23.6, -2), 1.0, 1.2, 2.4, stone)
	drum(Vector3(0, 27.6, -2), 0.08, 0.1, 7, STEEL)
	for i in 3:
		var tone: String = ["137352", IVORY, "ba362c"][i]
		box(Vector3(i * 1.6 + 0.8, 29.5, -2), Vector3(1.6, 2.75, 0.1), tone)
	g.cyl(0.4, 0.4, 0.13, at(Vector3(2.4, 29.5, -2)).rotated_local(Vector3.RIGHT, PI / 2), paint("856236"), 10)


func _hospital() -> void:
	if _colonial("hospital"):
		signboard("HOSPITAL GENERAL", Vector3(0, 4.32, 13.5), 0.55, "3a3a36")
		box(Vector3(0, 14.02, -4.5), Vector3(13, 0.06, 13), "8f8a7c")
		for s: float in [-1, 1]:
			box(Vector3(s * 2.4, 14.07, -4.5), Vector3(0.9, 0.04, 6.4), IVORY)
		box(Vector3(0, 14.07, -4.5), Vector3(4.2, 0.04, 0.9), IVORY)
		for s: float in [-1, 1]:
			vehicle(Vector3(s * 6.5, 0, 16.0), "e6ede9", false, true)
		return
	var white := "e6ede9"
	var teal := "11847f"
	box(Vector3(0, 12.8, -5), Vector3(31, 25.6, 20), white, true)
	for i in 6:
		var y := 6.8 + i * 3.32
		box(Vector3(0, y, -5), Vector3(31.22, 1.84, 20.24), GLASS)
		box(Vector3(0, y - 1, -5), Vector3(31.42, 0.22, 20.48), teal)
		for j in range(-7, 8):
			trim(Vector3(j * 2.07, y, 5.16), Vector3(0.14, 1.9, 0.14), white)
	for s: float in [-1, 1]:
		box(Vector3(s * 12.7, 13, 5.28), Vector3(4.6, 26, 1.05), teal, true)
		cross_mark(Vector3(s * 12.7, 22.2, 5.91), 3.4, IVORY)
	box(Vector3(0, 18.7, 5.56), Vector3(20.7, 3, 0.62), INK)
	signboard("HOSPITAL GENERAL", Vector3(0, 18.7, 5.94), 1.72, MINT)
	box(Vector3(0, 2.15, 5.25), Vector3(12, 4.3, 0.55), GLASS, true)
	box(Vector3(0, 4.42, 9.2), Vector3(19.8, 1.36, 8.4), "ae3342", true)
	signboard("URGENCIAS", Vector3(0, 4.42, 13.49), 1.3, IVORY)
	for s: float in [-1, 1]:
		box(Vector3(s * 9.3, 2, 12.85), Vector3(0.52, 4, 0.52), STEEL, true)
		vehicle(Vector3(s * 6.5, 0, 10.8), white, false, true)
		trim(Vector3(s * 3.6, 3.67, 9.5), Vector3(6, 0.11, 0.34), MINT)
	# Losa de aterrizaje a nivel de la H y sin obstáculos en el radio del rotor.
	var pad := Vector3(0, 26.26, -5)
	drum(pad - Vector3.UP * 0.35, 9.7, 9.7, 0.7, INK, true, 36)
	g.torus(7.3, 7.66, at(pad), paint(IVORY), 40)
	box(pad + Vector3.UP * 0.04, Vector3(3.55, 0.05, 0.86), IVORY)
	for s: float in [-1, 1]:
		box(pad + Vector3(s * 1.78, 0.04, 0), Vector3(0.86, 0.05, 6.4), IVORY)
	for i in 18:
		box(pad + Vector3.BACK.rotated(Vector3.UP, TAU * i / 18) * 9.3, Vector3(0.4, 0.25, 0.4), MINT)


func _terminal() -> void:
	box(Vector3(0, 0.015, 2), Vector3(33, 0.03, 29), "576062")
	box(Vector3(0, 4, -11.2), Vector3(32, 8, 9), "dec9a1", true)
	box(Vector3(0, 2.4, -6.63), Vector3(31.3, 4.5, 0.16), GLASS)
	box(Vector3(0, 8.35, -11.2), Vector3(33, 1.43, 10), INK)
	signboard("CENTRAL DE AUTOBUSES", Vector3(0, 8.4, -6.13), 1.89, WARM)
	for i in 5:
		var x := (i - 2) * 6.3
		for s: float in [-1, 1]:
			var roof := at(Vector3(x + s * 1.57, 5.93, 0)).rotated_local(Vector3.BACK, s * 0.25)
			g.box(Vector3(3.31, 0.26, 14.4), roof, paint(IVORY), true)
			trim(Vector3(x + s * 2.38, 0.06, 3), Vector3(0.11, 0.03, 16), IVORY)
		box(Vector3(x + 2.94, 3.07, 5.8), Vector3(0.38, 6.22, 0.38), STEEL, true)
		box(Vector3(x, 5.22, 7.18), Vector3(2.42, 1.26, 0.18), INK)
		signboard("0%d" % (i + 1), Vector3(x, 5.22, 7.32), 1.08, MINT)
		if i != 2:
			vehicle(Vector3(x, 0.05, 1 + (i % 2) * 3), COPPER if i % 2 else "126d80", true)
			detail.text("COBRE", 0.34, 0.02, at(Vector3(x, 2.9, 6.23 + (i % 2) * 3)), paint(WARM))


func _cemetery() -> void:
	box(Vector3(0, 0.01, 0), Vector3(32, 0.03, 32), "738057")
	box(Vector3(0, 0.04, 0), Vector3(4.4, 0.04, 32), "bcaa87")
	box(Vector3(0, 0.05, 3), Vector3(32, 0.03, 2.2), "bcaa87")
	box(Vector3(0, 1, -16), Vector3(32, 2, 0.5), "9b8e78", true)
	for s: float in [-1, 1]:
		box(Vector3(s * 16, 1, 0), Vector3(0.5, 2, 32), "9b8e78", true)
		box(Vector3(s * 9.5, 1, 16), Vector3(13, 2, 0.5), "9b8e78", true)
		box(Vector3(s * 3.15, 2.5, 16), Vector3(1.1, 5, 1.1), IVORY, true)
		for z in [-12, -3, 6, 13]:
			drum(Vector3(14 * s, 1.1, z), 0.22, 0.29, 2.2, "71513c", true, 7)
			drum(Vector3(14 * s, 5, z), 0.15, 1.36, 8, "214a39", false, 8)
		for x: float in [5, 10]:
			var hall := Vector3(x * s, 0, -11.5)
			box(hall + Vector3.UP * 2.1, Vector3(4.3, 4.2, 5), IVORY, true)
			g.dome(2.15, 1.75, at(hall + Vector3.UP * 4.2), paint("546e65"))
			box(hall + Vector3(0, 1.55, 2.54), Vector3(1.7, 3.1, 0.15), INK)
			cross_mark(hall + Vector3(0, 6.3, 0), 1.22, IVORY)
		for row in 5:
			for col in 3:
				var grave := Vector3((4 + col * 3.6) * s, 0, -6 + row * 3.25 + (3 if row > 2 else 0))
				box(grave + Vector3.UP * 0.22, Vector3(1.56, 0.44, 2.33), "bfb5a0", true)
				box(grave + Vector3(0, 0.92, -0.86), Vector3(1.02, 1.3, 0.28), IVORY, true)
				trim(grave + Vector3(0, 1.03, -0.69), Vector3(0.12, 0.61, 0.05), STEEL)
				trim(grave + Vector3(0, 1.12, -0.69), Vector3(0.45, 0.11, 0.05), STEEL)
				detail.sphere(0.14, at(grave + Vector3(0.46, 0.55, 0.46)), paint(WARM), 6)
	box(Vector3(0, 5, 16), Vector3(11.8, 1.65, 0.65), INK, true)
	signboard("PANTEÓN MUNICIPAL", Vector3(0, 5, 16.38), 0.96, IVORY)
