extends SceneTree

var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:failures+=1
func frames(count):
	for i in count:await physics_frame

func key(code,down):
	var event=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run():
	for path in ["res://arena_match.tscn","res://heron_match.tscn"]:
		change_scene_to_file(path)
		await scene_changed
		var h=current_scene.get_node("Hero")
		var arena=current_scene.get_node("Arena")
		for bot in arena.allies+arena.enemies:bot.set_physics_process(false)
		await frames(8)
		Input.action_press("flight_toggle")
		await frames(2)
		Input.action_release("flight_toggle")
		await frames(30)
		check(h.flight.flying and h.position.y>.7 and not paused,"decolagem em combate")
		key(KEY_SPACE,true)
		await frames(23)
		key(KEY_SPACE,false)
		await frames(20)
		h.camera_rig.rotation.x=0.
		var y=h.position.y
		var bot=arena.enemies[0]
		bot.opponent=h
		bot.rethink=3.
		bot.delay=3.
		bot.set_physics_process(true)
		Input.action_press("forward")
		await frames(32)
		check(y>3. and absf(h.position.y-y)<.01 and h.stamina==100. and h.flight.lean==0.,"planar grátis")
		check(bot.flight.flying and bot.position.y>.5,"perseguição aérea")
		bot.set_physics_process(false)
		Input.action_press("sprint")
		await frames(32)
		check(h.stamina<91. and h.stamina>87. and h.flight.trails.visible and h.flight.lean>.5,"aceleração e custo")
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://../.engine/combat-boost.png")
		h.stamina=1.
		await frames(15)
		check(h.flight.flying and not h.flight.boosting and h.flight.exhausted and h.stamina<9. and not h.flight.trails.visible,"exaustão sem queda")
		Input.action_release("sprint")
		Input.action_release("forward")
		await frames(35)
		check(h.stamina>15. and not h.flight.exhausted,"recuperação")
		Input.action_press("flight_down")
		await frames(64)
		Input.action_release("flight_down")
		check(not h.flight.flying and h.is_on_floor(),"pouso")
		Input.action_press("flight_toggle")
		await frames(2)
		Input.action_release("flight_toggle")
		await frames(25)
		var before_hover=h.stamina
		Input.action_press("sprint")
		await frames(10)
		check(h.flight.flying and not h.flight.boosting and h.stamina>before_hover,"pairar com Shift sem custo")
		Input.action_release("sprint")
		Input.action_press("spell_1")
		await frames(5)
		check(h.spells.casting and h.flight.flying,"magia durante o voo")
		Input.action_release("spell_1")
		Input.action_press("flight_toggle")
		await frames(2)
		Input.action_release("flight_toggle")
		check(not h.flight.flying,"encerrar voo manualmente")
		await frames(45)
		key(KEY_E,true)
		await frames(180)
		key(KEY_E,false)
		await frames(24)
		var altitude=h.position.y
		print(path," altitude ",altitude)
		check(h.flight.flying and altitude>23. and h.stamina==100.,"E decola e sobe sem custo")
		await frames(35)
		check(absf(h.position.y-altitude)<.01,"mantém altitude")
		h.camera_rig.rotation.x=1.2
		key(KEY_W,true)
		await frames(60)
		key(KEY_W,false)
		await frames(24)
		check(h.position.y>altitude+6.,"W acompanha câmera para cima")
		key(KEY_Q,true)
		await frames(60)
		key(KEY_Q,false)
		await frames(24)
		check(h.position.y<altitude and h.flight.flying,"Q desce")
		key(KEY_G,true)
		await frames(2)
		key(KEY_G,false)
		check(not h.flight.flying,"G desliga sustentação")
	print("Falhas ",failures)
	# O mixer de áudio roda em tempo real mesmo com a simulação acelerada.
	for v in current_scene.find_children("*","AudioStreamPlayer",true,false)+current_scene.find_children("*","AudioStreamPlayer3D",true,false):
		v.stop()
	OS.delay_msec(150)
	quit(failures)
