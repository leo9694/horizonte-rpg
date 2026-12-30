extends SceneTree

func _initialize():
	call_deferred("generate")

func generate():
	var y_bot=OS.get_cmdline_user_args().has("--ybot")
	var target = load("res://assets/YBot.fbx" if y_bot else "res://assets/XBot.fbx").instantiate()
	root.add_child(target)
	var dst: Skeleton3D = target.get_node("Skeleton3D")
	var names = {"B-hips":"Hips","B-spine":"Spine","B-chest":"Spine1","B-neck":"Neck","B-head":"Head"}
	var limbs = {"shoulder":"Shoulder","upperArm":"Arm","forearm":"ForeArm","hand":"Hand",
		"thigh":"UpLeg","shin":"Leg","foot":"Foot","toe":"ToeBase"}
	for side in ["Left","Right"]:
		var suffix = "." + side.left(1)
		for bone in limbs:
			names["B-"+bone+suffix] = side + limbs[bone]
		for finger in ["Thumb","Index","Middle","Ring","Pinky"]:
			var part = finger.to_lower() + ("Finger" if finger in ["Index","Middle","Ring"] else "")
			for digit in range(1,4):
				names["B-"+part+"0"+str(digit)+suffix] = side+"Hand"+finger+str(digit)
	var lib = AnimationLibrary.new()
	for clip in ["Direct1H01_L","Direct1H01_R","Direct2H01","Call1H01_L","Omni01"]:
		var source = load("res://assets/spells/MagicAttack"+clip+".fbx").instantiate()
		var src: Skeleton3D = source.get_node("Rig/Skeleton3D")
		var anim: Animation = source.get_node("AnimationPlayer").get_animation("HumanF_MagicAttack"+clip).duplicate(true)
		anim.loop_mode = Animation.LOOP_NONE
		for t in range(anim.get_track_count()-1,-1,-1):
			var name = str(anim.track_get_path(t).get_subname(0))
			if not names.has(name) or (anim.track_get_type(t) != Animation.TYPE_ROTATION_3D and not (name=="B-hips" and anim.track_get_type(t)==Animation.TYPE_POSITION_3D)):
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
					v = dst.get_bone_rest(j).origin + parent * (v - src.get_bone_rest(i).origin) * (1.02 if y_bot else 1.09)
					v.y += 0.01
				anim.track_set_key_value(t,k,v)

		lib.add_animation(clip,anim)
		source.free()

	var err = ResourceSaver.save(lib,"res://assets/y_cast.res" if y_bot else "res://assets/spells.res",ResourceSaver.FLAG_COMPRESS)
	target.free()
	quit(err)

func rest(s: Skeleton3D,i: int) -> Quaternion:
	return Quaternion.IDENTITY if i < 0 else s.get_bone_global_rest(i).basis.get_rotation_quaternion()

