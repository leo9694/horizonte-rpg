extends SceneTree
func _initialize():call_deferred("run")
func snap(label):
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../.engine/"+label+".png")
func run():
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(960,540)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../.engine"))
	change_scene_to_file("res://menu.tscn")
	await scene_changed
	await snap("choices")
	change_scene_to_file("res://heron_match.tscn")
	await scene_changed
	print(current_scene.get_node("Scenery").stats)
	await snap("combat")
	for i in 140:await physics_frame
	await snap("fight")
	current_scene.get_node("Inspection").open_panel()
	await snap("inspect")
	current_scene.get_node("Inspection").close_panel()
	paused=true
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	cam.near=.26
	cam.fov=48
	current_scene.get_node("Hero/Spells").bar.visible=false
	for child in current_scene.get_children():
		if child is Node3D and child.name not in ["Sun","Ground","Scenery","Daylight"]:child.hide()
	var views={"cliff":[Vector3(18,-6,37),Vector3(1,-5,18)],"detail":[Vector3(1,4,-15),Vector3(-5,3,-24)],"pan":[Vector3(0,30,45),Vector3(0,0,1)],"top":[Vector3(0,57,.01),Vector3.ZERO],"portal":[Vector3(0,4,-6),Vector3(0,5,-25)],"side":[Vector3(9,3,1),Vector3(24,4,-13)],"bird":[Vector3(-4,8,-14),Vector3(-7,8,-23)],"floor":[Vector3(1,10,11),Vector3(0,0,2)]}
	for k in views:
		cam.look_at_from_position(views[k][0],views[k][1])
		await snap(k)
	quit()
