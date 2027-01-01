extends SkeletonModifier3D

# Sobrepõe o gesto ao tronco sem interromper o ciclo das pernas.
var clip: Animation
var time := 0.0
var tracks := {}
var hips := -1
var pelvis := 0
var lock_point:=Vector3.INF
var aim:=Vector3.INF
var spine:=-1
var head:=-1

func begin(animation: Animation):
	clip = animation
	time = 0
	tracks.clear()
	hips=-1
	var sk := get_skeleton()
	pelvis=maxi(0,sk.find_bone("pelvis"))
	spine=sk.find_bone("spine_01")
	head=sk.find_bone("Head")
	for t in clip.get_track_count():
		if clip.track_get_type(t)!=Animation.TYPE_ROTATION_3D: continue
		var bone := sk.find_bone(clip.track_get_path(t).get_subname(0))
		if bone == pelvis:
			hips = t
		else:
			var parent := bone
			while parent>0:
				if parent==sk.find_bone("mixamorig_Spine"):
					tracks[bone] = t
					break
				parent = sk.get_bone_parent(parent)

func _process_modification():
	_apply_cast()
	if not lock_point.is_finite():return
	var sk=get_skeleton()
	if head<0:head=sk.find_bone("Head")
	if head<0:return
	var face=sk.get_bone_global_pose(head)
	var look=sk.to_local(lock_point)-face.origin
	if look.length_squared()<.001:return
	var correction=Quaternion(face.basis.z.normalized(),look.normalized())
	var weight=minf(1.,.65/maxf(.001,correction.get_angle()))
	face.basis=Basis(Quaternion.IDENTITY.slerp(correction,weight))*face.basis
	sk.set_bone_global_pose(head,face)

func _apply_cast():
	if not clip: return
	var sk := get_skeleton()
	var blend := smoothstep(0,0.11,time)*smoothstep(0,0.19,clip.length-time)
	for bone in tracks:
		var rot := clip.rotation_track_interpolate(tracks[bone],time)
		if sk.get_bone_parent(bone)==pelvis and hips>=0:
			rot = sk.get_bone_pose_rotation(pelvis).inverse()*clip.rotation_track_interpolate(hips,time)*rot
		sk.set_bone_pose_rotation(bone,sk.get_bone_pose_rotation(bone).slerp(rot,blend))
	# No UAL o quadril da locomoção gira sob o gesto. Compensa a torção no tronco.
	if spine<0 or head<0 or not aim.is_finite() or blend<=0.:return
	var face=sk.get_bone_global_pose(head)
	var desired=sk.to_local(aim)-face.origin
	if desired.length_squared()<.001:return
	var forward=face.basis.z.normalized()
	var yaw=wrapf(atan2(desired.x,desired.z)-atan2(forward.x,forward.z),-PI,PI)
	var torso=sk.get_bone_global_pose(spine)
	torso.basis=Basis(Vector3.UP,clampf(yaw,-1.15,1.15)*blend)*torso.basis
	sk.set_bone_global_pose(spine,torso)
	if lock_point.is_finite():return
	face=sk.get_bone_global_pose(head)
	var look=sk.to_local(aim)-face.origin
	if look.length_squared()<.001:return
	var correction=Quaternion(face.basis.z.normalized(),look.normalized())
	var weight=blend*minf(1.,.65/maxf(.001,correction.get_angle()))
	face.basis=Basis(Quaternion.IDENTITY.slerp(correction,weight))*face.basis
	sk.set_bone_global_pose(head,face)
