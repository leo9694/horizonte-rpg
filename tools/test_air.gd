extends SceneTree
var fails=0
var h
var cam
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func frames(n):
	for i in n:await physics_frame
func shot(id):
	if DisplayServer.get_name()=="headless":return
	cam.position=Vector3(1.85,1.54,1.45)
	cam.look_at(h.position+Vector3.UP*.88)
	cam.reset_physics_interpolation()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../.engine/air%d.png"%id)
func run():
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	h=w.get_node("Hero")
	var a=w.get_node("Arena")
	for bot in a.allies+a.enemies:bot.set_physics_process(false)
	h.set_process_input(false)
	# Isola as ações simuladas do controle físico nesta cena de teste.
	for action in ["left","right","forward","back","look_left","look_right","look_up","look_down","jump"]:
		InputMap.action_erase_events(action)
		Input.action_release(action)
	h.position=Vector3(0,0,40)
	await frames(10)
	if DisplayServer.get_name()!="headless":
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(480,410)
		cam=Camera3D.new()
		h.add_child(cam)
		cam.make_current()
		h.spells.bar.hide()
	for i in 2:
		if i:
			Input.action_press("forward")
			h.sprinting=true
			await frames(16)
		Input.action_press("jump")
		await frames(2)
		Input.action_release("jump")
		check(h.player.current_animation==("move/JumpRun" if i else "move/Jump"),"salto "+str(i))
		await frames(19)
		check(h.position.y>.95 and h.position.y<1.12,"altura")
		await shot(10+i)
		for k in 32:
			await physics_frame
			if h.is_on_floor():break
		await frames(2)
		print("landing ",h.is_on_floor()," ",h.player.current_animation," ",h.landing_left," ",h.running_jump," ",h.position)
		check(h.is_on_floor() and h.player.current_animation==("move/LandRun" if i else "move/Land"),"pouso")
		await shot(20+i)
		await physics_frame
		h.pad.press_b(true)
		h.pad.roll_axis=Vector2.UP
		h.pad.press_b(false)
		await frames(2)
		print("roll ",h.player.current_animation," ",h.locomotion," ",h.dash_dir)
		check(h.player.current_animation==("move/RollRun" if i else "move/Roll"),"rolamento no pouso")
		await frames(10)
		await shot(30+i)
		await frames(20)
		Input.action_release("forward")
		await frames(15)
	h.pad.target=a.enemies[0]
	h.pad.target.position=h.position+Vector3.FORWARD*9.
	await frames(12)
	for i in 2:
		h.pad.press_b(true)
		h.pad.roll_axis=Vector2.DOWN if i else Vector2.RIGHT
		h.pad.press_b(false)
		for j in 30:
			await physics_frame
			if j in [7,11,15,20]:await shot(40+i*30+j)
	h.movement_audio.silence()
	OS.delay_msec(150)
	quit(fails)
