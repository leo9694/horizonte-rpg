extends SkeletonModifier3D

# Sobrepõe o gesto ao tronco sem interromper o ciclo das pernas.
var clip: Animation
var time := 0.0
var tracks := {}
var hips := -1

func begin(animation: Animation):
	clip = animation
	time = 0
	tracks.clear()
	var sk := get_skeleton()
	for t in clip.get_track_count():
		if clip.track_get_type(t)!=Animation.TYPE_ROTATION_3D: continue
		var bone := sk.find_bone(clip.track_get_path(t).get_subname(0))
		if bone == 0:
			hips = t
		else:
			var parent := bone
			while parent>0:
				if parent==sk.find_bone("mixamorig_Spine"):
					tracks[bone] = t
					break
				parent = sk.get_bone_parent(parent)

func _process_modification():
	if not clip: return
	var sk := get_skeleton()
	var blend := smoothstep(0,0.11,time)*smoothstep(0,0.19,clip.length-time)
	for bone in tracks:
		var rot := clip.rotation_track_interpolate(tracks[bone],time)
		if sk.get_bone_parent(bone)==0 and hips>=0:
			rot = sk.get_bone_pose_rotation(0).inverse()*clip.rotation_track_interpolate(hips,time)*rot
		sk.set_bone_pose_rotation(bone,sk.get_bone_pose_rotation(bone).slerp(rot,blend))

