extends SkeletonModifier3D

# Superpone el torso del golpe (UAL_Punch_Jab) sin interrumpir el ciclo de las piernas.
var progress := -1.0
var mirror := false
var _clip: Animation
var _tracks: Dictionary[int, int] = {}
var _opposite: Dictionary[int, int] = {}
var _mirror_axes: Dictionary[int, Basis] = {}
var _mirror_rest: Dictionary[int, Basis] = {}


func configure(clip: Animation) -> void:
	_clip = clip
	var skeleton := get_skeleton()
	var torso := skeleton.find_bone("Abdomen")
	if torso < 0:
		return
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var path := clip.track_get_path(track)
		if path.get_subname_count() == 0:
			continue
		var bone := skeleton.find_bone(path.get_subname(0))
		var ancestor := bone
		while ancestor >= 0 and ancestor != torso:
			ancestor = skeleton.get_bone_parent(ancestor)
		if ancestor == torso:
			_tracks[bone] = track
			var side := String(skeleton.get_bone_name(bone))
			var opposite := bone
			if side.ends_with(".R") or side.ends_with(".L"):
				opposite = skeleton.find_bone(side.left(-2) + (".L" if side.ends_with(".R") else ".R"))
			if opposite < 0:
				continue
			# Reflejar en el espacio del esqueleto, respetando los ejes de cada brazo.
			var source := skeleton.get_bone_global_rest(skeleton.get_bone_parent(bone)).basis.orthonormalized()
			var dest := skeleton.get_bone_global_rest(skeleton.get_bone_parent(opposite)).basis.orthonormalized()
			var axes := dest.transposed() * Basis.FLIP_X * source
			_opposite[bone] = opposite
			_mirror_axes[bone] = axes
			_mirror_rest[bone] = skeleton.get_bone_rest(bone).basis.orthonormalized().transposed() * axes.transposed() * skeleton.get_bone_rest(opposite).basis.orthonormalized()


func _process_modification() -> void:
	if progress < 0.0 or _clip == null:
		return
	var weight := smoothstep(0.0, 0.18, progress) * (1.0 - smoothstep(0.7, 1.0, progress))
	var skeleton := get_skeleton()
	for bone: int in _tracks:
		var dest := bone
		var strike := _clip.rotation_track_interpolate(_tracks[bone], _clip.length * progress)
		if mirror and _opposite.has(bone):
			dest = _opposite[bone]
			strike = (_mirror_axes[bone] * Basis(strike) * _mirror_rest[bone]).get_rotation_quaternion()
		var base := skeleton.get_bone_pose_rotation(dest)
		skeleton.set_bone_pose_rotation(dest, base.slerp(strike, weight))
