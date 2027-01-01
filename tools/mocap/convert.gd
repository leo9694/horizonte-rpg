extends RefCounted

const SOURCE = preload("res://62.fbx")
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
		lib.add_animation("Dying",retarget_clip(SOURCE,path,dst,true))
		lib.add_animation("Magic2H",retarget_clip(preload("res://17.fbx"),path,dst,false))
		libraries[key]=lib
	ap.add_animation_library("death",libraries[key])

static func play(ap:AnimationPlayer):
	ap.speed_scale=1.
	ap.play("death/Dying",.1)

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
