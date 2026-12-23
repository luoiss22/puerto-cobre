extends RefCounted
## Pasa los clips hechos para el esqueleto de luis.glb a los cuerpos de assets/gente.
## Los huesos tienen el mismo nombre y los mismos ejes, así que los giros quedan iguales. Cambian
## la altura de la cadera y los pies, que cuelgan de la raíz y llevan su posición en el clip.

## Medidas de luis.glb en las unidades de sus huesos
const LUIS_BODY := Vector3(0.000052, 0.021271, 0.002124)
const LUIS_MUSLO := 0.84

static var _hechos := {}


static func ajustar(lib: AnimationLibrary, skeleton: Skeleton3D) -> AnimationLibrary:
	var body := skeleton.find_bone("Body")
	var clave := "%s %.5f" % [lib.resource_path, skeleton.get_bone_rest(body).origin.y]
	if _hechos.has(clave):
		return _hechos[clave]
	var salida := AnimationLibrary.new()
	for nombre in lib.get_animation_list():
		salida.add_animation(nombre, _ajustar_clip(lib.get_animation(nombre), skeleton))
	_hechos[clave] = salida
	return salida


static func _ajustar_clip(origen: Animation, sk: Skeleton3D) -> Animation:
	var clip: Animation = origen.duplicate(true)
	var giros := {}
	var lugares := {}
	for t in clip.get_track_count():
		var path := clip.track_get_path(t)
		if path.get_subname_count() == 0:
			continue
		var hueso := sk.find_bone(path.get_subname(0))
		if clip.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			giros[hueso] = t
		elif clip.track_get_type(t) == Animation.TYPE_POSITION_3D:
			lugares[hueso] = t
	var body := sk.find_bone("Body")
	var reposo := sk.get_bone_rest(body).origin
	var escala := (_al_modelo(sk) * sk.get_bone_global_rest(sk.find_bone("UpperLeg.L"))).origin.y / LUIS_MUSLO
	if lugares.has(body):
		var t: int = lugares[body]
		for k in clip.track_get_key_count(t):
			clip.track_set_key_value(t, k, reposo + (clip.track_get_key_value(t, k) - LUIS_BODY) * escala)
	for lado in ["L", "R"]:
		var pie := sk.find_bone("Foot." + lado)
		if not lugares.has(pie):
			continue
		var rodilla := sk.find_bone("LowerLeg." + lado)
		var tobillo := sk.get_bone_global_rest(rodilla).affine_inverse() * sk.get_bone_global_rest(pie).origin
		var padre := sk.get_bone_parent(pie)
		var t: int = lugares[pie]
		for k in clip.track_get_key_count(t):
			var cuando := clip.track_get_key_time(t, k)
			var punto := _global(clip, sk, rodilla, cuando, giros, lugares) * tobillo
			if padre >= 0:
				punto = _global(clip, sk, padre, cuando, giros, lugares).affine_inverse() * punto
			clip.track_set_key_value(t, k, punto)
	return clip


## Del espacio de los huesos a metros con Y hacia arriba. No sale del modelo importado (sus tres
## nodos sobre el esqueleto), así que no importa dónde esté parado ni si ya entró a la escena
static func _al_modelo(sk: Skeleton3D) -> Transform3D:
	var total := sk.transform
	var nodo := sk.get_parent()
	for k in 2:
		if nodo is Node3D:
			total = (nodo as Node3D).transform * total
			nodo = nodo.get_parent()
	return total


static func _global(clip: Animation, sk: Skeleton3D, hueso: int, cuando: float, giros: Dictionary, lugares: Dictionary) -> Transform3D:
	var total := Transform3D.IDENTITY
	while hueso >= 0:
		var local := sk.get_bone_rest(hueso)
		if giros.has(hueso):
			local.basis = Basis(clip.rotation_track_interpolate(giros[hueso], cuando))
		if lugares.has(hueso):
			local.origin = clip.position_track_interpolate(lugares[hueso], cuando)
		total = local * total
		hueso = sk.get_bone_parent(hueso)
	return total
