extends Node3D

## Construcción por barrio. La geometría estática comparte materiales y los
## volúmenes de colisión se reservan para las piezas que se pueden alcanzar.
const Neighborhoods := preload("res://scripts/neighborhoods.gd")
var g: GeoBatch
var _buildings: Neighborhoods
var _palms: Array[Vector3]
var _rng := RandomNumberGenerator.new()


func build(palms: Array[Vector3], buildings: Neighborhoods) -> void:
	_buildings = buildings
	_palms = palms
	_rng.seed = 705
	for zone in StreetPlan.active:
		g = GeoBatch.new()
		match zone:
			StreetPlan.ROTONDA:
				_sun()
			StreetPlan.PORT:
				_yard()
			StreetPlan.HILLS:
				_mirador()
			StreetPlan.COAST:
				_marina()
			StreetPlan.ARENA:
				_stadium()
		g.commit(self, 335.0, false)


func _at(p: Vector2, y := 0.04, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), CityGrid.lift(Vector3(p.x, y, p.y)))


func _part(base: Transform3D, x: float, y: float, z: float) -> Transform3D:
	return base.translated_local(Vector3(x, y, z))


func _box(base: Transform3D, offset: Vector3, size: Vector3, color: String, solid := false) -> void:
	g.box(size, base.translated_local(offset), g.material(Color(color)), solid)


func _label(base: Transform3D, caption: String, size: float, color := "fff1cb") -> void:
	g.text(caption, size, 0.025, base, g.material(Color(color)))


func _palm(p: Vector2) -> void:
	if StreetPlan.street_distance(p) >= 10.0:
		_palms.append(Vector3(p.x, 0.04, p.y))


func _sun() -> void:
	var center := Vector2(-52, -52)
	var plaza := _at(center, 0.08, PI * 0.25)
	var stone := g.material(Color("c99360"))
	var gold := g.material(Color("ffb42e"), 0.36, 0.65)
	var copper := g.material(Color("b4502e"), 0.55, 0.5)
	var turquoise := g.material(Color("1f827d"), 0.33)
	# La fuente se escalona sobre la subida. El sol mira al primer crucero.
	g.cyl(10.0, 10.6, 4.8, _part(plaza, 0, 0, 0), stone, 32, true)
	g.cyl(9.65, 9.65, 0.18, _part(plaza, 0, 2.44, 0), turquoise, 32)
	g.torus(9.45, 10.15, _part(plaza, 0, 2.56, 0), stone, 32)
	g.cyl(3.5, 5.0, 1.4, _part(plaza, 0, 3.15, 0), copper, 16, true)
	for side in [-1.0, 1.0]:
		var fork := _part(plaza, side * 2.2, 7.4, 0)
		fork.basis *= Basis(Vector3.BACK, -side * 0.36)
		g.box(Vector3(1.4, 9.5, 1.8), fork, copper, true)
	var sun := _part(plaza, 0, 14.0, 0)
	sun.basis *= Basis(Vector3.RIGHT, PI / 2.0)
	g.torus(3.65, 4.65, sun, gold, 32)
	g.cyl(2.85, 2.85, 0.85, sun, gold, 28)
	for i in 16:
		var spoke := plaza
		spoke.basis *= Basis(Vector3.BACK, TAU * i / 16.0)
		spoke.origin = sun.origin
		g.prism(Vector3(1.15, 2.8 if i % 2 == 0 else 1.7, 0.6), _part(spoke, 0, 5.4, 0), gold)
	for i in 12:
		var p := center + Vector2.from_angle(TAU * i / 12.0) * 14.0
		_palm(p)
	# Los postes de la explanada marcan los huecos entre las seis salidas.
	for p: Vector2 in [Vector2(-19,-38), Vector2(-38,-19), Vector2(-66,-86), Vector2(-86,-66)]:
		var post := _at(p)
		g.cyl(0.08,0.16,5.4,_part(post,0,2.7,0),copper,8,true)
		g.sphere(0.5,_part(post,0,5.6,0),g.material(Color("ffdd8c"),0.4,0.0,1.15))
	for p: Vector2 in [Vector2(-81,-22), Vector2(-23,-82), Vector2(-83,-35), Vector2(-22,-68)]:
		_kiosk(p, "d7583c", 0.0)


func _kiosk(p: Vector2, color: String, yaw: float) -> void:
	if StreetPlan.street_distance(p) < 11.5:
		return
	var base := _at(p, 0.04, yaw)
	_box(base, Vector3(0, 0.25, 0), Vector3(4.8, 1.65, 2.6), "35645e", true)
	for side in [-1, 1]:
		_box(base, Vector3(side * 2.15, 1.65, 0), Vector3(0.13, 3.3, 0.15), "ede1bc")
	for i in 9:
		_box(base, Vector3((i - 4) * 0.63, 3.25, 0), Vector3(0.63, 0.26, 3.6), color if i % 2 == 0 else "fff4d1")
	_box(base, Vector3(0, 1.09, 0), Vector3(5.25, 0.12, 3.1), "daab6a")


func _yard() -> void:
	for p: Vector2 in [Vector2(-75,-244), Vector2(71,-178), Vector2(-25,-283)]:
		_crane(p)
	var depots := {
		Vector2(-78,-182): ["galpao_chapa", 0.0, "FLETES DEL MAR"],
		Vector2(80,-232): ["oficina", PI, "TALLER DIÉSEL"],
		Vector2(40,-286): ["nave_a", 0.0, "BODEGA 04"],
		Vector2(66,-132): ["nave_r", PI, "GRÚAS COBRE"],
	}
	for p: Vector2 in depots:
		var lot: Array = depots[p]
		var meters := 8.0 if lot[0] == "nave_r" else 9.0 if lot[0] == "nave_a" else 9.8
		_buildings.place_lot(lot[0], p, lot[1], meters, lot[2])
	var paints := ["a6402c", "dc912d", "25576a", "288885", "d6ceac"]
	for x in range(-84, 90, 14):
		for z in range(-291, -119, 10):
			var p := Vector2(x, z)
			if StreetPlan.street_distance(p) < 15.0 or _rng.randf() < 0.24:
				continue
			if p.distance_to(Vector2(-82,-280)) < 11 or p.distance_to(Vector2(-65,-280)) < 11 or p.distance_to(Vector2(-75,-244)) < 12 or p.distance_to(Vector2(71,-178)) < 12 or p.distance_to(Vector2(-25,-283)) < 12:
				continue
			var reserved := false
			for depot: Vector2 in depots:
				if absf(p.x - depot.x) < 16.0 and absf(p.y - depot.y) < 12.0:
					reserved = true
					break
			if reserved:
				continue
			var base := _at(p)
			var count := _rng.randi_range(1, 3)
			_box(base, Vector3(0,-0.9,0), Vector3(11.8,2.2,3.7), "6a6456", true)
			for i in count:
				var bin_at := _part(base, 0, 1.75 + 3.1 * i, 0)
				var paint: String = paints[_rng.randi() % paints.size()]
				_box(bin_at, Vector3.ZERO, Vector3(11.7,3.1,3.6), paint, true)
				for side in [-1.0, 1.0]:
					for rib in range(-5, 6):
						_box(bin_at, Vector3(rib, 0, side * 1.81), Vector3(0.11,2.88,0.1), paint)
					_box(bin_at, Vector3(5.87,0,side * 0.88), Vector3(0.11,2.98,0.1), "bcc2b4")
	for x in [-82, -65]:
		var tower := _at(Vector2(x,-280))
		for i in 6:
			g.cyl(3.1 - i * 0.28, 3.38 - i * 0.28, 6.0, _part(tower,0,2.5 + 6.0*i,0), g.material(Color("d6543b" if i % 2 == 0 else "e2d7b5")), 12, true)


func _crane(p: Vector2) -> void:
	var base := _at(p, 0.04, -0.35)
	var steel := g.material(Color("e89a25"))
	for side in [-1.0, 1.0]:
		_box(base, Vector3(side*4,8,0), Vector3(1.5,20,3.2), "e89a25", true)
		_box(base, Vector3(side*4,0,0), Vector3(3.7,3.6,6.4), "2a3941", true)
	_box(base, Vector3(0,18,0), Vector3(12,2,5), "e89a25", true)
	_box(base, Vector3(0,23,0), Vector3(1.4,10,1.8), "e89a25")
	_box(base, Vector3(1.8,20,1.7), Vector3(4,2.6,3.4), "294555")
	_box(base, Vector3(7,22,0), Vector3(36,1,1.4), "e89a25", true)
	_box(base, Vector3(-9,21,0), Vector3(5,3.6,3.6), "5d6463")
	for i in 9:
		var beam := _part(base, -9 + 4*i,23.1,0)
		beam.basis *= Basis(Vector3.BACK, 0.44 if i % 2 else -0.44)
		g.box(Vector3(4.6,0.32,0.5), beam, steel)
	_box(base, Vector3(7,24.1,0), Vector3(36,0.35,0.8), "e89a25")
	_box(base, Vector3(19,17,0), Vector3(0.12,10,0.12), "23323a")
	g.torus(0.48,0.82, _part(base,19,12,0) * Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3.ZERO), steel, 12)
	_label(_part(base,0,18,2.54), "ADUANA", 1.65, "273541")


func _mirador() -> void:
	var homes: Array[Vector2] = []
	for x in [-332, -283, -230, -185]:
		for z in range(-80, 89, 24):
			var p := Vector2(x,z)
			if StreetPlan.street_distance(p) < 15.5 or p.distance_to(Vector2(-334,-73)) < 26.0:
				continue
			homes.append(p)
			var home: String = Neighborhoods.HOMES[(homes.size() - 1) % Neighborhoods.HOMES.size()]
			var yaw := PI * 0.5 if x == -332 or x == -230 else -PI * 0.5
			_buildings.place_lot(home, p, yaw, 7.8 if home.begins_with("villa_") else 6.0)
	var base := _at(Vector2(-334,-73), 0.04, PI * 0.5)
	var cream := g.material(Color("f2d69f"))
	var teal := g.material(Color("337873"), 0.45, 0.5)
	g.cyl(13.0,14.0,4.0,base,cream,24,true)
	g.cyl(8.6,8.6,10.0,_part(base,0,7,0),cream,24,true)
	g.dome(8.8,8.8,_part(base,0,12,0),teal,24)
	g.torus(8.1,9.2,_part(base,0,12,0),teal,24)
	for i in 12:
		var window := base
		window.basis *= Basis(Vector3.UP, TAU*i/12.0)
		_box(window, Vector3(0,7.5,8.5), Vector3(1.65,4.2,0.28), "274757")
	var telescope := _part(base,0,19.5,6)
	telescope.basis *= Basis(Vector3.RIGHT,1.03)
	g.cyl(1.85,1.4,11.0,telescope,teal,14)
	g.cyl(2.05,2.05,1.1,_part(telescope,0,5.25,0),cream,14)
	g.cyl(1.65,1.65,0.1,_part(telescope,0,5.86,0),g.material(Color("173346")),14)
	for i in 125:
		var p := Vector2(_rng.randf_range(-352,-168),_rng.randf_range(-92,92))
		if StreetPlan.street_distance(p) < 11.0 or p.distance_to(Vector2(-334,-73)) < 19.0:
			continue
		var occupied := false
		for home in homes:
			if p.distance_squared_to(home) < 100.0:
				occupied = true
				break
		if occupied:
			continue
		var tree := _at(p)
		var h := _rng.randf_range(4.0,10.0)
		g.cyl(0.18,0.30,2.6,_part(tree,0,1,0),g.material(Color("724c38")),6,true)
		g.cyl(0.12,1.65,h,_part(tree,0,1.3+h*0.5,0),g.material(Color("326245" if i%2 else "54733d")),8)
	# Marcas de curva en las dos horquillas.
	for p: Vector2 in [Vector2(-234,-80),Vector2(-246,-80),Vector2(-258,-76),Vector2(-256,71),Vector2(-268,72),Vector2(-280,70)]:
		var sign_at := _at(p,0.04,PI if p.y > 0 else 0.0)
		_box(sign_at, Vector3(0,1.3,0), Vector3(0.12,2.6,0.15), "777774")
		_box(sign_at, Vector3(0,2.25,0), Vector3(2.2,1.5,0.15), "ffba27")
		_label(_part(sign_at,0,2.25,0.09), ">>" if p.y < 0 else "<<", 1.35, "252e2f")


func _marina() -> void:
	# El estanque queda en la terraza plana del este, dentro del muro.
	var lagoon := _at(Vector2(365,11))
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(69,89)
	water.mesh = plane
	water.transform = _part(lagoon,0,0.105,0)
	var waves := ShaderMaterial.new()
	waves.shader = preload("res://shaders/marina.gdshader")
	water.material_override = waves
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	for side in [-1,1]:
		_box(lagoon,Vector3(side*35,0.43,0),Vector3(1,0.86,91),"e2d1a5",true)
		_box(lagoon,Vector3(0,0.43,side*45),Vector3(71,0.86,1),"e2d1a5",true)
	for i in 3:
		var pier := _part(lagoon, -23 + i*22, 0, -24)
		_box(pier,Vector3(0,0.41,0),Vector3(3.6,0.82,43),"956342",true)
		var access := _part(pier, 0, 0.34, -24.0)
		access.basis *= Basis(Vector3.RIGHT, -0.17)
		g.box(Vector3(3.6,0.18,5.4),access,g.material(Color("bc8354")),true)
		for j in 4:
			var boat := _part(pier,6.3,0.0,-13 + j*9.4)
			_box(boat,Vector3(0,0.65,0),Vector3(3.1,1.12,7.5),"eee8ce",true)
			_box(boat,Vector3(0,1.24,0),Vector3(2.28,0.9,3.55),"34627a")
			_box(boat,Vector3(0,4.6,0),Vector3(0.11,9.2,0.11),"f4efd5")
			var sail := _part(boat,0,5.1,1.45)
			sail.basis *= Basis(Vector3.UP,PI/2.0)
			g.prism(Vector3(3,6.6,0.1),sail,g.material(Color("f9edcb" if j%2 else "e98257")))
	var beacon := _at(Vector2(382,78))
	for i in 6:
		g.cyl(5.1-i*0.47,5.57-i*0.47,4,_part(beacon,0,2+i*4,0),g.material(Color("de4c3d" if i%2 else "f5e9ca")),18,true)
	g.cyl(4.3,4.3,0.9,_part(beacon,0,24.4,0),g.material(Color("244254")),18)
	g.cyl(2.65,2.65,4,_part(beacon,0,26.8,0),g.material(Color("ffde85"),0.4,0.0,1.8),16)
	g.cyl(0.22,3.85,2.7,_part(beacon,0,30,0),g.material(Color("bf4138")),16)
	for i in 8:
		var rail := beacon
		rail.basis *= Basis(Vector3.UP,TAU*i/8)
		_box(rail,Vector3(0,26.7,2.6),Vector3(0.24,4.2,0.24),"233a4a")
	for x in [222,250,325,403]:
		for z in range(-137,145,17):
			if x == 325 and z < -33:
				continue
			_palm(Vector2(x,z))
	var hotels := {
		-128: ["hotel", "HOTEL MAR"],
		-78: ["predio_alto", "LAS PALMAS"],
		-40: ["predio_apartamentos", "BAHÍA"],
		31: ["torre_c", "LA BRISA"],
		71: ["centro_tecnologia", "SOL"],
		125: ["torre_a", "EL CORAL"],
	}
	for z: int in hotels:
		var p := Vector2(236, z)
		if StreetPlan.street_distance(p) < 15.0:
			continue
		var hotel: Array = hotels[z]
		var meters := 11.6 if String(hotel[0]).begins_with("torre_") else 9.3
		_buildings.place_lot(hotel[0], p, PI * 0.5, meters, hotel[1])
	for z in [-22,1,24,45]:
		_kiosk(Vector2(314,z),"198b9b",PI*0.5)


func _stadium() -> void:
	# El terreno de juego queda entre cuatro tribunas con accesos en las esquinas.
	var white := g.material(Color("f9eecc"))
	var field := SurfaceTool.new()
	field.begin(Mesh.PRIMITIVE_TRIANGLES)
	CityTerrain.patch(field,Vector2(0,260),Vector2(46,28),0.065,2.0)
	var grass := MeshInstance3D.new()
	grass.mesh = field.commit()
	grass.material_override = _grass_material()
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass)
	for side: float in [-1.0,1.0]:
		for y in 6:
			var color := "cb5837" if y%3 == 0 else "205865"
			for i in range(-4,5):
				var seat := _at(Vector2(i*10,260+side*(32+y*2)))
				_box(seat,Vector3(0,y*0.83-1.0,0),Vector3(9.98,4.0,2.0),color,true)
			for j in range(-2,3):
				var seat := _at(Vector2(side*(51+y*2),260+j*9))
				_box(seat,Vector3(0,y*0.83-1.0,0),Vector3(2.0,4.0,8.98),color,true)
		var goal := _at(Vector2(42*side,260))
		for post in [-1,1]:
			_box(goal,Vector3(0,1.2,post*3.66),Vector3(0.15,2.5,0.15),"fcf7dc",true)
		_box(goal,Vector3(0,2.5,0),Vector3(0.15,0.15,7.44),"fcf7dc",true)
		for end in [-1,1]:
			var tower := _at(Vector2(side*47,260+end*29),0.04,PI if end > 0 else 0.0)
			g.cyl(0.32,0.72,25,_part(tower,0,12,0),g.material(Color("74817a")),8,true)
			_box(tower,Vector3(0,24.5,0),Vector3(7,4,0.55),"263e49")
			for row in 3:
				for col in 6:
					g.box(Vector3(0.92,0.95,0.22),_part(tower,col*1.1-2.75,23.35+row*1.13,0.32),white)
		var stand := _at(Vector2(0,260+side*43),0.04,PI if side < 0 else 0.0)
		_box(stand,Vector3(0,8,0),Vector3(34,4.5,0.8),"1a3941")
		_label(_part(stand,0,8,0.44),"ESTADIO COBRE",3.45)
		for x in [-43,-31,-19,19,31,43]:
			_box(_at(Vector2(x,260+side*41)),Vector3(0,8.8,0),Vector3(0.4,17.6,0.4),"e5dec1")
			_box(_at(Vector2(x+1.7,260+side*41)),Vector3(0,16.6,0),Vector3(3.5,2.0,0.12),"d84732" if x > 0 else "169b81")


func _grass_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/pitch.gdshader")
	return material

