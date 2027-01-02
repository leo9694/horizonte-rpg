extends SceneTree
func _initialize():call_deferred("run")
func frames(n):
	for i in n:await process_frame
func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../.engine"))
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,720)
	change_scene_to_file("res://dungeon/vale.tscn")
	await scene_changed
	var w=current_scene
	var h=w.hero
	h.spells.bar.hide()
	h.hide()
	await frames(45)
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	cam.fov=65.
	for id in [0,7,28,30,18,12,31]:
		w.teleport(id)
		var p=w.map.find_room(id).pos
		if id==0:cam.look_at_from_position(p+Vector3(2.8,2.46,8.),p+Vector3(0,2.4,-2.))
		if id==7:
			var e=w.map.links.filter(func(it):return it.a==7 and it.b==8)[0]
			cam.look_at_from_position(e.points[0]+Vector3(0,1.76,0),e.points[-1]+Vector3.UP*1.73)
		if id==28:cam.look_at_from_position(p+Vector3(2,2.1,1),Vector3(67,1.,14))
		if id==30:
			var e=w.map.links.filter(func(it):return it.a==29 and it.b==30)[0]
			cam.look_at_from_position(e.points[-1]+Vector3(-5,1.7,0),p+Vector3(0,2.,0))
		if id==12:
			cam.look_at_from_position(Vector3(-13,4.,-18.),Vector3(25,1.,-18.))
		if id==31:cam.look_at_from_position(Vector3(72,2.12,-9),Vector3(84,3.,4.))
		if id==18:cam.look_at_from_position(p+Vector3(3.,3.,10.),p+Vector3(0,1.5,-4.))
		await frames(90)
		for i in 380:
			if not w.pending and not w.queue:break
			await process_frame
		await frames(15)
		print(id," ",w.loaded.size()," ",Engine.get_frames_per_second()," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		await RenderingServer.frame_post_draw
		var im=root.get_texture().get_image()
		im.save_png("res://../.engine/vale%d.png"%id)
		im.resize(720,405)
		im.save_png("res://../.engine/small%d.png"%id)
	quit()
