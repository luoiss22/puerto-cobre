extends RefCounted
## Lo que comparten el helicóptero del jugador y los de la policía: tripulación sentada y rotores

const DISCO: Shader = preload("res://shaders/rotor.gdshader")
## Cadera del tripulante sobre cada asiento, en el espacio del modelo
const ASIENTO_PILOTO := Vector3(0.32, -0.30, -0.86)
const ASIENTO_COPILOTO := Vector3(-0.32, -0.30, -0.86)


## Cuerpo de assets/gente quieto en la postura de manejo
static func sentar(modelo: Node3D, quien: String, asiento: Vector3) -> Node3D:
	var cuerpo := (load("res://assets/gente/%s.glb" % quien) as PackedScene).instantiate() as Node3D
	modelo.add_child(cuerpo)
	var animador := cuerpo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	animador.add_animation_library("ual", load("res://assets/animations/ual_hombre.res"))
	animador.play("ual/Driving", 0.0)
	animador.seek(0.0, true)
	animador.speed_scale = 0.0
	var esqueleto := cuerpo.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var cadera := esqueleto.global_transform * esqueleto.get_bone_global_pose(esqueleto.find_bone("Hips")).origin
	cuerpo.position = asiento - cuerpo.global_transform.affine_inverse() * cadera
	return cuerpo


## Disco borroso que reemplaza a las palas cuando el rotor va rápido
static func disco(rotor: Node3D, de_cola: bool, cuantas := 4) -> MeshInstance3D:
	var caja := (rotor.find_child("Palas*", false, false) as MeshInstance3D).get_aabb()
	var radio := maxf(caja.end.y, caja.end.z) if de_cola else maxf(caja.end.x, caja.end.z)
	# El rotor carenado es chico, de ocho palas y sin puntas pintadas
	var carenado := de_cola and radio < 0.6
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * radio * 2.0
	var material := ShaderMaterial.new()
	material.shader = DISCO
	material.set_shader_parameter("palas", 8.0 if carenado else 2.0 if de_cola else float(cuantas))
	material.set_shader_parameter("punta", Vector2(2.0, 3.0) if carenado else Vector2(0.61, 0.9) if de_cola else Vector2(0.912, 0.951))
	plano.material = material
	var pieza := MeshInstance3D.new()
	pieza.name = "Disco"
	pieza.mesh = plano
	pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pieza.position = rotor.position
	if de_cola:
		pieza.rotation.z = PI * 0.5
	rotor.get_parent().add_child(pieza)
	return pieza


## giro va de 0 a 1. Las palas dejan de verse y solo conservan su sombra
static func girar(rotor: Node3D, borroso: MeshInstance3D, giro: float) -> void:
	var fuerza := smoothstep(0.35, 0.75, giro)
	borroso.visible = fuerza > 0.01
	((borroso.mesh as PlaneMesh).material as ShaderMaterial).set_shader_parameter("fuerza", fuerza)
	var palas := rotor.find_child("Palas*", false, false) as MeshInstance3D
	palas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if fuerza > 0.6 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
