extends SceneTree
## Guarda en assets/animations/ los clips de ual_luis.res ya ajustados a los cuerpos de assets/gente:
## ual_hombre.res y ual_mujer.res. También imprime a qué velocidad pisa cada clip sin patinar.
## Uso: godot --headless --path . -s tools/bake_cuerpos.gd

const Cuerpo := preload("res://scripts/cuerpo.gd")
## Clips de pie en los que la fuente abre mucho las piernas, y cuántos grados se cierra cada una
const CERRAR := {"Idle": 8.0, "Idle_Talking": 8.0, "Pistol_Idle": 5.0, "Pistol_Shoot": 5.0}
const PASOS := ["Walk", "Walk_Formal", "Jog_Fwd", "Sprint", "Crouch_Fwd"]


func _process(_delta: float) -> bool:
	var origen: AnimationLibrary = load("res://assets/animations/ual_luis.res")
	var luis := _modelo("res://assets/models/luis.glb")
	print("Body de Luis ", luis.get_bone_rest(luis.find_bone("Body")).origin, " muslo ", (Cuerpo._al_modelo(luis) * luis.get_bone_global_rest(luis.find_bone("UpperLeg.L"))).origin)
	_pasos("luis", origen, luis)
	for par in [["jugador", "hombre"], ["mujer_blusa", "mujer"]]:
		var sk := _modelo("res://assets/gente/%s.glb" % par[0])
		var lib := Cuerpo.ajustar(origen, sk)
		for nombre: String in CERRAR:
			if lib.has_animation(nombre):
				_cerrar(lib.get_animation(nombre), sk, deg_to_rad(CERRAR[nombre]))
		_a_los_pedales(lib.get_animation("Driving"), sk)
		ResourceSaver.save(lib, "res://assets/animations/ual_%s.res" % par[1], ResourceSaver.FLAG_COMPRESS)
		_pasos(par[1], lib, sk)
	quit()
	return true


func _modelo(ruta: String) -> Skeleton3D:
	var m: Node = load(ruta).instantiate()
	root.add_child(m)
	return m.find_children("*", "Skeleton3D", true, false)[0]


## Junta los pies girando cada muslo hacia adentro y sube la cadera lo que ganan las piernas
func _cerrar(clip: Animation, sk: Skeleton3D, angulo: float) -> void:
	var giros := {}
	var lugares := {}
	for t in clip.get_track_count():
		var h := sk.find_bone(clip.track_get_path(t).get_subname(0))
		(giros if clip.track_get_type(t) == Animation.TYPE_ROTATION_3D else lugares)[h] = t
	var m := Cuerpo._al_modelo(sk)
	var body := sk.find_bone("Body")
	var antes := INF
	var despues := INF
	for lado in ["L", "R"]:
		antes = minf(antes, (m * Cuerpo._global(clip, sk, sk.find_bone("Foot." + lado), 0.0, giros, lugares).origin).y)
	for lado: String in ["L", "R"]:
		var muslo := sk.find_bone("UpperLeg." + lado)
		var padre := sk.get_bone_parent(muslo)
		var t: int = giros[muslo]
		var frente := (m.basis.inverse() * Vector3.BACK).normalized()
		for k in clip.track_get_key_count(t):
			var arriba := Cuerpo._global(clip, sk, padre, clip.track_get_key_time(t, k), giros, lugares).basis.orthonormalized()
			var eje := (arriba.inverse() * frente).normalized()
			var giro: Quaternion = clip.track_get_key_value(t, k)
			clip.track_set_key_value(t, k, Quaternion(eje, angulo * (1.0 if lado == "L" else -1.0)) * giro)
	_pies(clip, sk, giros, lugares)
	for lado in ["L", "R"]:
		despues = minf(despues, (m * Cuerpo._global(clip, sk, sk.find_bone("Foot." + lado), 0.0, giros, lugares).origin).y)
	var sube := sk.get_bone_global_rest(sk.get_bone_parent(body)).basis.orthonormalized().inverse() * (m.affine_inverse().basis * Vector3(0, antes - despues, 0))
	var tb: int = lugares[body]
	for k in clip.track_get_key_count(tb):
		clip.track_set_key_value(tb, k, clip.track_get_key_value(tb, k) + sube)
	_pies(clip, sk, giros, lugares)


## La fuente maneja sentada en una silla, con las pantorrillas a plomo, y en un coche bajo los pies
## salían por el piso. Aquí las piernas van estiradas hacia los pedales
func _a_los_pedales(clip: Animation, sk: Skeleton3D) -> void:
	var giros := {}
	var lugares := {}
	for t in clip.get_track_count():
		var h := sk.find_bone(clip.track_get_path(t).get_subname(0))
		(giros if clip.track_get_type(t) == Animation.TYPE_ROTATION_3D else lugares)[h] = t
	var lado_a_lado := (Cuerpo._al_modelo(sk).basis.inverse() * Vector3.RIGHT).normalized()
	for lado: String in ["L", "R"]:
		for par: Array in [["LowerLeg.", 56.0], ["Foot.", 34.0]]:
			var hueso := sk.find_bone(par[0] + lado)
			var padre := sk.get_bone_parent(hueso)
			var t: int = giros[hueso]
			for k in clip.track_get_key_count(t):
				var arriba := Cuerpo._global(clip, sk, padre, clip.track_get_key_time(t, k), giros, lugares).basis.orthonormalized()
				var eje := (arriba.inverse() * lado_a_lado).normalized()
				clip.track_set_key_value(t, k, Quaternion(eje, deg_to_rad(par[1])) * (clip.track_get_key_value(t, k) as Quaternion))
	_pies(clip, sk, giros, lugares)
	var m := Cuerpo._al_modelo(sk)
	var cadera := (m * Cuerpo._global(clip, sk, sk.find_bone("Hips"), 0.0, giros, lugares).origin)
	var pie := (m * Cuerpo._global(clip, sk, sk.find_bone("Foot.L"), 0.0, giros, lugares).origin)
	print("PASO manejando, tobillo respecto a la cadera ", (pie - cadera).snapped(Vector3.ONE * 0.01))


func _pies(clip: Animation, sk: Skeleton3D, giros: Dictionary, lugares: Dictionary) -> void:
	for lado in ["L", "R"]:
		var pie := sk.find_bone("Foot." + lado)
		var rodilla := sk.find_bone("LowerLeg." + lado)
		var tobillo := sk.get_bone_global_rest(rodilla).affine_inverse() * sk.get_bone_global_rest(pie).origin
		var t: int = lugares[pie]
		for k in clip.track_get_key_count(t):
			var cuando := clip.track_get_key_time(t, k)
			var punto := Cuerpo._global(clip, sk, rodilla, cuando, giros, lugares) * tobillo
			clip.track_set_key_value(t, k, Cuerpo._global(clip, sk, sk.get_bone_parent(pie), cuando, giros, lugares).affine_inverse() * punto)


## Rapidez hacia atrás de la suela que está apoyada, que es la del cuerpo cuando no patina
func _pasos(quien: String, lib: AnimationLibrary, sk: Skeleton3D) -> void:
	var m := Cuerpo._al_modelo(sk)
	for nombre in PASOS:
		var clip := lib.get_animation(nombre)
		var pistas := []
		var giros := {}
		var lugares := {}
		for t in clip.get_track_count():
			var h := sk.find_bone(clip.track_get_path(t).get_subname(0))
			(giros if clip.track_get_type(t) == Animation.TYPE_ROTATION_3D else lugares)[h] = t
		var dt := 1.0 / 120.0
		var piso := INF
		var datos := []
		for lado in ["L", "R"]:
			var pie := sk.find_bone("Foot." + lado)
			var n := int(clip.length / dt)
			# La bola del pie: 12 cm delante del tobillo y a ras del piso cuando está parado
			var reposo := m * sk.get_bone_global_rest(pie)
			var bola := reposo.affine_inverse() * Vector3(reposo.origin.x, 0.0, reposo.origin.z - 0.12)
			for i in n:
				var a := m * (Cuerpo._global(clip, sk, pie, i * dt, giros, lugares) * bola)
				var b := m * (Cuerpo._global(clip, sk, pie, (i + 1) * dt, giros, lugares) * bola)
				piso = minf(piso, a.y)
				datos.append([a.y, (b.z - a.z) / dt])
		var v := []
		for d: Array in datos:
			if d[0] < piso + 0.02 and d[1] > 0.0:
				v.append(d[1])
		v.sort()
		print("PASO ", quien, " ", nombre, " ", snappedf(v[v.size() / 2], 0.01) if v.size() else 0.0, " suela mas baja ", snappedf(piso, 0.001))
