extends SceneTree

# Execute com godot --headless -s tools/retarget.gd depois de importar os modelos.
func _initialize():
	call_deferred("generate")

func generate():
	var source = load("res://assets/UAL.glb").instantiate()
	var y_bot=OS.get_cmdline_user_args().has("--ybot")
	var target = load("res://assets/YBot.fbx" if y_bot else "res://assets/XBot.fbx").instantiate()

	var src: Skeleton3D = source.get_node("Armature/Skeleton3D")
	var dst: Skeleton3D = target.get_node("Skeleton3D")
	var names = {"pelvis":"Hips", "spine_01":"Spine", "spine_02":"Spine1",
		"spine_03":"Spine2", "neck_01":"Neck", "Head":"Head"}
	var limbs = {"clavicle":"Shoulder", "upperarm":"Arm", "lowerarm":"ForeArm",
		"hand":"Hand", "thigh":"UpLeg", "calf":"Leg", "foot":"Foot", "ball":"ToeBase"}
	for side in ["Left","Right"]:
		var suffix = "_" + side.left(1).to_lower()
		for bone in limbs:
			names[bone + suffix] = side + limbs[bone]
		for finger in ["Thumb","Index","Middle","Ring","Pinky"]:
			for digit in range(1,4):
				names[finger.to_lower() + "_0" + str(digit) + suffix] = side + "Hand" + finger + str(digit)

	var lib = AnimationLibrary.new()
	var clips=["Idle","Walk","Sprint","Jump"]
	if not y_bot: clips.append("Roll")
	for clip in clips:
		var anim: Animation = source.get_node("AnimationPlayer").get_animation(clip).duplicate(true)
		anim.loop_mode = Animation.LOOP_NONE if clip=="Roll" else Animation.LOOP_LINEAR
		for t in range(anim.get_track_count()-1,-1,-1):
			var name = str(anim.track_get_path(t).get_subname(0))
			if not names.has(name):
				anim.remove_track(t)
				continue
			var i = src.find_bone(name)
			var j = dst.find_bone("mixamorig_" + names[name])
			assert(i >= 0 and j >= 0)
			anim.track_set_path(t,NodePath("Skeleton3D:" + dst.get_bone_name(j)))
			# Converte os eixos locais mantendo a pose de repouso do modelo.
			var parent = rest(dst,dst.get_bone_parent(j)).inverse() * rest(src,src.get_bone_parent(i))
			var offset = rest(src,i).inverse() * rest(dst,j)
			for k in anim.track_get_key_count(t):
				var v = anim.track_get_key_value(t,k)
				if anim.track_get_type(t) == Animation.TYPE_ROTATION_3D:
					v = (parent * v * offset).normalized()
				else:
					v = dst.get_bone_rest(j).origin + parent * (v - src.get_bone_rest(i).origin) * (1.0 if y_bot else 1.07)
					v.y += {"Idle":0.009, "Walk":0.006, "Sprint":-0.032, "Jump":0.15,"Roll":0.04}[clip]
				anim.track_set_key_value(t,k,v)
		lib.add_animation(clip,anim)
		
	var err = ResourceSaver.save(lib,"res://assets/y_move.res" if y_bot else "res://assets/movement.res",ResourceSaver.FLAG_COMPRESS)
	source.free()
	target.free()
	quit(err)

func rest(s: Skeleton3D,i: int) -> Quaternion:
	return Quaternion.IDENTITY if i < 0 else s.get_bone_global_rest(i).basis.get_rotation_quaternion()

