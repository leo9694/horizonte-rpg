extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(value,label):
	print("OK " if value else "FAIL ",label)
	if not value:failures+=1
func press(k):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.keycode=k
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
func press_button(flight):
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var center=flight.switch.get_global_rect().get_center()
	var mouse=InputEventMouseMotion.new()
	mouse.position=center
	root.push_input(mouse,true)
	for down in [true,false]:
		var event=InputEventMouseButton.new()
		event.position=center
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		root.push_input(event,true)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func shot(label):
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../.engine/"+label+".png")

func run():
	var visual=DisplayServer.get_name()!="headless"
	if visual:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../.engine"))
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(1104,621)
	for path in ["res://arena_match.tscn","res://heron_match.tscn"]:
		print(path)
		change_scene_to_file(path)
		await scene_changed
		for i in 80:await physics_frame
		var hero=current_scene.get_node("Hero")
		var arena=current_scene.get_node("Arena")
		var flight=current_scene.get_node("Flight")
		var saved=hero.transform
		var rig=hero.camera_rig.transform
		var cam=hero.camera.transform
		var bots=arena.enemies+arena.allies
		var old=bots.map(func(b):return [b.position,b.charge,b.body.hp,b.anim.current_animation_position])
		var hp=hero.body.hp
		var stamina=hero.stamina
		press(KEY_F4)
		check(paused and Engine.time_scale==0. and flight.active,"F4 congela")
		Input.action_press("right")
		var deadline=Time.get_ticks_msec()+500
		while hero.position.x<=saved.origin.x and Time.get_ticks_msec()<deadline:await process_frame
		Input.action_release("right")
		check(hero.position.x>saved.origin.x,"WASD move o herói com tempo parado")
		flight.set_process(false)
		for i in 30:flight.advance(Vector3.ZERO,1./60.,false)
		check(flight.grounded and absf(hero.position.y)<.02,"colisão com o piso")
		for i in 86:flight.advance(Vector3.UP,1./60.,false)
		check(hero.position.y>8. and flight.flying,"decolagem")
		var time=flight.pose.animator.current_animation_position
		for i in 15:flight.advance(Vector3.ZERO,1./60.,false)
		check(time!=flight.pose.animator.current_animation_position,"pose animada")
		if visual and arena.circular:await shot("hover")
		press(KEY_C)
		var frozen=hero.transform
		var frame=flight.pose.animator.current_animation_position
		for i in 60:flight.advance(Vector3.DOWN,1./60.,true)
		check(flight.drone.current and flight.drone.global_position.y<0. and hero.transform==frozen,"câmera atravessa o chão e herói permanece parado")
		check(frame==flight.pose.animator.current_animation_position,"animação congelada na câmera livre")
		press_button(flight)
		await process_frame
		check(hero.camera.current and not flight.free_camera,"botão volta ao personagem")
		press(KEY_G)
		for i in 150:flight.advance(Vector3.ZERO,1./60.,false)
		check(flight.grounded and absf(hero.position.y)<.02,"gravidade e pouso")
		if arena.circular:
			hero.position=Vector3(0,0,19.)
			for i in 75:flight.advance(Vector3.BACK,1./60.,true)
			check(hero.position.z<23.2 and hero.position.z>21.,"mureta bloqueia o personagem")
		hero.position=Vector3(0,0,12.)
		for i in 112:flight.advance(Vector3.UP,1./60.,false)
		for i in 70:flight.advance(Vector3.BACK,1./60.,true)
		flight.aim(Vector2(0,.20))
		for i in 68:flight.advance(Vector3.FORWARD,1./60.,true)
		check(hero.position.y>10. and hero.position.z>22.,"voo acima da borda")
		if visual and arena.circular:await shot("glide")
		for i in 33:flight.advance(Vector3.FORWARD,1./60.,true)
		check(flight.pose.lean>.7 and flight.pose.trails.visible,"inclinação e rastros com Shift")
		if visual and arena.circular:await shot("boost")
		for i in 60:flight.advance(Vector3.FORWARD,1./60.,false)
		check(absf(flight.pose.lean)<.001 and not flight.pose.trails.visible,"levitação em movimento sem Shift")
		if visual and arena.circular:await shot("levitate")
		check(old==bots.map(func(b):return [b.position,b.charge,b.body.hp,b.anim.current_animation_position]),"cinco personagens imóveis")
		check(hero.body.hp==hp and hero.stamina==stamina,"vida e energia congeladas")
		if visual and arena.circular:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://../.engine/voo.png")
		press(KEY_H)
		check(not flight.visible and flight.active,"oculta ajuda")
		press(KEY_F8)
		check(flight.active and paused,"sem conflito com inspeção")
		press(KEY_F4)
		check(not paused and not flight.active and Engine.time_scale==1.,"F4 retoma")
		check(hero.transform.is_equal_approx(saved) and hero.camera_rig.transform.is_equal_approx(rig) and hero.camera.transform.is_equal_approx(cam),"retorno exato")
		for i in 15:await physics_frame
		check(old!=bots.map(func(b):return [b.position,b.charge,b.body.hp,b.anim.current_animation_position]),"partida prossegue")
		press(KEY_F4)
		press(KEY_ESCAPE)
		check(not paused and not flight.active,"Esc retoma")
	print("Falhas ",failures)
	quit(failures)
