"""Copia los clips de Universal Animation Library (Quaternius, CC0) al esqueleto de Luis.

Lo llama build_models.py dentro de Blender. Cada hueso de Luis toma, en el mundo,
el mismo giro que hace su hueso equivalente de UAL desde la pose de reposo. Los dos
esqueletos están en pose T en reposo, así que el giro se puede copiar tal cual.
"""
import bpy
import math
from pathlib import Path
from mathutils import Matrix, Quaternion, Vector

UAL = Path(__file__).resolve().parents[1] / 'art/reference/ual/AnimationLibrary_Godot_Standard.gltf'

# Hueso de Luis -> hueso de UAL
BONE_MAP = {
    'Body': 'DEF-hips', 'Hips': 'DEF-hips', 'Abdomen': 'DEF-spine.001', 'Torso': 'DEF-spine.003',
    'Neck': 'DEF-neck', 'Head': 'DEF-head',
    'Shoulder.L': 'DEF-shoulder.L', 'UpperArm.L': 'DEF-upper_arm.L', 'LowerArm.L': 'DEF-forearm.L', 'Palm.L': 'DEF-hand.L',
    'Shoulder.R': 'DEF-shoulder.R', 'UpperArm.R': 'DEF-upper_arm.R', 'LowerArm.R': 'DEF-forearm.R', 'Palm.R': 'DEF-hand.R',
    'UpperLeg.L': 'DEF-thigh.L', 'LowerLeg.L': 'DEF-shin.L', 'Foot.L': 'DEF-foot.L',
    'UpperLeg.R': 'DEF-thigh.R', 'LowerLeg.R': 'DEF-shin.R', 'Foot.R': 'DEF-foot.R',
}
# Los pies de Luis cuelgan de la raíz (venían de un rig con IK): se colocan al final de la pierna
FEET = {'Foot.L': 'LowerLeg.L', 'Foot.R': 'LowerLeg.R'}
# El juego no usa estos: variantes con desplazamiento de raíz, magia, espada, antorcha y nado
SKIP = ('A_TPose', 'Roll_RM', 'Sword_Attack_RM', 'Spell_', 'Sword_', 'Idle_Torch', 'Swim_')


def _rot(matrix):
    return matrix.to_3x3().normalized()


def _forward(world, armature, left, right):
    bones = armature.data.bones
    l = world @ bones[left].head_local
    r = world @ bones[right].head_local
    forward = (l - r).cross(Vector((0, 0, 1)))
    forward.z = 0
    return forward.normalized()


def add_ual_actions(target):
    """Importa UAL, hornea cada clip en `target` como acción UAL_<clip> y borra lo importado."""
    scene = bpy.context.scene
    fps = scene.render.fps
    before = set(bpy.data.objects)
    old_actions = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=str(UAL))
    imported = [o for o in bpy.data.objects if o not in before]
    source = next(o for o in imported if o.type == 'ARMATURE')
    clips = [a for a in bpy.data.actions if a not in old_actions and not a.name.startswith(SKIP)]
    scene.render.fps = fps
    bpy.context.view_layer.update()

    tw = target.matrix_world.copy()
    sw = source.matrix_world.copy()
    tw_rot = _rot(tw)
    tw_lin_inv = tw.to_3x3().inverted()
    sw_rot = _rot(sw)
    tb = target.data.bones
    sb = source.data.bones
    # Giro alrededor del eje vertical: rotation_difference elige un eje cualquiera cuando
    # los dos esqueletos miran en sentidos opuestos, que es el caso aquí
    src_forward = _forward(sw, source, 'DEF-thigh.L', 'DEF-thigh.R')
    tgt_forward = _forward(tw, target, 'UpperLeg.L', 'UpperLeg.R')
    yaw = math.atan2(tgt_forward.y, tgt_forward.x) - math.atan2(src_forward.y, src_forward.x)
    face = Matrix.Rotation(yaw, 3, 'Z')
    ratio = (tw @ tb['Hips'].head_local).z / max((sw @ sb['DEF-hips'].head_local).z, 1e-4)
    # Blender guarda cada padre antes que sus hijos; los pies van al final porque siguen a la pierna
    order = [b for b in tb if b.name not in FEET] + [tb[name] for name in FEET]
    rest = {b.name: b.matrix_local.copy() for b in tb}
    rest_world_rot = {name: tw_rot @ _rot(m) for name, m in rest.items()}
    src_rest_world = {name: face @ sw_rot @ _rot(sb[name].matrix_local) for name in set(BONE_MAP.values())}
    src_hips_rest = sw @ sb['DEF-hips'].head_local
    # Las poses de reposo casi coinciden, pero hombros, cadera y pies difieren hasta 50°.
    # Primero se dobla cada hueso de Luis hacia la dirección de reposo de UAL
    align = {}
    for name, src in BONE_MAP.items():
        tdir = (tw @ tb[name].tail_local) - (tw @ tb[name].head_local)
        sdir = face @ ((sw @ sb[src].tail_local) - (sw @ sb[src].head_local))
        align[name] = tdir.normalized().rotation_difference(sdir.normalized()).to_matrix()
    pose_bones = target.pose.bones
    for pb in pose_bones:
        pb.rotation_mode = 'QUATERNION'
    if target.animation_data is None:
        target.animation_data_create()
    previous_action = target.animation_data.action
    if source.animation_data is None:
        source.animation_data_create()

    baked = []
    for clip in clips:
        source.animation_data.action = clip
        if clip.slots:
            source.animation_data.action_slot = clip.slots[0]
        start, end = int(clip.frame_range[0]), int(clip.frame_range[1])
        action = bpy.data.actions.new('UAL_' + clip.name)
        action.use_fake_user = True
        target.animation_data.action = action
        last = {}
        for frame in range(start, end + 1):
            scene.frame_set(frame)
            spb = source.pose.bones
            world = {}   # rotación en el mundo de cada hueso de Luis
            pose = {}    # matriz completa en espacio del armature
            for bone in order:
                name = bone.name
                parent = bone.parent.name if bone.parent else None
                if name in BONE_MAP:
                    src = BONE_MAP[name]
                    delta = (face @ sw_rot @ _rot(spb[src].matrix)) @ src_rest_world[src].inverted()
                    world[name] = delta @ align[name] @ rest_world_rot[name]
                elif parent:
                    world[name] = world[parent] @ rest_world_rot[parent].inverted() @ rest_world_rot[name]
                else:
                    world[name] = rest_world_rot[name]
                arm_rot = tw_rot.inverted() @ world[name]
                parent_pose = pose[parent] if parent else Matrix.Identity(4)
                rest_rel = rest[parent].inverted() @ rest[name] if parent else rest[name]
                base = parent_pose @ rest_rel
                local_rot = (_rot(base).inverted() @ arm_rot).to_quaternion()
                location = Vector()
                if name == 'Body':
                    shift = face @ ((sw @ spb['DEF-hips'].head) - src_hips_rest) * ratio
                    location = _rot(base).inverted() @ (tw_lin_inv @ shift)
                elif name in FEET:
                    leg = FEET[name]
                    target_head = pose[leg] @ (rest[leg].inverted() @ rest[name].translation)
                    location = _rot(base).inverted() @ (target_head - base.translation)
                if name in last:
                    local_rot.make_compatible(last[name])
                last[name] = local_rot
                pose[name] = base @ Matrix.Translation(location) @ local_rot.to_matrix().to_4x4()
                pb = pose_bones[name]
                pb.rotation_quaternion = local_rot
                pb.location = location
                pb.keyframe_insert('rotation_quaternion', frame=frame - start + 1)
                if name == 'Body' or name in FEET:
                    pb.keyframe_insert('location', frame=frame - start + 1)
        baked.append(action.name)

    target.animation_data.action = previous_action
    for obj in imported:
        bpy.data.objects.remove(obj, do_unlink=True)
    # Los clips originales de UAL no se exportan: solo quedan las copias horneadas
    for action in [a for a in bpy.data.actions if a not in old_actions and not a.name.startswith('UAL_')]:
        bpy.data.actions.remove(action)
    for pb in pose_bones:
        pb.location = Vector()
        pb.rotation_quaternion = Quaternion()
    print('UAL_BAKED', len(baked), baked)
    return baked
