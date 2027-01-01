extends SceneTree
var fails=0
var h
var inverted=false
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func sample():
	if not h.roll_pose.active:return
	var sk=h.spells.skeleton
	var i=h.roll_pose.pelvis
	var tilt=sk.get_bone_global_pose(i).basis*sk.get_bone_global_rest(i).basis.inverse()
	if tilt.y.y<-.8:inverted=true
func run():
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	h=w.get_node("Hero")
	var a=w.get_node("Arena")
	for bot in a.allies+a.enemies:bot.set_physics_process(false)
	for i in 8:await physics_frame
	var foe=a.enemies[0]
	h.pad.target=foe
	h.roll_pose.modification_processed.connect(sample)
	var preview=DisplayServer.get_name()!="headless"
	var cam=Camera3D.new()
	w.add_child(cam)
	if preview:
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(440,340)
		cam.make_current()
		h.spells.bar.hide()
	for input in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2(1,1).normalized(),Vector2.UP]:
		h.position=Vector3(0,0,40)
		foe.position=h.position+Vector3(0,0,-10)
		for i in 16:await physics_frame
		h.stamina=100.
		h.camera_rig.rotation.y=1.2
		h.pad.press_b(true)
		h.pad.roll_axis=input
		h.pad.press_b(false)
		var start=h.position
		var facing=1.
		inverted=false
		for i in 28:
			await physics_frame
			facing=minf(facing,h.model.global_basis.z.dot(h.position.direction_to(foe.position)))
			if preview and input in [Vector2.RIGHT,Vector2.DOWN] and i in [5,8,12,16,20]:
				cam.global_position=h.position+Vector3(0,1.2,-2.15) if input==Vector2.RIGHT else h.position+Vector3(2.15,1.2,0)
				cam.look_at(h.position+Vector3.UP*.88)
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://../.engine/roll%d_%d.png"%[int(input.x),i])
		check((h.position-start).distance_to(Vector3(input.x,0,input.y)*4.6)<.03,str(input)+" deslocamento")
		check(h.pad.target==foe and facing>.99 and inverted and not h.roll_pose.active,"giro e mira "+str(facing))
		check(h.stamina>=80 and h.stamina<82,"custo")
	h.stamina=100.
	for axis in [Vector2.LEFT,Vector2.DOWN]:
		h.pad.press_b(true)
		h.pad.roll_axis=axis
		h.pad.press_b(false)
		await physics_frame
		while h.dash_left>.11:await physics_frame
	while h.dash_left>0. and h.dash_left<.2:await physics_frame
	check(h.dash_left>.39 and h.stamina==60 and h.pad.target==foe,"esquivas em sequência com mira")
	check(h.dash_dir.dot(foe.position.direction_to(h.position))>.999,"recuo conforme a nova posição do alvo")
	quit(fails)
