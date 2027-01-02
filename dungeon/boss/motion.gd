extends RefCounted
# Um esqueleto UAL sem malhas serve de referência para os comprimentos do rei.
const Assets=preload("res://assets/animations.gd")
const Cast=preload("res://cast_pose.gd")
const S=preload("channel.gd").State
var skeleton:Skeleton3D
var tracks={}
var ids={}
var rest={}
var pose={}
var walk_weight=0.
var run_weight=0.
var local=Vector3.ZERO
var hit_time=10.
var attack_lean=Vector3.ZERO

func build(parent):
	var source=preload("res://assets/UAL.glb").instantiate()
	skeleton=source.get_node("Armature/Skeleton3D")
	skeleton.get_parent().remove_child(skeleton)
	source.free()
	for child in skeleton.get_children():child.free()
	parent.add_child(skeleton)
	for key in ["Head","foot_r","foot_l","hand_r","hand_l","spine_03"]:
		var i=skeleton.find_bone(key)
		while i>=0:
			var bone=String(skeleton.get_bone_name(i))
			ids[bone]=i
			rest[bone]=skeleton.get_bone_global_rest(i)
			i=skeleton.get_bone_parent(i)

func sample(clip:Animation,seconds:float,weight=1.):
	if weight<=0.:return
	if not tracks.has(clip):
		var indices={}
		for i in clip.get_track_count():
			if clip.track_get_type(i)!=Animation.TYPE_ROTATION_3D:continue
			var name=String(clip.track_get_path(i).get_subname(0))
			if ids.has(name):indices[ids[name]]=i
		tracks[clip]=indices
	for i in tracks[clip]:
		var q=clip.rotation_track_interpolate(tracks[clip][i],seconds)
		if weight<1.:q=skeleton.get_bone_pose_rotation(i).slerp(q,weight)
		skeleton.set_bone_pose_rotation(i,q)

func read(bone):
	return skeleton.get_bone_global_pose(ids[bone])

func delta_rotation(bone):
	var delta=read(bone).basis*rest[bone].basis.inverse()
	return delta.orthonormalized().get_rotation_quaternion()

func cycle(key,phase,weight):
	var clip=Assets.combat.get_animation(key)
	sample(clip,clip.length*phase,weight)

func locomotion(t,dt,velocity,phase):
	local=local.lerp(velocity,1.-exp(-dt*8.))
	var speed=local.length()/preload("definition.gd").MOVE_RATE
	walk_weight=smoothstep(.06,1.25,speed)
	run_weight=smoothstep(2.35,5.2,speed)
	skeleton.reset_bone_poses()
	if walk_weight>.001:
		var lateral=absf(local.x)/maxf(.001,absf(local.z)+absf(local.x))
		var along="Forward" if local.z>=0 else "Back"
		var across="Left" if local.x>=0 else "Right"
		cycle("Walk"+along,phase,1.)
		cycle("Walk"+across,phase,lateral)
		cycle("Run"+along,phase,run_weight*(1.-lateral))
		cycle("Run"+across,phase,run_weight*lateral)
		if local.z>0.:cycle("Sprint",phase,smoothstep(4.5,5.6,speed)*(1.-lateral))
	var idle=Assets.combat.get_animation("Idle")
	sample(idle,fposmod(t*.75,idle.length),1.-walk_weight)
	hit_time+=dt
	var hit=Assets.combat.get_animation("Hit")
	if hit_time<hit.length:
		sample(hit,hit_time,.39*smoothstep(0.,.07,hit_time)*smoothstep(0.,.22,hit.length-hit_time))
	for name in ids:pose[name]=read(name).origin
	var hips=delta_rotation("pelvis")
	var chest=delta_rotation("spine_03")
	return [hips,hips.inverse()*chest,chest.inverse()*delta_rotation("Head")]

func leg(s):
	var suffix="_r" if s<0 else "_l"
	var hip=pose["thigh"+suffix]
	var knee=pose["calf"+suffix]
	var ankle=pose["foot"+suffix]
	var forward=knee-(hip+ankle)*.5
	var floor_height=minf(pose.foot_r.y,pose.foot_l.y)
	return [forward.normalized(),clampf((ankle.y-floor_height)*3.4,0.,.98)]

# O contato do clipe coincide com o final de Casting, mesmo com esperas do coordenador.
func attack(arm):
	var p=arm.progress()
	var time=0.
	var weight=0.
	match arm.state:
		S.Aiming:
			weight=.28*p
			time=.12*p
		S.Anticipation:
			weight=.28+.72*p
			time=.12+.36*p
		S.Charging:
			weight=1.
			time=.48+.22*p
		S.Casting:
			weight=1.
			time=.70+.30*p
		S.FollowThrough:
			weight=1.
			time=1.+.47*p
		S.Recovery:
			weight=1.-p
			time=1.47+.53*p
	var suffix="_r" if arm.side<0 else "_l"
	var hum=pose["upperarm"+suffix].direction_to(pose["lowerarm"+suffix])
	var wrist=pose["lowerarm"+suffix].direction_to(pose["hand"+suffix])
	var swing=Vector3(hum.x,hum.y*.38,hum.z)*walk_weight
	var result={"swing":swing,"swing_fore":Vector3(wrist.x,wrist.y*.3,wrist.z)*walk_weight,
		"weight":weight,"torso":Vector3.ZERO,"arm":Vector3.ZERO,"fore":Vector3.ZERO}
	if weight<=0.:return result
	var key=["Fire","Ice","Direct2H01"][arm.spell.base]
	var clip=Assets.combat.get_animation(key)
	var contact=Cast.CONTACT[key]
	var seconds=contact*time if time<=1. else lerpf(contact,clip.length,time-1.)
	skeleton.reset_bone_poses()
	sample(clip,seconds)
	var hands=Assets.HANDS[Assets.CLIPS.find(key)]
	var source=suffix if hands.size()==2 else "_"+hands[0]
	var mirror=Vector3(-1,1,1) if source!=suffix else Vector3.ONE
	var elbow=read("lowerarm"+source).origin
	result.arm=read("upperarm"+source).origin.direction_to(elbow)*mirror
	result.fore=elbow.direction_to(read("hand"+source).origin)*mirror
	var rotation=delta_rotation("spine_03").get_euler()
	result.torso=Vector3(rotation.x,rotation.y*mirror.x,rotation.z*mirror.x).limit_length(.68)*weight
	return result
