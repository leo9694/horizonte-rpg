extends SceneTree
const DNA=preload("res://skill_dna.gd")
var failures=0
var capture=AudioEffectCapture.new()
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:
		print("FAIL ",label)
		failures+=1

func start(bot,target,pos,g):
	bot.position=pos
	bot.reset_physics_interpolation()
	bot.skills[0]=g
	bot.next_slot=0
	bot.opponent=target
	bot.selected_range=Vector2(0,32)
	bot._begin_cast()

func projectile(school):
	var code=DNA.SOLO
	while DNA.decode(code).base!=school:code+=1
	return DNA.decode(code)

func measure(bot,target,pos):
	await create_timer(.16).timeout
	capture.clear_buffer()
	start(bot,target,pos,projectile(0))
	bot.planned_tier=0
	for i in 27:
		await physics_frame
		bot._animate_cast(1./60.,pos.length())
	var energy=Vector2.ZERO
	for frame in capture.get_buffer(capture.get_frames_available()):energy+=frame*frame
	print(pos," ",energy)
	bot._cancel()
	return energy

func run():
	capture.buffer_length=1.
	AudioServer.add_bus_effect(0,capture)
	for path in ["res://arena_match.tscn","res://heron_match.tscn"]:
		change_scene_to_file(path)
		await scene_changed
		var arena=current_scene.get_node("Arena")
		var h=arena.hero
		var enemy=arena.enemies[0]
		var ally=arena.allies[0]
		for actor in arena.enemies+arena.allies+[h]:actor.set_physics_process(false)
		h.position=Vector3.ZERO
		h.camera_rig.rotation=Vector3.ZERO
		h.reset_physics_interpolation()
		var left=await measure(enemy,h,Vector3.LEFT*6)
		var right=await measure(ally,enemy,Vector3.RIGHT*6)
		var far=await measure(enemy,h,Vector3.LEFT*18)
		var indirect=await measure(enemy,ally,Vector3.LEFT*6)
		check(left.x>left.y*2. and right.y>right.x*2.,"esquerda e direita")
		check(left.x>indirect.x and left.x>right.y,"prioridade ao ataque direto")
		check(far.x>0. and far.x<left.x*.45,"distância")
		h.camera_rig.rotation.y=PI
		var turned=await measure(enemy,h,Vector3.LEFT*6)
		check(turned.y>turned.x*2.,"giro da câmera")
		var rng=RandomNumberGenerator.new()
		rng.seed=127
		var seen={}
		for i in 300:
			var g=DNA.decode(DNA.roll_drop(rng))
			if seen.has(g.base):continue
			start(enemy,h,Vector3.FORWARD*6,g)
			enemy.planned_tier=0
			var voice=enemy.charge_audio
			seen[g.base]=voice.stream.resource_path
			check(voice.playing and voice.bus==enemy.movement_audio.REAR_BUS,"aviso traseiro")
			var pitch=voice.pitch_scale
			var level=voice.volume_db
			enemy._animate_cast(.48,6.)
			check(voice.pitch_scale>pitch and voice.volume_db>level,"crescimento")
			enemy._cancel()
			check(not voice.playing,"cancelamento")
		check(seen.size()==7,"sete classes")
		for bot in arena.enemies+arena.allies:
			start(bot,enemy if bot.allied else h,bot.position,projectile(1))
		var key=InputEventKey.new()
		key.keycode=KEY_F7
		key.pressed=true
		arena.sounds._input(key)
		for bot in arena.enemies+arena.allies:check(not bot.charge_audio.playing,"F7")
		arena.sounds._input(key)
		for bot in arena.enemies+arena.allies:
			bot._animate_cast(.05,5.)
			check(bot.charge_audio.playing,"retomada")
			if bot!=enemy:bot._cancel()
		enemy.planned_tier=0
		for i in 55:
			enemy._animate_cast(1./60.,6.)
			if enemy.released:break
		check(enemy.released and not enemy.charge_audio.playing,"soltura")
		await create_timer(1.65).timeout
	AudioServer.remove_bus_effect(0,0)
	print("Falhas ",failures)
	quit(failures)
