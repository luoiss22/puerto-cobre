extends SceneTree
# Convierte los clips de la Universal Animation Library (Quaternius, CC0) al
# esqueleto HumanArmature de luis.glb y pedestrian.glb, y guarda una
# AnimationLibrary por modelo en assets/animations/.
# Uso: godot --headless --path . -s _perf/bake_ual.gd
# Con `-- --nado` pasa solo los dos clips de nado de Luis a assets/animations/nado_luis.res
# La copia aplica a cada hueso el mismo giro, en el mundo, que hace el hueso
# de la fuente desde su pose de reposo; los dos esqueletos reposan en pose T.

const UAL := "res://assets/anim_src/ual/AnimationLibrary_Godot_Standard.gltf"
const FPS := 30.0
const SKIP := ["A_TPose", "Roll_RM", "Sword_Attack_RM", "Idle_Torch", "Spell_Simple_Enter", "Spell_Simple_Exit", "Spell_Simple_Idle", "Spell_Simple_Shoot", "Swim_Fwd", "Swim_Idle"]
const MAP := {
	"Hips": "DEF-hips", "Abdomen": "DEF-spine.001", "Torso": "DEF-spine.003", "Neck": "DEF-neck", "Head": "DEF-head",
	"Shoulder.L": "DEF-shoulder.L", "UpperArm.L": "DEF-upper_arm.L", "LowerArm.L": "DEF-forearm.L", "Palm.L": "DEF-hand.L",
	"Shoulder.R": "DEF-shoulder.R", "UpperArm.R": "DEF-upper_arm.R", "LowerArm.R": "DEF-forearm.R", "Palm.R": "DEF-hand.R",
	"UpperLeg.L": "DEF-thigh.L", "LowerLeg.L": "DEF-shin.L", "Foot.L": "DEF-foot.L",
	"UpperLeg.R": "DEF-thigh.R", "LowerLeg.R": "DEF-shin.R", "Foot.R": "DEF-foot.R",
	"Fingers.L": "DEF-f_middle.02.L", "Fingers.R": "DEF-f_middle.02.R",
	"Thumb1.L": "DEF-thumb.01.L", "Thumb2.L": "DEF-thumb.02.L", "Thumb1.R": "DEF-thumb.01.R", "Thumb2.R": "DEF-thumb.02.R",
}
var frame := 0
var _solo := []


func _process(_d: float) -> bool:
	frame += 1
	if frame == 1:
		for m in [load("res://assets/models/luis.glb").instantiate(), load(UAL).instantiate()]:
			root.add_child(m)
		return false
	if frame < 4:
		return false
	if "--nado" in OS.get_cmdline_user_args():
		_solo = ["Swim_Fwd", "Swim_Idle"]
		_bake("res://assets/models/luis.glb", "res://assets/animations/nado_luis.res")
		quit()
		return true
	for pair in [["res://assets/models/luis.glb", "res://assets/animations/ual_luis.res"], ["res://assets/models/pedestrian.glb", "res://assets/animations/ual_peaton.res"]]:
		_bake(pair[0], pair[1])
	quit()
	return true


func _bake(model_path: String, out: String) -> void:
	var tgt_root: Node3D = load(model_path).instantiate()
	root.add_child(tgt_root)
	var tap: AnimationPlayer = tgt_root.find_child("AnimationPlayer", true, false)
	tap.active = false
	var tsk: Skeleton3D = tgt_root.find_children("*", "Skeleton3D", true, false)[0]
	# Mismo prefijo de ruta que usan los clips que ya trae el modelo.
	var ref_path: String = str(tap.get_animation(tap.get_animation_list()[0]).track_get_path(0))
	var prefix: String = ref_path.substr(0, ref_path.find(":"))
	var src_root: Node3D = load(UAL).instantiate()
	root.add_child(src_root)
	src_root.position = Vector3(0, -50, 0)
	var sap: AnimationPlayer = src_root.find_child("AnimationPlayer", true, false)
	var ssk: Skeleton3D = src_root.find_children("*", "Skeleton3D", true, false)[0]
	var lib := AnimationLibrary.new()
	var body := tsk.find_bone("Body")
	for clip_name in sap.get_animation_list():
		if (clip_name not in _solo) if not _solo.is_empty() else clip_name in SKIP:
			continue
		var src_anim: Animation = sap.get_animation(clip_name)
		var anim := Animation.new()
		anim.length = src_anim.length
		anim.loop_mode = src_anim.loop_mode
		var tracks := {}
		for i in tsk.get_bone_count():
			var t := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(t, NodePath("%s:%s" % [prefix, tsk.get_bone_name(i)]))
			tracks[i] = t
		var pos_tracks := {}
		for b in [body, tsk.find_bone("Foot.L"), tsk.find_bone("Foot.R")]:
			var pt := anim.add_track(Animation.TYPE_POSITION_3D)
			anim.track_set_path(pt, NodePath("%s:%s" % [prefix, tsk.get_bone_name(b)]))
			pos_tracks[b] = pt
		var frames := int(ceil(src_anim.length * FPS))
		for f in frames + 1:
			var t: float = min(f / FPS, src_anim.length)
			sap.play(clip_name)
			sap.seek(t, true)
			sap.pause()
			_retarget(tsk, ssk)
			for i in tsk.get_bone_count():
				anim.rotation_track_insert_key(tracks[i], t, tsk.get_bone_pose_rotation(i))
			for b in pos_tracks:
				anim.position_track_insert_key(pos_tracks[b], t, tsk.get_bone_pose_position(b))
		lib.add_animation(clip_name, anim)
		print("bake ", out.get_file(), " ", clip_name, " ", snappedf(anim.length, 0.01), "s ", "loop" if anim.loop_mode != Animation.LOOP_NONE else "")
	ResourceSaver.save(lib, out, ResourceSaver.FLAG_COMPRESS)
	src_root.queue_free()
	tgt_root.queue_free()


static func _forward(sk: Skeleton3D, left: String, right: String) -> Vector3:
	var g := sk.global_transform
	var l := (g * sk.get_bone_global_rest(sk.find_bone(left))).origin
	var r := (g * sk.get_bone_global_rest(sk.find_bone(right))).origin
	return (l - r).cross(Vector3.UP).normalized()


func _retarget(tgt: Skeleton3D, src: Skeleton3D) -> void:
	var tg := tgt.global_transform
	var sg := src.global_transform
	var face := Basis(Quaternion(_forward(src, MAP["UpperLeg.L"], MAP["UpperLeg.R"]), _forward(tgt, "UpperLeg.L", "UpperLeg.R")))
	var src_rot := face * sg.basis.orthonormalized()
	var tgt_rot := tg.basis.orthonormalized()
	# Altura de la cadera: las piernas cuelgan de Body, asi que se mueve Body.
	var hs := src.find_bone(MAP["Hips"])
	var body := tgt.find_bone("Body")
	var s_rest := src.get_bone_global_rest(hs).origin
	var ratio: float = (tg.basis * tgt.get_bone_global_rest(tgt.find_bone("Hips")).origin).length() / max((sg.basis * s_rest).length(), 0.001)
	var d_world: Vector3 = face * (sg.basis * (src.get_bone_global_pose(hs).origin - s_rest)) * ratio
	var bparent := tgt.get_bone_parent(body)
	var pg_rest: Transform3D = tgt.get_bone_global_rest(bparent) if bparent >= 0 else Transform3D()
	var body_pos: Vector3 = tgt.get_bone_rest(body).origin + pg_rest.basis.inverse() * (tg.basis.inverse() * d_world)
	var globals := {}
	var wanted := {}
	for i in tgt.get_bone_count():
		var parent := tgt.get_bone_parent(i)
		var pglob: Transform3D = globals[parent] if parent >= 0 else Transform3D()
		var name := tgt.get_bone_name(i)
		var local_pos: Vector3 = body_pos if i == body else tgt.get_bone_rest(i).origin
		var local_basis: Basis = tgt.get_bone_rest(i).basis.orthonormalized()
		if MAP.has(name) and src.find_bone(MAP[name]) >= 0:
			var si := src.find_bone(MAP[name])
			var sp: Basis = src_rot * src.get_bone_global_pose(si).basis.orthonormalized()
			var sr: Basis = src_rot * src.get_bone_global_rest(si).basis.orthonormalized()
			var tr_w: Basis = tgt_rot * tgt.get_bone_global_rest(i).basis.orthonormalized()
			var g: Basis = tgt_rot.inverse() * ((sp * sr.inverse()) * tr_w)
			wanted[i] = g
			local_basis = pglob.basis.orthonormalized().inverse() * g
		tgt.set_bone_pose_rotation(i, local_basis.get_rotation_quaternion())
		tgt.set_bone_pose_position(i, local_pos)
		globals[i] = pglob * Transform3D(local_basis, local_pos)
	# Los pies cuelgan de la raiz (eran objetivos de IK): se ponen al final de cada pierna.
	for side in ["L", "R"]:
		var foot := tgt.find_bone("Foot." + side)
		var knee := tgt.find_bone("LowerLeg." + side)
		var offset: Transform3D = tgt.get_bone_global_rest(knee).affine_inverse() * tgt.get_bone_global_rest(foot)
		var pos: Vector3 = (globals[knee] * offset).origin
		var basis: Basis = wanted.get(foot, tgt.get_bone_global_rest(foot).basis.orthonormalized())
		var fparent := tgt.get_bone_parent(foot)
		var local: Transform3D = (globals[fparent] as Transform3D).affine_inverse() * Transform3D(basis, pos)
		tgt.set_bone_pose_rotation(foot, local.basis.get_rotation_quaternion())
		tgt.set_bone_pose_position(foot, local.origin)
