extends SceneTree

# Godot --disable-vsync --fixed-fps 60 --resolution 1280x720 -s tools/bench_fx.gd
func _initialize():
	call_deferred("run")

func run():
	var world=load("res://world.tscn").instantiate()
	world.get_node("Arena").free()
	world.get_node("Hero/Spells").reduced_effects=OS.get_cmdline_user_args().has("--light")
	# Cenário isolado para medir as magias originais sem os drops do núcleo.
	world.get_node("Core").free()
	world.get_node("Hero").position=Vector3.ZERO
	root.add_child(world)
	current_scene=world
	var hero=world.get_node("Hero")
	hero.set_process_input(false)
	hero.wants_mouse=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var s=hero.spells
	var frames=[105,105,36,135,165,112]
	for step in 45: await process_frame
	print("size ",root.size)
	for id in [6,5,0,1,2,3,4]:
		var n=frames[id] if id<6 else 60
		var times=[]
		var draws=[]
		var nodes=[]
		var last=Time.get_ticks_usec()
		if id<5:
			var fx=preload("res://magic_fx.gd").new()
			world.add_child(fx)
			fx.fire(id,s.COLORS[id],Vector3.ZERO,Vector3(0,1.26,-0.8),Vector3(0,1.15,-8),16)
		if id==5: Input.action_press("spell_3")
		for frame in n:
			await process_frame
			var now=Time.get_ticks_usec()
			times.append((now-last)*0.001)
			last=now
			draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			nodes.append(get_node_count())
		times.sort()
		print(["fire","ice","beam","storm","pulse","aura","idle"][id]," ms median/p95 ",snapped(times[n/2],0.01)," ",snapped(times[int(n*0.95)],0.01)," draws max ",draws.max()," nodes max ",nodes.max())
		if id==5: Input.action_release("spell_3")
		for step in (154 if id==5 else 65): await process_frame
	quit()


