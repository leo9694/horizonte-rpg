extends SceneTree
var failures=0
var capture=AudioEffectCapture.new()
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:
		failures+=1
		print("FAIL ",label)
func sample(bot,pos):
	bot.position=pos
	bot.reset_physics_interpolation()
	await create_timer(.10).timeout
	capture.clear_buffer()
	bot.movement_audio.rng.seed=13
	bot.movement_audio.previous.clear()
	bot.movement_audio.action("rolamento")
	await create_timer(.63).timeout
	var frames=capture.get_buffer(capture.get_frames_available())
	var energy=Vector2.ZERO
	for frame in frames:energy+=frame*frame
	print(pos," ",energy)
	return energy
func run():
	capture.buffer_length=1.2
	AudioServer.add_bus_effect(0,capture)
	for path in ["res://arena_match.tscn","res://heron_match.tscn"]:
		change_scene_to_file(path)
		await scene_changed
		var a=current_scene.get_node("Arena")
		var h=a.hero
		var enemy=a.enemies[0]
		var ally=a.allies[0]
		var ear=h.get_node("Orbit/Listener")
		check(ear.is_current(),"ouvinte")
		# Força os cinco a voltar para suas posições sem depender da skill sorteada.
		a.started=false
		for bot in a.allies+a.enemies:
			bot.delay=60.
			bot.position+=Vector3.RIGHT*3.
		await create_timer(.85).timeout
		for bot in a.allies+a.enemies:
			check(not bot.movement_audio.previous.is_empty(),"passos "+bot.name)
			bot.set_physics_process(false)
			bot.movement_audio.silence()
		h.set_physics_process(false)
		h.position=Vector3.ZERO
		h.camera_rig.rotation=Vector3.ZERO
		h.reset_physics_interpolation()
		await create_timer(.45).timeout
		var left=await sample(enemy,Vector3.LEFT*4)
		var right=await sample(ally,Vector3.RIGHT*4)
		var far=await sample(enemy,Vector3.LEFT*18)
		var close=await sample(enemy,Vector3.LEFT)
		check(close.length()<left.length()*2.5,"volume de perto")
		check(left.x>left.y*2. and right.y>right.x*2.,"estéreo")
		check(far.x>0. and far.x<left.x*.3,"distância")
		h.camera_rig.rotation.y=PI
		var turned=await sample(enemy,Vector3.LEFT*4)
		check(turned.y>turned.x*2.,"giro da câmera")
		enemy.position=Vector3.FORWARD*3
		enemy.movement_audio.action("passo")
		check(enemy.movement_audio.get_child(-1).bus==enemy.movement_audio.REAR_BUS,"retaguarda")
		var key=InputEventKey.new()
		key.keycode=KEY_F7
		key.pressed=true
		a.sounds._input(key)
		await process_frame
		await process_frame
		check(enemy.movement_audio.get_child_count()==0,"F7")
		a.sounds._input(key)
		await create_timer(.2).timeout
	AudioServer.remove_bus_effect(0,0)
	print("Falhas ",failures)
	quit(failures)
