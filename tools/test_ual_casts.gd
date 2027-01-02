extends SceneTree

const DNA=preload("res://skill_dna.gd")
var failures=0

func _initialize():call_deferred("run")

func check(ok,label):
	if not ok:
		print("FAIL ",label)
		failures+=1

func run():
	change_scene_to_file("res://arena_match.tscn")
	await scene_changed
	var h=current_scene.get_node("Hero")
	var s=h.spells
	var arena=current_scene.get_node("Arena")
	for bot in arena.allies+arena.enemies:bot.set_physics_process(false)
	for i in 8:await physics_frame
	var signatures=[]
	for i in DNA.NAMES.size():
		var clip=s.LIB.get_animation(s.CLIPS[i])
		var signature=[]
		for arm in ["upperarm_l","upperarm_r","lowerarm_l","lowerarm_r"]:
			var track=clip.find_track(NodePath("Armature/Skeleton3D:"+arm),Animation.TYPE_ROTATION_3D)
			signature.append(clip.rotation_track_interpolate(track,DNA.PREP[i]))
		check(not signature in signatures,DNA.NAMES[i]+" gesto repetido")
		signatures.append(signature)
	for airborne in [false,true]:
		if airborne:
			Input.action_press("flight_toggle")
			await physics_frame
			await physics_frame
			Input.action_release("flight_toggle")
			for j in 32:await physics_frame
		for code in [0,1,2,3,4,DNA.RITES,DNA.RITES+1,DNA.RITES+2,DNA.RITES+3]:
			if not code in s.codes:s.codes.append(code)
			s.set_slot(0,code)
			s.remaining[0]=0.
			Input.action_press("spell_1")
			for j in 12:await physics_frame
			var school=DNA.decode(code).base
			var label=DNA.NAMES[school]+(" no ar" if airborne else " no chão")
			check(h.flight.flying==airborne and s.casting and s.pose.clip==s.LIB.get_animation(s.CLIPS[school]),label)
			check(s.pose.tracks.size()>=40 and s.pose.time>0.,label+" ossos")
			check(s.charges.size()==s.HANDS[school].size(),label+" orbes")
			for j in s.charges.size():
				check(s.charges[j].bone_name=="hand_"+s.HANDS[school][j],label+" mão")
			Input.action_release("spell_1")
			for j in 65:
				await physics_frame
				if s.released:break
			check(s.released and h.flight.flying==airborne,label+" disparo")
			s.interrupt()
			await physics_frame
	print("Falhas ",failures)
	# O mixer de áudio roda em tempo real mesmo com a simulação acelerada.
	for v in current_scene.find_children("*","AudioStreamPlayer",true,false)+current_scene.find_children("*","AudioStreamPlayer3D",true,false):
		v.stop()
	OS.delay_msec(150)
	quit(failures)
