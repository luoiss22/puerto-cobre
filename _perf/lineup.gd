class_name Lineup
extends Node3D
# Fila de personajes para comparar modelos y animaciones (solo rama personajes-prueba).
# Cada figura copia la pose de un esqueleto fuente oculto que reproduce el clip.
# La copia aplica a cada hueso el mismo giro, en el mundo, que hace el hueso
# fuente desde su pose de reposo; todos los modelos estan en pose T en reposo.

const UAL := "res://assets/prueba/ual/AnimationLibrary_Godot_Standard.gltf"
const KAY := "res://assets/prueba/kaykit/"
const LUIS := "res://assets/models/luis.glb"
const PED := "res://assets/models/pedestrian.glb"
const UBC := "res://assets/prueba/ubc/male.gltf"
const UBC_HAIR := "res://assets/prueba/ubc/hair_male.gltf"
const KAY_BODY := "res://assets/prueba/kaykit/Mannequin_Medium.glb"

const LUIS_FROM_UAL := {
	"Hips": "DEF-hips", "Abdomen": "DEF-spine.001", "Torso": "DEF-spine.003", "Neck": "DEF-neck", "Head": "DEF-head",
	"Shoulder.L": "DEF-shoulder.L", "UpperArm.L": "DEF-upper_arm.L", "LowerArm.L": "DEF-forearm.L", "Palm.L": "DEF-hand.L",
	"Shoulder.R": "DEF-shoulder.R", "UpperArm.R": "DEF-upper_arm.R", "LowerArm.R": "DEF-forearm.R", "Palm.R": "DEF-hand.R",
	"UpperLeg.L": "DEF-thigh.L", "LowerLeg.L": "DEF-shin.L", "Foot.L": "DEF-foot.L",
	"UpperLeg.R": "DEF-thigh.R", "LowerLeg.R": "DEF-shin.R", "Foot.R": "DEF-foot.R",
}
const LUIS_FROM_KAY := {
	"Hips": "hips", "Abdomen": "spine", "Torso": "chest", "Head": "head",
	"UpperArm.L": "upperarm.l", "LowerArm.L": "lowerarm.l", "Palm.L": "hand.l",
	"UpperArm.R": "upperarm.r", "LowerArm.R": "lowerarm.r", "Palm.R": "hand.r",
	"UpperLeg.L": "upperleg.l", "LowerLeg.L": "lowerleg.l", "Foot.L": "foot.l",
	"UpperLeg.R": "upperleg.r", "LowerLeg.R": "lowerleg.r", "Foot.R": "foot.r",
}

# Accion -> [clip actual de luis, clip UAL, archivo KayKit, clip KayKit, segundo]
const ACTIONS := {
	"golpe": ["Idle", "Hit_Chest", "General", "Hit_A", 0.25],
	"agachado": ["Idle", "Crouch_Idle", "MovementAdvanced", "Crouching", 0.5],
	"conducir": ["Sitting", "Driving", "Simulation", "Sit_Chair_Idle", 0.5],
	"pistola": ["Punch", "Pistol_Aim_Neutral", "CombatRanged", "Ranged_1H_Aiming", 0.3],
	"muerte": ["Death", "Death01", "General", "Death_A", 1.6],
	"correr": ["Run", "Sprint", "MovementBasic", "Running_A", 0.2],
}

var figures: Array = []  # [target Skeleton3D, source Skeleton3D, map, source AnimationPlayer, kind]
var cam: Camera3D
var labels: Array = []


static func _skel(n: Node) -> Skeleton3D:
	return n.find_children("*", "Skeleton3D", true, false)[0]


func _add(path: String, x: float, height: float) -> Node3D:
	var m: Node3D = load(path).instantiate()
	add_child(m)
	m.position = Vector3(x, 0, 0)
	var sk := _skel(m)
	var head := -1
	for n in ["Head", "DEF-head", "head"]:
		head = sk.find_bone(n)
		if head >= 0:
			break
	if path == LUIS:
		m.rotation.y = PI
		var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
		ap.stop()
	var y: float = (sk.global_transform * sk.get_bone_global_rest(head)).origin.y - global_position.y
	if path == KAY_BODY:
		y = _height(m) - 0.12
	if height > 0.0 and y > 0.0:
		m.scale *= height / y
	return m


func _height(m: Node3D) -> float:
	var top := 0.0
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mi.global_transform * mi.get_aabb()
		top = max(top, b.end.y - global_position.y)
	return top


func _source(path: String) -> Node3D:
	var s: Node3D = load(path).instantiate()
	add_child(s)
	s.position = Vector3(0, -50, 0)
	s.visible = false
	return s


func _label(text: String, x: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 32
	l.pixel_size = 0.003
	l.outline_size = 10
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3(x, 2.05 + 0.18 * (labels.size() % 2), 0)
	add_child(l)
	labels.append(l)


func build() -> void:
	# Todos a la estatura de Luis en el juego para comparar proporciones.
	var luis := _add(LUIS, -2.8, 0.0)
	var lsk := _skel(luis)
	var h: float = (lsk.global_transform * lsk.get_bone_global_rest(lsk.find_bone("Head"))).origin.y - global_position.y
	_label("1 Actual", -2.8)
	figures.append([_skel(luis), null, {}, luis.find_child("AnimationPlayer", true, false), "actual"])

	var luis2 := _add(LUIS, -1.4, 0.0)
	var ap2: AnimationPlayer = luis2.find_child("AnimationPlayer", true, false)
	ap2.active = false
	_label("2 Actual + UAL", -1.4)
	var ual_a := _source(UAL)
	figures.append([_skel(luis2), _skel(ual_a), LUIS_FROM_UAL, ual_a.find_child("AnimationPlayer", true, false), "ual"])

	var ubc := _add(UBC, 0.0, h)
	var hair: Node3D = load(UBC_HAIR).instantiate()
	_attach_hair(ubc, hair)
	_label("3 Quaternius UBC", 0.0)
	var ual_b := _source(UAL)
	figures.append([_skel(ubc), _skel(ual_b), _name_map(_skel(ubc), _skel(ual_b), _ubc_map()), ual_b.find_child("AnimationPlayer", true, false), "ual"])

	var man := _add(UAL, 1.4, h)
	_label("4 Maniquí UAL", 1.4)
	figures.append([_skel(man), null, {}, man.find_child("AnimationPlayer", true, false), "ual_native"])

	var kay := _add(KAY_BODY, 2.8, h)
	_label("5 KayKit", 2.8)
	figures.append([_skel(kay), null, {}, null, "kay"])

	cam = Camera3D.new()
	add_child(cam)
	cam.fov = 62
	cam.look_at_from_position(to_global(Vector3(0, 1.25, 3.3)), to_global(Vector3(0, 0.95, 0)))
	cam.make_current()


func _attach_hair(body: Node3D, hair: Node3D) -> void:
	# El pelo viene sin esqueleto propio: va pegado al hueso de la cabeza.
	var sk := _skel(body)
	var att := BoneAttachment3D.new()
	sk.add_child(att)
	att.bone_name = "Head"
	var holder := Node3D.new()
	att.add_child(holder)
	holder.add_child(hair)
	var rest_head: Transform3D = sk.get_bone_global_rest(sk.find_bone("Head"))
	holder.transform = rest_head.affine_inverse()


func _ubc_map() -> Dictionary:
	var m := {
		"pelvis": "DEF-hips", "spine_01": "DEF-spine.001", "spine_02": "DEF-spine.002", "spine_03": "DEF-spine.003",
		"neck_01": "DEF-neck", "Head": "DEF-head",
	}
	for s in [["l", "L"], ["r", "R"]]:
		var a: String = s[0]
		var b: String = s[1]
		m["clavicle_" + a] = "DEF-shoulder." + b
		m["upperarm_" + a] = "DEF-upper_arm." + b
		m["lowerarm_" + a] = "DEF-forearm." + b
		m["hand_" + a] = "DEF-hand." + b
		m["thigh_" + a] = "DEF-thigh." + b
		m["calf_" + a] = "DEF-shin." + b
		m["foot_" + a] = "DEF-foot." + b
		m["ball_" + a] = "DEF-toe." + b
		for f in ["index", "middle", "pinky", "ring"]:
			for k in range(1, 4):
				m["%s_0%d_%s" % [f, k, a]] = "DEF-f_%s.0%d.%s" % [f, k, b]
		for k in range(1, 4):
			m["thumb_0%d_%s" % [k, a]] = "DEF-thumb.0%d.%s" % [k, b]
	return m


func _name_map(_t: Skeleton3D, _s: Skeleton3D, m: Dictionary) -> Dictionary:
	return m


func pose(action: String) -> void:
	var a: Array = ACTIONS[action]
	for f in figures:
		var kind: String = f[4]
		match kind:
			"actual":
				var ap: AnimationPlayer = f[3]
				ap.play("HumanArmature|Man_" + a[0])
				ap.seek(min(a[4], ap.current_animation_length * 0.8) if a[0] != "Death" else ap.current_animation_length - 0.05, true)
				ap.pause()
			"ual", "ual_native":
				var ap: AnimationPlayer = f[3]
				ap.play(a[1])
				ap.seek(min(a[4], ap.current_animation_length - 0.02), true)
				ap.pause()
			"kay":
				_kay_pose(f, a[2], a[3], a[4])
	for f in figures:
		if f[1] != null:
			retarget(f[0], f[1], f[2])


func _kay_pose(f: Array, file: String, clip: String, t: float) -> void:
	# Los clips KayKit vienen en otro archivo con el mismo esqueleto: se copia la pose tal cual.
	if f[1] == null or f[3] == null or f[3].get_meta("file", "") != file:
		if f[1] != null:
			f[1].get_parent().get_parent().queue_free()
		var src := _source(KAY + "Rig_Medium_%s.glb" % file)
		f[1] = _skel(src)
		f[3] = src.find_child("AnimationPlayer", true, false)
		f[3].set_meta("file", file)
		var m := {}
		for i in f[0].get_bone_count():
			m[f[0].get_bone_name(i)] = f[0].get_bone_name(i)
		f[2] = m
	var ap: AnimationPlayer = f[3]
	ap.play(clip)
	ap.seek(min(t, ap.current_animation_length - 0.02) if not clip.begins_with("Death") else ap.current_animation_length - 0.02, true)
	ap.pause()


static func _forward(sk: Skeleton3D, left: String, right: String) -> Vector3:
	var g := sk.global_transform
	var l := (g * sk.get_bone_global_rest(sk.find_bone(left))).origin
	var r := (g * sk.get_bone_global_rest(sk.find_bone(right))).origin
	return (l - r).cross(Vector3.UP).normalized()


static func retarget(tgt: Skeleton3D, src: Skeleton3D, map: Dictionary) -> void:
	var tg := tgt.global_transform
	var sg := src.global_transform
	# Gira la fuente para que mire hacia donde mira el destino.
	var keys: Array = map.keys()
	var tl := ""
	var tr := ""
	for k in keys:
		var kk: String = k
		if kk in ["UpperLeg.L", "thigh_l", "upperleg.l"]:
			tl = kk
		if kk in ["UpperLeg.R", "thigh_r", "upperleg.r"]:
			tr = kk
	var face := Basis()
	if tl != "" and tr != "":
		var ft := _forward(tgt, tl, tr)
		var fs := _forward(src, map[tl], map[tr])
		face = Basis(Quaternion(fs, ft))
	var src_rot := face * sg.basis.orthonormalized()
	var tgt_rot := tg.basis.orthonormalized()
	var globals := {}
	for i in tgt.get_bone_count():
		var parent := tgt.get_bone_parent(i)
		var pglob: Basis = globals[parent] if parent >= 0 else Basis()
		var name := tgt.get_bone_name(i)
		var g: Basis
		if map.has(name) and src.find_bone(map[name]) >= 0:
			var si := src.find_bone(map[name])
			var sp: Basis = src_rot * src.get_bone_global_pose(si).basis.orthonormalized()
			var sr: Basis = src_rot * src.get_bone_global_rest(si).basis.orthonormalized()
			var tr_w: Basis = tgt_rot * tgt.get_bone_global_rest(i).basis.orthonormalized()
			g = tgt_rot.inverse() * ((sp * sr.inverse()) * tr_w)
			var local: Basis = pglob.inverse() * g
			tgt.set_bone_pose_rotation(i, local.get_rotation_quaternion())
		else:
			g = pglob * Basis(tgt.get_bone_pose_rotation(i))
		globals[i] = g
	# Cadera: mueve la altura en proporcion a la estatura.
	var th := ""
	for k in keys:
		if k in ["Hips", "pelvis", "hips"]:
			th = k
	if th != "":
		var si := src.find_bone(map[th])
		# En el modelo actual las piernas cuelgan de Body, no de Hips: se mueve Body.
		var ti := tgt.find_bone("Body") if tgt.find_bone("Body") >= 0 else tgt.find_bone(th)
		var s_rest := src.get_bone_global_rest(si).origin
		var s_pose := src.get_bone_global_pose(si).origin
		var ratio: float = (tg.basis * tgt.get_bone_global_rest(tgt.find_bone(th)).origin).length() / max((sg.basis * s_rest).length(), 0.001)
		var d_world: Vector3 = face * (sg.basis * (s_pose - s_rest)) * ratio
		var d_tgt: Vector3 = tg.basis.inverse() * d_world
		var parent := tgt.get_bone_parent(ti)
		var pg: Transform3D = tgt.get_bone_global_rest(parent) if parent >= 0 else Transform3D()
		var rest_local := tgt.get_bone_rest(ti).origin
		tgt.set_bone_pose_position(ti, rest_local + pg.basis.inverse() * d_tgt)
