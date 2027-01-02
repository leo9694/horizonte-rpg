extends SceneTree
const DNA=preload("res://skill_dna.gd")
const POSE=preload("res://cast_pose.gd")
func _initialize():call_deferred("run")
func frames(n):
	for i in n:await physics_frame
func run():
	var visual=DisplayServer.get_name()!="headless"
	if visual:
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(800,450)
	change_scene_to_file("res://arena_match.tscn")
	await scene_changed
	var arena=current_scene.get_node("Arena")
	var h=arena.hero
	var s=h.spells
	for actor in arena.enemies+arena.allies:
		actor.set_physics_process(false)
		actor.position=Vector3(32,0,32)
	var foe=arena.enemies[0]
	foe.position=h.position+Vector3.FORWARD*8.
	h.pad.target=foe
	var rng=RandomNumberGenerator.new()
	rng.seed=6474
	var samples={}
	var schools={}
	for i in 3000:
		var g=DNA.decode(DNA.roll_drop(rng))
		var gesture=POSE.select_gesture(g)
		assert(gesture==POSE.select_gesture(DNA.decode(g.code)))
		if not samples.has(gesture):samples[gesture]=g
		if not schools.has(g.base):schools[g.base]={}
		schools[g.base][gesture]=true
	assert(samples.size()==POSE.CONTACT.size() and schools.size()==7)
	for school in schools:assert(schools[school].size()>1)
	print("Gestos por escola ",schools)
	await frames(5)
	if visual:
		var cam=Camera3D.new()
		current_scene.add_child(cam)
		cam.make_current()
		cam.global_position=h.position+Vector3(2.3,1.44,-1.45)
		cam.look_at(h.position+Vector3(0,1.13,-.21))
		cam.fov=51.
		s.bar.hide()
	for key in samples:
		var g=samples[key]
		if g.code not in s.codes:s.codes.append(g.code)
		s.set_slot(0,g.code)
		s.remaining[0]=0.
		var bot=foe if samples.keys().find(key)%2==0 else arena.allies[0]
		bot.skills[0]=g
		bot.next_slot=0
		bot.opponent=h if bot==foe else foe
		bot._begin_cast()
		Input.action_press("spell_1")
		await frames(3)
		assert(s.casting and s.pose.gesture==key and bot.pose.gesture==key)
		assert(s.pose.tracks.size()>30 and bot.pose.tracks.size()>30)
		assert(s.charges.size()==(2 if s.pose.two_hands else 1))
		assert(is_instance_valid(bot.second_orb)==s.pose.two_hands)
		bot._cancel()
		await frames(42)
		var sample=s.pose.sample_time()
		await frames(10)
		assert(not s.released and absf(sample-s.pose.sample_time())>.00001)
		Input.action_release("spell_1")
		while not s.released:await physics_frame
		assert(absf(s.pose.sample_time()-POSE.CONTACT[key])<.05)
		if visual and key in ["Surge","Ritual","Channel","Hex"]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://../.engine/dna_cast_"+key+".png")
		s.interrupt()
		assert(not s.casting and s.pose.clip==null and s.charges.is_empty())
		foe.body.hp=240
		await frames(8)
	print("OK ",samples.size()," gestos, 7 escolas, jogador, aliados, inimigos, carga e soltura")
	# O mixer de áudio roda em tempo real mesmo com a simulação acelerada.
	for v in current_scene.find_children("*","AudioStreamPlayer",true,false)+current_scene.find_children("*","AudioStreamPlayer3D",true,false):
		v.stop()
	OS.delay_msec(150)
	quit()
