extends SceneTree
const DNA=preload("res://skill_dna.gd")
const FX=preload("res://rites.gd")
func _initialize():call_deferred("run")
func run():
	var visual=DisplayServer.get_name()!="headless"
	if visual:
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(960,540)
	change_scene_to_file("res://arena_match.tscn")
	await scene_changed
	for i in 4:await physics_frame
	var a=current_scene.get_node("Arena")
	var h=a.hero
	var e=a.enemies[0]
	for actor in a.enemies+a.allies+[h]:
		actor.set_physics_process(false)
		actor.position=Vector3(30,0,-30)
	h.position=Vector3(0,0,28)
	e.position=h.position+Vector3.FORWARD*4.
	h.spells.bar.hide()
	var cam=Camera3D.new()
	current_scene.add_child(cam)
	cam.fov=53.
	cam.make_current()
	cam.global_position=h.position+Vector3(6.6,2.55,1.5)
	cam.look_at(h.position+Vector3(0,1.,-2.4))
	for shape in range(4,8):
		cam.global_position=h.position+(Vector3(9.5,4.6,1.2) if shape==5 else Vector3(5.8,2.4,1.1))
		cam.look_at(h.position+Vector3(0,1.,-2.6))
		var code=DNA.RITE_DNA
		var g=DNA.decode(code)
		while g.shape!=shape or g.pulses!=1:
			code+=1
			g=DNA.decode(code)
		e.body.hp=240
		e.body.clear_effects()
		FX.cast(h,g,h.body.global_position,e.body.global_position,1,"magic_targets",e.body)
		for i in [7,14,35,15][shape-4]:await physics_frame
		if visual:
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://../.engine/ashen%d.png"%shape)
		for i in 96:await physics_frame
	print("OK quatro formas de Escuridão")
	quit()
