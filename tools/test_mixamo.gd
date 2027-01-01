extends SceneTree
var fails=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func frames(n):
	for i in n:await physics_frame
func run():
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var h=w.get_node("Hero")
	var a=w.get_node("Arena")
	for bot in a.allies+a.enemies:bot.set_physics_process(false)
	await frames(8)
	var s=h.spells
	h.position=Vector3(0,0,35)
	h.pad.target=a.enemies[0]
	h.pad.target.position=h.position+Vector3.FORWARD*12.
	for name in ["WalkLeft","WalkRight","WalkForward","WalkBack","RunLeft","RunRight","RunForward","RunBack","Sprint"]:
		var clip=s.LIB.get_animation(name)
		var t=clip.find_track(^"Armature/Skeleton3D:pelvis",Animation.TYPE_POSITION_3D)
		check(t>=0 and clip.get_meta("stride")>1. and clip.track_get_key_value(t,0).distance_to(clip.track_get_key_value(t,clip.track_get_key_count(t)-1))<.015,name)
	h.body.take_damage(30)
	await frames(3)
	check(h.hit_pose.active,"reação breve")
	Input.action_press("right")
	await frames(14)
	check(not h.hit_pose.active and h.steps.weights.has(s.LIB.get_animation("RunRight")),"retoma passada lateral")
	for i in [0,1,3,4]:
		var key="spell_"+str(i+1)
		Input.action_press(key)
		await frames(6)
		h.body.take_damage(3)
		await frames(2)
		check(h.hit_pose.active and h.hit_pose.casting and s.casting and s.pose.clip==s.LIB.get_animation(s.CLIPS[i]) and s.charges.size()==(2 if i==4 else 1),"conjuração em movimento "+str(i))
		Input.action_release(key)
		await frames(48)
	Input.action_release("right")
	quit(fails)
