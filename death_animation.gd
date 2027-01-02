extends RefCounted

static var FALLS:AnimationLibrary=preload("res://assets/animations.gd").falls
static var libraries := {}

static func bone_map() -> Dictionary:
	var names={"Hips":"pelvis","Spine":"spine_01","Spine1":"spine_02","Spine2":"spine_03","Neck":"neck_01","Head":"Head"}
	var limbs={"Shoulder":"clavicle","Arm":"upperarm","ForeArm":"lowerarm","Hand":"hand","UpLeg":"thigh","Leg":"calf","Foot":"foot","ToeBase":"ball"}
	for side in ["Left","Right"]:
		var suffix="_"+side.left(1).to_lower()
		for bone in limbs:names[side+bone]=limbs[bone]+suffix
		for finger in ["Thumb","Index","Middle","Ring","Pinky"]:
			for digit in range(1,4):
				names[side+"Hand"+finger+str(digit)]=finger.to_lower()+"_0"+str(digit)+suffix
	return names

static func rest(sk:Skeleton3D,i:int)->Quaternion:
	return Quaternion.IDENTITY if i<0 else sk.get_bone_global_rest(i).basis.get_rotation_quaternion()

static func install(ap:AnimationPlayer,dst:Skeleton3D):
	var path=ap.get_node(ap.root_node).get_path_to(dst)
	var key=str(path,":",dst.get_bone_global_rest(0),":",dst.get_bone_global_rest(1))
	if not libraries.has(key):
		var lib=AnimationLibrary.new()
		lib.add_animation("Dying",retarget_clip(load("res://assets/Dying.fbx"),path,dst,true) if (not OS.has_feature("editor") or FileAccess.file_exists("res://assets/Dying.fbx")) and ResourceLoader.exists("res://assets/Dying.fbx") else FALLS.get_animation("Forward"))
		lib.add_animation("Magic2H",retarget_clip(load("res://assets/Magic2H.fbx"),path,dst,false) if (not OS.has_feature("editor") or FileAccess.file_exists("res://assets/Magic2H.fbx")) and ResourceLoader.exists("res://assets/Magic2H.fbx") else preload("res://assets/animations.gd").casts.get_animation("Direct2H01"))
		for name in FALLS.get_animation_list():lib.add_animation(name,FALLS.get_animation(name))
		libraries[key]=lib
	ap.add_animation_library("death",libraries[key])

static func choose(model:Node3D,direction:Vector3)->StringName:
	var local=model.global_basis.inverse()*direction
	# Neste rig +Z aponta para frente e +X é a esquerda do personagem.
	if maxf(absf(local.x),absf(local.z))<.001:return &"death/Dying"
	if absf(local.z)>=absf(local.x):
		return &"death/Forward" if local.z>0 else &"death/Backward"
	return &"death/Left" if local.x>0 else &"death/Right"

static func play(ap:AnimationPlayer,model:Node3D,direction:Vector3):
	ap.speed_scale=1.
	ap.play(choose(model,direction),.1)

static func retarget_clip(scene:PackedScene,path:NodePath,dst:Skeleton3D,dying:bool)->Animation:
	var source=scene.instantiate()
	var src:Skeleton3D=source.get_child(0)
	var anim:Animation=source.get_node("AnimationPlayer").get_animation("mixamo_com").duplicate(true)
	var names=bone_map()
	var ual=dst.find_bone("pelvis")>=0
	var hips=dst.find_bone("pelvis" if ual else "mixamorig_Hips")
	var scale_factor=dst.get_bone_global_rest(hips).origin.y/src.get_bone_global_rest(0).origin.y
	anim.loop_mode=Animation.LOOP_NONE
	for t in range(anim.get_track_count()-1,-1,-1):
		var bone=str(anim.track_get_path(t).get_subname(0))
		var i=src.find_bone(bone)
		var j=dst.find_bone(names.get(bone.trim_prefix("mixamorig_"),bone) if ual else bone)
		if i<0 or j<0 or (anim.track_get_type(t)!=Animation.TYPE_ROTATION_3D and j!=hips):
			anim.remove_track(t)
			continue
		anim.track_set_path(t,NodePath(str(path,":",dst.get_bone_name(j))))
		# Converte os eixos locais e escala o deslocamento do quadril pela altura do modelo.
		var parent=rest(dst,dst.get_bone_parent(j)).inverse()*rest(src,src.get_bone_parent(i))
		var offset=rest(src,i).inverse()*rest(dst,j)
		for k in anim.track_get_key_count(t):
			var v=anim.track_get_key_value(t,k)
			if anim.track_get_type(t)==Animation.TYPE_ROTATION_3D:
				v=(parent*v*offset).normalized()
			else:
				var lift=.04*(1.-smoothstep(.2,.7,v.y)) if ual and dying else 0.
				v=dst.get_bone_rest(j).origin+parent*((v-src.get_bone_rest(i).origin)*scale_factor+Vector3.UP*lift)
			anim.track_set_key_value(t,k,v)
	source.free()
	if not dying:
		# A extensão das mãos aos 1,30 s coincide com o disparo do Feixe.
		for t in anim.get_track_count():
			for k in anim.track_get_key_count(t):
				var time=anim.track_get_key_time(t,k)
				var frame=remap(time,0.,1.3,0.,.84) if time<=1.3 else remap(time,1.3,anim.length,.84,1.2)
				anim.track_set_key_time(t,k,frame)
		anim.length=1.2
	return anim
