extends SceneTree
## Arma el crol, la flecha (clavado y buceo con prisa) y la subida por escalera a partir de poses de nado y los
## agrega a nado_luis.res.
##   godot --headless --path . -s res://tools/bake_nado.gd
const RUTA := "res://assets/animations/nado_luis.res"
const CUADROS := 32
const BASE := 0.66
var sk: Skeleton3D
var base := {}
var pie := {}
## El giro del pie apoyado en el piso
var _llano := {}


func _initialize() -> void:
	var modelo: Node = load("res://scenes/player.tscn").instantiate()
	modelo.process_mode = Node.PROCESS_MODE_DISABLED
	modelo.set_script(null)
	root.add_child(modelo)
	await process_frame
	var ap: AnimationPlayer = modelo.find_child("AnimationPlayer", true, false)
	sk = modelo.find_child("Skeleton3D", true, false)
	var lib: AnimationLibrary = load(RUTA)
	var origen := lib.get_animation("Swim_Fwd")
	var parado := lib.get_animation("Swim_Idle")
	# La pose base: extendido boca abajo, brazos al frente
	_pose(origen, BASE)
	for lado: String in ["L", "R"]:
		pie[lado] = _g("LowerLeg." + lado).affine_inverse() * _g("Foot." + lado)
		_llano[lado] = (_marco() * sk.get_bone_global_rest(sk.find_bone("Foot." + lado))).basis
	for datos: Array in [["Crawl", 1.25, _crol], ["Arrow", 0.7, _flecha], ["Climb", 1.0, _escala]]:
		if datos[0] == "Climb":
			_pose(parado, 0.0)
		var a: Animation = origen.duplicate(true)
		a.length = datos[1]
		a.loop_mode = Animation.LOOP_LINEAR
		for t in a.get_track_count():
			for k in range(a.track_get_key_count(t) - 1, -1, -1):
				a.track_remove_key(t, k)
		for c in CUADROS + 1:
			for b: int in base:
				sk.set_bone_pose(b, base[b])
			(datos[2] as Callable).call(float(c % CUADROS) / CUADROS)
			for t in a.get_track_count():
				var b := sk.find_bone(a.track_get_path(t).get_concatenated_subnames())
				var cuando := a.length * c / CUADROS
				if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
					a.rotation_track_insert_key(t, cuando, sk.get_bone_pose_rotation(b))
				else:
					a.position_track_insert_key(t, cuando, sk.get_bone_pose_position(b))
		if lib.has_animation(datos[0]):
			lib.remove_animation(datos[0])
		lib.add_animation(datos[0], a)
	print("GUARDA ", ResourceSaver.save(lib, RUTA, ResourceSaver.FLAG_COMPRESS), " ", lib.get_animation_list())
	quit()


func _pose(de: Animation, cuando: float) -> void:
	for t in de.get_track_count():
		var b := sk.find_bone(de.track_get_path(t).get_concatenated_subnames())
		if de.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			sk.set_bone_pose_rotation(b, de.rotation_track_interpolate(t, cuando))
		elif de.track_get_type(t) == Animation.TYPE_POSITION_3D:
			sk.set_bone_pose_position(b, de.position_track_interpolate(t, cuando))
	for b in sk.get_bone_count():
		base[b] = sk.get_bone_pose(b)


## Pose de un hueso en el marco del personaje: frente -Z, arriba +Y
func _g(hueso: String) -> Transform3D:
	return _marco() * sk.get_bone_global_pose(sk.find_bone(hueso))


func _marco() -> Transform3D:
	return sk.global_transform.orthonormalized()


func _pon(hueso: String, giro: Basis, en := Vector3.INF) -> void:
	var b := sk.find_bone(hueso)
	var m := _g(hueso)
	m.basis = giro
	if en != Vector3.INF:
		m.origin = en
	sk.set_bone_global_pose(b, _marco().affine_inverse() * m)


func _gira(hueso: String, eje: Vector3, angulo: float) -> void:
	_pon(hueso, Basis(eje, angulo) * _g(hueso).basis)


## Lleva la mano a su lugar doblando el codo hacia `codo`. `vuelta` acompaña el giro del hombro
func _brazo(lado: String, meta: Vector3, codo: Vector3, vuelta: float) -> void:
	var h := _g("UpperArm." + lado).origin
	var c := _g("LowerArm." + lado).origin
	var m := _g("Palm." + lado).origin
	var l1 := h.distance_to(c)
	var l2 := c.distance_to(m)
	var d := meta - h
	var largo := clampf(d.length(), 0.35 * (l1 + l2), 0.995 * (l1 + l2))
	d = d.normalized()
	var x := (l1 * l1 - l2 * l2 + largo * largo) / (2.0 * largo)
	var polo := (codo - d * codo.dot(d)).normalized()
	var nuevo := h + d * x + polo * sqrt(maxf(0.0, l1 * l1 - x * x))
	var r := Basis(Vector3.RIGHT, vuelta)
	var va := (r * (c - h)).normalized()
	var giro := r * _g("UpperArm." + lado).basis
	var vb := (r * (m - c)).normalized()
	var giro2 := r * _g("LowerArm." + lado).basis
	_pon("UpperArm." + lado, Basis(Quaternion(va, (nuevo - h).normalized())) * giro)
	_pon("LowerArm." + lado, Basis(Quaternion(vb, (h + d * largo - nuevo).normalized())) * giro2)


func _patada(f: float, golpes: float, fuerza: float) -> void:
	for lado: String in ["L", "R"]:
		var w := TAU * (f * golpes + (0.0 if lado == "L" else 0.5))
		_gira("UpperLeg." + lado, Vector3.RIGHT, fuerza * (sin(w) - 0.25))
		_gira("LowerLeg." + lado, Vector3.RIGHT, fuerza * (-0.1 + 0.75 * sin(w - 1.1)))
		var suelto := _g("LowerLeg." + lado) * (pie[lado] as Transform3D)
		_pon("Foot." + lado, suelto.basis, suelto.origin)


func _crol(f: float) -> void:
	var alabeo := 0.5 * sin(TAU * f)
	var cadera := _g("Hips").origin
	_pon("Body", Basis(Vector3.BACK, alabeo * 0.45) * _g("Body").basis)
	# Que la cadera no se salga de la línea al ladearse
	var m := _g("Body")
	m.origin += cadera - _g("Hips").origin
	_pon("Body", m.basis, m.origin)
	_gira("Torso", Vector3.BACK, alabeo * 0.55)
	# Respira de un lado una vez por vuelta
	var aire := pow(maxf(0.0, sin(TAU * f)), 2.0)
	_gira("Head", Vector3.RIGHT, -0.32)
	_gira("Head", Vector3.BACK, -alabeo + 1.05 * aire)
	for lado: String in ["L", "R"]:
		var s := -1.0 if lado == "L" else 1.0
		var g := fposmod(f + (0.0 if lado == "L" else 0.5), 1.0)
		# Desliza al frente, jala por abajo y regresa por encima del agua
		var ang := 0.0
		if g < 0.16:
			ang = -0.12 * smoothstep(0.0, 0.16, g)
		elif g < 0.56:
			ang = lerpf(-0.12, -2.95, smoothstep(0.1, 0.56, g) * 1.0)
		else:
			ang = lerpf(-2.95, -TAU, smoothstep(0.52, 1.0, g))
		var hombro := _g("UpperArm." + lado).origin
		var dir := Vector3(0, sin(ang), -cos(ang))
		var arriba := maxf(0.0, dir.y)
		var abajo := maxf(0.0, -dir.y)
		var alcance := 0.56 * (1.0 - 0.22 * abajo - 0.42 * arriba)
		var meta := hombro + dir * alcance + Vector3(s * (0.02 - 0.08 * abajo + 0.16 * arriba), 0, 0)
		_brazo(lado, meta, Vector3(s * 0.8, 0.9, 0.0), ang)
	_patada(f, 3.0, 0.2)


func _flecha(f: float) -> void:
	_gira("Head", Vector3.RIGHT, -0.3)
	for lado: String in ["L", "R"]:
		var s := -1.0 if lado == "L" else 1.0
		var hombro := _g("UpperArm." + lado).origin
		_brazo(lado, hombro + Vector3(-s * 0.11, 0.02, -0.6), Vector3(s, 0.3, 0), 0.0)
	_patada(f, 1.0, 0.17)


## Dobla una pierna o un brazo para que su punta llegue a `meta`
func _cadena(alto: String, medio: String, punta: Callable, meta: Vector3, codo: Vector3) -> void:
	var h := _g(alto).origin
	var c := _g(medio).origin
	var m: Vector3 = punta.call()
	var l1 := h.distance_to(c)
	var l2 := c.distance_to(m)
	var d := meta - h
	var largo := clampf(d.length(), 0.35 * (l1 + l2), 0.995 * (l1 + l2))
	d = d.normalized()
	var x := (l1 * l1 - l2 * l2 + largo * largo) / (2.0 * largo)
	var polo := (codo - d * codo.dot(d)).normalized()
	var nuevo := h + d * x + polo * sqrt(maxf(0.0, l1 * l1 - x * x))
	_pon(alto, Basis(Quaternion((c - h).normalized(), (nuevo - h).normalized())) * _g(alto).basis)
	var c2 := _g(medio).origin
	var m2: Vector3 = punta.call()
	_pon(medio, Basis(Quaternion((m2 - c2).normalized(), (h + d * largo - c2).normalized())) * _g(medio).basis)


## Mano y pie contrarios suben juntos. En una vuelta el cuerpo sube 1.28 m (CICLO en nado_escalera.gd)
func _escala(f: float) -> void:
	# El esqueleto está en su propia escala: `metro` lo pasa a metros del juego
	var metro := sk.global_basis.get_scale().x
	# Derecho, con la cadera a su altura de pie y un poco echada hacia atrás
	var cuerpo := _g("Body")
	var tronco := (_g("Head").origin - _g("Hips").origin).normalized()
	_pon("Body", Basis(Quaternion(tronco, Vector3(0, 1, -0.1).normalized())) * cuerpo.basis)
	var m := _g("Body")
	m.origin += Vector3(0.02 * sin(TAU * f), 0.93, 0.06) / metro - _g("Hips").origin
	_pon("Body", m.basis, m.origin)
	for lado: String in ["L", "R"]:
		var s := -1.0 if lado == "L" else 1.0
		for mano: bool in [true, false]:
			var g := fposmod(f + (0.0 if (lado == "L") == mano else 0.5), 1.0)
			# Media vuelta agarrada, bajando con el peldaño; la otra media, de regreso por fuera
			var y := lerpf(0.32, -0.32, g * 2.0) if g < 0.5 else lerpf(-0.32, 0.32, smoothstep(0.0, 1.0, g * 2.0 - 1.0))
			var aparta := 0.09 * sin(PI * (g * 2.0 - 1.0)) if g > 0.5 else 0.0
			if mano:
				_cadena("UpperArm." + lado, "LowerArm." + lado, func() -> Vector3: return _g("Palm." + lado).origin, Vector3(s * 0.27, 1.52 + y * 0.8, -0.44 + aparta) / metro, Vector3(s * 0.7, -0.8, 0.2))
			else:
				# El pie no cuelga de la pierna en este esqueleto: se le lleva a donde quedó el tobillo
				var tobillo := func() -> Vector3: return (_g("LowerLeg." + lado) * (pie[lado] as Transform3D)).origin
				_cadena("UpperLeg." + lado, "LowerLeg." + lado, tobillo, Vector3(s * 0.17, 0.42 + y, -0.3 + aparta) / metro, Vector3(s * 0.35, 0.2, -1.0))
				_pon("Foot." + lado, Basis(Vector3.RIGHT, 0.15) * (_llano[lado] as Basis), tobillo.call())
