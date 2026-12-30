extends SceneTree
var fails := 0
func _initialize():
	call_deferred("run")

func check(condition,label):
	print("OK " if condition else "FAIL ",label)
	if not condition: fails+=1

func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=true
	root.push_input(e)
	e.pressed=false
	root.push_input(e)

func motion(x,y):
	var e=InputEventMouseMotion.new()
	e.relative=Vector2(x,y)
	e.screen_relative=e.relative
	var hero=current_scene.get_node("Hero")
	hero.set_process_input(true)
	root.push_input(e,true)
	hero.set_process_input(false)

func wait_frames(n):
	for i in n: await physics_frame

func run():
	var world=load("res://world.tscn").instantiate()
	world.get_node("Arena").free()
	# Cenário isolado para medir as magias originais sem os drops do núcleo.
	world.get_node("Core").free()
	world.get_node("Hero").position=Vector3.ZERO
	root.add_child(world)
	current_scene=world
	var hero=world.get_node("Hero")
	var s=hero.spells
	var rig=hero.camera_rig
	hero.set_process_input(false)
	await wait_frames(8)
	key(KEY_T)
	await wait_frames(2)
	var targets=get_nodes_in_group("magic_targets")
	var windowed=DisplayServer.get_name()!="headless"
	if windowed:
		hero.set_process_input(true)
		key(KEY_ESCAPE)
		check(Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"Esc")
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=true
		e.position=root.size/2
		root.push_input(e)
		e.pressed=false
		root.push_input(e)
		check(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED,"clique")
		motion(100,40)
		check(abs(rig.rotation.y+0.25)<0.01 and abs(rig.rotation.x+0.185)<0.01,"mouse XY")
		motion(-100,-40)
	check(s.aim_point().distance_to(targets[0].global_position)<0.1,"mira inicial")
	for i in 5:
		var action="spell_"+str(i+1)
		Input.action_press(action)
		await wait_frames(3)
		Input.action_release(action)
		check(s.casting and s.pose.tracks.size()>35,"gesto "+str(i+1))
		if i==0:
			if windowed: motion(124,-10)
			else: rig.rotation=Vector3(-0.08,-0.31,0)
			check(s.aim_point().distance_to(targets[2].global_position)<0.1,"troca de alvo durante o gesto")
		await wait_frames(23 if i!=2 else 36)
		if windowed and i in [0,2,3]:
			await RenderingServer.frame_post_draw
			var pic=root.get_texture().get_image()
			pic.resize(768,432)
			pic.save_png(OS.get_environment("TEMP")+"/rpg"+str(80+i)+".png")
		await wait_frames(49)
		print(targets.map(func(t):return t.hits))
		rig.rotation=Vector3(-0.085,0,0)
	check(targets[0].hits==3 and targets[1].hits==1 and targets[2].hits==2,"dano das 5 magias")
	Input.action_press("forward")
	Input.action_press("sprint")
	Input.action_press("spell_1")
	await wait_frames(20)
	check(hero.position.z < -1.0 and s.casting and hero.player.current_animation=="move/Sprint","correr conjurando")
	Input.action_press("jump")
	await wait_frames(10)
	check(hero.position.y>0.35,"saltar conjurando")
	Input.action_release("forward")
	Input.action_release("sprint")
	Input.action_release("spell_1")
	Input.action_release("jump")
	await wait_frames(30)
	Input.action_press("spell_2")
	await wait_frames(3)
	Input.action_release("spell_2")
	await wait_frames(13)
	check(s.casting and s.slot==1,"segunda magia na fila")
	await wait_frames(65)
	key(KEY_T)
	await wait_frames(3)
	rig.rotation.x = -0.5
	var low = s.aim_point()
	rig.rotation.x = 0.2
	var high = s.aim_point()
	check(low.y<0.1 and high.y>4,"mira vertical livre")
	if windowed:
		motion(0,1200)
		check(is_equal_approx(rig.rotation.x,-1.2),"limite inferior")
		motion(0,-1200)
		check(is_equal_approx(rig.rotation.x,0.55),"limite superior")
	print("Falhas ",fails)
	quit(fails)





