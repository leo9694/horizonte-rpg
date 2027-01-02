extends SceneTree

# Gera uma biblioteca pronta para uso, sem importar FBX ao iniciar a partida.
const DNA=preload("res://skill_dna.gd")
const OUTPUT="res://assets/spells/ual_casts.res"
const SOURCES=["Direct1H01_R","Direct1H01_L","Direct2H01","Call1H01_L","Omni01"]
const NAMES=["Direct1H01_R","Direct1H01_L","Direct2H01","Call1H01_L","Omni01","Summon","Bless","Hex"]
const SOURCE_INDEX=[0,1,2,3,4,3,2,0]
# Instante de extensão das mãos no movimento original.
const RELEASE=[.46,.46,.87,.72,.43,.72,.56,.47]

func _initialize():call_deferred("generate")

func generate():
	var model=preload("res://assets/UAL.glb").instantiate()
	var dst=model.get_node("Armature/Skeleton3D")
	var library=AnimationLibrary.new()
	for school in NAMES.size():
		var source=SOURCES[SOURCE_INDEX[school]]
		var actor=load("res://assets/spells/MagicAttack"+source+".fbx").instantiate()
		root.add_child(actor)
		var player=actor.get_node("AnimationPlayer")
		player.play("HumanF_MagicAttack"+source)
		var clip=bake(school,actor.get_node("Rig/Skeleton3D"),dst,player)
		library.add_animation(NAMES[school],clip)
		actor.free()
	model.free()
	quit(ResourceSaver.save(library,OUTPUT,ResourceSaver.FLAG_COMPRESS))

func bone_map(mirror:bool):
	var bones={"pelvis":"B-hips","spine_01":"B-spine","spine_02":"B-chest","spine_03":"B-chest","neck_01":"B-neck","Head":"B-head"}
	var arms={"clavicle":"shoulder","upperarm":"upperArm","lowerarm":"forearm","hand":"hand"}
	for side in ["l","r"]:
		var suffix=".R" if (side=="r")!=mirror else ".L"
		for name in arms:
			bones[name+"_"+side]="B-"+arms[name]+suffix
		for finger in ["index","middle","ring","pinky","thumb"]:
			var src=finger+("Finger" if finger in ["index","middle","ring"] else "")
			for digit in range(1,4):
				bones[finger+"_0"+str(digit)+"_"+side]="B-"+src+"0"+str(digit)+suffix
	return bones

func bake(school:int,src:Skeleton3D,dst:Skeleton3D,player:AnimationPlayer):
	var clip=Animation.new()
	clip.length=1.22 if school==2 else .98
	var mirror=school==5
	var bones=bone_map(mirror)
	var tracks={}
	var ids={}
	for name in bones:
		var id=dst.find_bone(name)
		ids[id]=src.find_bone(bones[name])
		assert(ids[id]>=0,bones[name])
		var track=clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track,NodePath("Armature/Skeleton3D:"+name))
		tracks[id]=track
	var release=DNA.PREP[school]
	var reflection=Basis.from_scale(Vector3(-1,1,1))
	var frames=ceili(clip.length*60.)
	for frame in frames+1:
		var t=clip.length*frame/frames
		var progress=clampf(t/release,0.,1.)
		var recovery=maxf(0.,(t-release)/(clip.length-release))
		var source_time=lerpf(RELEASE[school]*progress,player.current_animation_length,recovery)
		# Luz ergue as mãos e volta pelo mesmo arco, sem a pancada do feixe.
		if school==DNA.LIGHT:source_time=RELEASE[school]*progress*(1.-smoothstep(.12,1.,recovery))
		player.seek(source_time,true)
		var rotations={}
		var accent=smoothstep(.28,1.,progress)*(1.-smoothstep(.15,.95,recovery))
		for id in tracks:
			var i=ids[id]
			var delta=src.get_bone_global_pose(i).basis.orthonormalized()*src.get_bone_global_rest(i).basis.orthonormalized().inverse()
			if mirror:delta=reflection*delta*reflection
			var parent=dst.get_bone_parent(id)
			var rest=dst.get_bone_global_rest(id).basis.orthonormalized()
			var global_rot=delta*rest
			var parent_rot=rotations.get(parent,dst.get_bone_global_rest(parent).basis.orthonormalized())
			var local=parent_rot.inverse()*global_rot
			# A variação do braço se propaga aos dedos sem girar o punho isoladamente.
			rotations[id]=global_rot
			if dst.get_bone_name(id)=="upperarm_r":
				var axis=Vector3.UP if mirror else Vector3.RIGHT
				var angle=-.85 if mirror else (.62 if school==DNA.DARK else 0.)
				local=parent_rot.inverse()*Basis(axis,angle*accent)*global_rot
			clip.rotation_track_insert_key(tracks[id],t,local.get_rotation_quaternion())
	return clip
