extends RefCounted

## Guías de farolitos de papel en la cuesta. Los soportes se hincan detrás
## de las banquetas y se omite la guía completa si cualquiera cae en un paso.
static func san_roque(m: ColonialMundo) -> void:
	var curva := Curve2D.new()
	for p: Vector2 in Ensanche.calles["Cuesta de San Roque"]:
		curva.add_point(p)
	var g := GeoBatch.new()
	var hechos := 0
	for t: float in [26.0, 45.0, 63.0, 77.0, 92.0]:
		var eje := curva.sample_baked(t)
		var dir := (curva.sample_baked(t+2) - curva.sample_baked(t-2)).normalized()
		var normal := dir.orthogonal()
		var anclas: Array[Vector3] = []
		var nivel := CityGrid.ground_y(eje.x, eje.y) + 6.45
		for s: float in [-1.0, 1.0]:
			var punto := eje + normal * s * (StreetPlan.CALLE + ColonialMundo.ANCHO + 0.38)
			if StreetPlan.street_distance(punto) < StreetPlan.AVENIDA + 2.2 or m.ocupado(punto):
				continue
			var en_paso := false
			for pasos: Array in Ensanche.CALLEJONES:
				if punto.distance_to(Geometry2D.get_closest_point_to_segment(punto, pasos[0], pasos[1])) < 4.4:
					en_paso = true
			if not en_paso:
				anclas.append(Vector3(punto.x, nivel, punto.y))
		if anclas.size() != 2:
			continue
		for p in anclas:
			var h := nivel - CityGrid.ground_y(p.x, p.z) + 0.44
			g.cyl(0.057, 0.097, h, Transform3D(Basis.IDENTITY, p + Vector3.UP * (0.17 - h * 0.5)), g.material(Color("524035")), 7)
		g.cable(anclas[0], anclas[1], 1.05, 16, g.material(Color("272830")))
		for k in range(1, 16):
			var u := k / 16.0
			var centro := anclas[0].lerp(anclas[1], u) + Vector3.DOWN * (4.2 * u * (1.0-u) + 0.207)
			var tono := Color(["ba3936","f6bf52","dae5cb","378c90","d77b40"][(k+hechos*2)%5])
			var tf := Transform3D(Basis.from_scale(Vector3(1.0,1.2,1.0)), centro)
			g.sphere(0.175, tf, g.material(tono), 8)
			g.cyl(0.069,0.07,0.45, Transform3D(Basis.IDENTITY, centro), g.material(Color("452c28")), 6)
		hechos += 1
	if hechos:
		g.commit(m, 100.0)


## Agaves del traspatio. Una roseta de hojas curvas, ancladas a ras de suelo.
static func jardines(m: ColonialMundo, plan: LotPlanner) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 469
	var g := GeoBatch.new()
	for k in 152:
		var origen := Vector2(rng.randf_range(-795, -480), rng.randf_range(326, 412))
		if Ensanche.shore(origen) < 19.0:
			continue
		for j in 4:
			var p := origen + Vector2.from_angle(j * 2.4 + k) * (j * 0.85)
			var lote := LotPlanner.rect_polygon(p, Vector2(1.36, 1.36), 0.0)
			if not plan.fits(lote, 1.9, 1.0):
				continue
			var pie := CityGrid.lift(Vector3(p.x, -0.08, p.y))
			var talla := rng.randf_range(0.58, 1.14)
			for hoja in 11:
				var eje := Vector3.RIGHT.rotated(Vector3.UP, k + hoja * 2.4)
				var fuera := eje * talla
				var lado := fuera.cross(Vector3.UP) * 0.147
				var c := pie + fuera * 0.31 + Vector3.UP * talla * 0.38
				var alto := 0.52 + hoja * 0.06
				var punta := pie + fuera * (1.0 - 0.065 * hoja) + Vector3.UP * talla * alto
				var tono := g.material(Color("406757").lerp(Color("93a557"), hoja / 12.0))
				g.quad(pie, c - lado, punta, c + lado, Vector3.UP, tono)
				g.quad(pie, c + lado, punta, c - lado, Vector3.DOWN, tono)
			plan.claim(lote)
	g.commit(m, 210.0).set_meta("movil", true)


## Hileras de frutales entre el caserío y la costera. Se apartan antes de sembrar.
static func huerta(m: ColonialMundo, plan: LotPlanner) -> void:
	var arboles := KitBatch.new()
	arboles.sector_size = 200.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 117
	for fila in 5:
		for lugar in 9:
			var p := Vector2(-583.0 + lugar * 6.5 + fila * 1.65, 327.0 + fila * 6.4 - lugar * 1.75)
			p += Vector2(rng.randf_range(-0.67, 0.67), rng.randf_range(-0.5, 0.5))
			var cuadro := LotPlanner.rect_polygon(p, Vector2(4.2, 4.2), 0.0)
			if not plan.fits(cuadro, 2.7, 0.2) or CityTerrain.normal_at(p.x, p.y).y < 0.83:
				continue
			var base := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.65, 1.01))
			var pie := Transform3D(base, CityGrid.lift(Vector3(p.x, 0, p.y)))
			arboles.add("fresno_4", KitBatch.settle("fresno_4", pie), Color.BLACK, true)
			plan.claim(cuadro)
	arboles.commit(m, 204.0, 220.0)
