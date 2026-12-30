extends SceneTree
func _initialize():
	call_deferred("run")

func save_frame(label):
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	pic.resize(960,540)
	pic.save_png(OS.get_environment("TEMP")+"/rpg"+str(label)+".png")

func run():
	var world=load("res://world.tscn").instantiate()
	world.get_node("Arena").free()
	# Cenário isolado para medir as magias originais sem os drops do núcleo.
	world.get_node("Core").free()
	world.get_node("Hero").position=Vector3.ZERO
	root.add_child(world)
	current_scene=world
	var hero=world.get_node("Hero")
	hero.set_process_input(false)
	var s=hero.spells
	var t=preload("res://target.gd").new()
	world.add_child(t)
	t.position=Vector3(0.,1.15,-8)
	for i in 16: await physics_frame
	for id in 5:
		var key="spell_"+str(id+1)
		Input.action_press(key)
		await physics_frame
		await physics_frame
		s.charge=3.15
		for i in 42: await physics_frame
		if id==2: await save_frame(109)
		while not s.released: await physics_frame
		Input.action_release(key)
		for i in [27,26,7,37,28][id]: await physics_frame
		await save_frame(110+id)
		for i in 156: await physics_frame
	quit()

