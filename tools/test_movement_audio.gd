extends SceneTree
var events=[]
var fails=0
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:
		print("FAIL ",label," ",events)
		fails+=1
func frames(n):
	for i in n:await physics_frame
func observe(voice):
	events.append(voice.stream.resource_path.get_file().get_basename().trim_prefix("mov_"))
func run():
	for path in ["res://arena_match.tscn","res://heron_match.tscn"]:
		change_scene_to_file(path)
		await scene_changed
		var arena=current_scene.get_node("Arena")
		var h=arena.hero
		for bot in arena.allies+arena.enemies:
			bot.set_physics_process(false)
			bot.position=Vector3(15,0,0)
		var f=h.movement_audio
		f.child_entered_tree.connect(observe)
		await frames(12)
		events.clear()
		await frames(24)
		check(events.is_empty(),"repouso")
		for sprint in [false,true]:
			h.sprinting=sprint
			Input.action_press("forward")
			await frames(86)
			Input.action_release("forward")
			var prefix="corrida" if sprint else "passo"
			var steps=events.filter(func(e):return e.begins_with(prefix))
			check(steps.size()>=3 and steps.size()<=8,prefix)
			for i in range(1,steps.size()):check(steps[i]!=steps[i-1],"alternância")
			print(path," ",steps)
			await frames(12)
			events.clear()
		h.sprinting=false
		Input.action_press("jump")
		await frames(3)
		Input.action_release("jump")
		await frames(20)
		check(events==["pulo"],"sem passos no ar")
		await frames(36)
		check(events==["pulo","pouso"],"pouso único")
		events.clear()
		h.pad.target=arena.enemies[0]
		h.pad.target.position=h.position+Vector3.FORWARD*5.
		Input.action_press("right")
		await frames(65)
		Input.action_release("right")
		check(events.size()>=2 and events.size()<=6,"passos com mira")
		await frames(15)
		events.clear()
		for dir in [Vector2.RIGHT,Vector2.DOWN]:
			h.pad.press_b(true)
			h.pad.roll_axis=dir
			h.pad.press_b(false)
			await frames(30)
		check(events==["rolamento","rolamento"],"esquivas")
		events.clear()
		var key=InputEventKey.new()
		key.keycode=KEY_F7
		key.pressed=true
		arena.sounds._input(key)
		Input.action_press("forward")
		await frames(40)
		Input.action_release("forward")
		check(events.is_empty(),"F7")
		arena.sounds._input(key)
		f.silence()
		OS.delay_msec(120)
	print("Falhas ",fails)
	quit(fails)
