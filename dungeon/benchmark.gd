extends SceneTree
func _initialize():call_deferred("run")
func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../.engine"))
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,720)
	change_scene_to_file("res://menu.tscn")
	await scene_changed
	for k in [KEY_DOWN,KEY_DOWN,KEY_ENTER]:
		key(k)
	await scene_changed
	var w=current_scene
	print("Tela ",root.get_texture().get_size()," ",RenderingServer.get_video_adapter_name())
	for id in [0,7,30,18]:
		if id:w.teleport(id)
		for j in 500:
			await process_frame
			if not w.pending and not w.queue:break
		if id==0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://../.engine/entrada-game.png")
			print("Geração inicial ",w.elapsed," ms")
			key(KEY_F8)
			for i in 5:await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://../.engine/mapa-vale.png")
			key(KEY_F8)
		var durations=[]
		var draws=0.
		var tris=0.
		var start=Time.get_ticks_usec()
		var last=start
		for i in 200:
			w.hero.camera_rig.rotation.y=TAU*i/200.
			await process_frame
			var now=Time.get_ticks_usec()
			durations.append((now-last)/1000.)
			last=now
			draws+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			tris+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		durations.sort()
		print("Sala ",id," fps %.1f p95 %.2f ms draw %.0f tris %.0f setores %d"%[200000000./(last-start),durations[189],draws/200.,tris/200.,w.loaded.size()])
	var bridge=w.map.links.filter(func(e):return e.kind=="stone")[0]
	w.teleport(12)
	var path=bridge.points
	for j in 90:await process_frame
	var times=[]
	var last_tick=Time.get_ticks_usec()
	for i in 370:
		var t=i/369.
		w.hero.position=path[0].lerp(path[-1],t)+Vector3.UP*.1
		w.hero.camera_rig.rotation.y=-PI*.5
		await process_frame
		var now=Time.get_ticks_usec()
		times.append((now-last_tick)*.001)
		last_tick=now
	times.sort()
	print("Travessia %.1f FPS p95 %.2f ms máximo %.2f ms"%[370000./times.reduce(func(a,b):return a+b,0.),times[351],times.back()])
	key(KEY_F8)
	w.debug.wire(true)
	w.debug.nav=true
	w.debug.map_view.queue_redraw()
	for i in 3:await process_frame
	w.debug.wire(false)
	w.debug.free_view()
	for i in 6:await process_frame
	assert(w.get_node("Flight").free_camera and paused)
	key(KEY_F4)
	assert(not paused)
	w.debug.input.text="93"
	w.debug.generate()
	for i in 20:await process_frame
	print("Nova seed ",w.dungeon_seed)
	quit()
func key(code):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
