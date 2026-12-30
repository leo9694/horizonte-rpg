extends SceneTree
var fails:=0
func _initialize():
	call_deferred("run")

func check(test,label):
	print("OK " if test else "FAIL ",label)
	if not test: fails+=1

func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func click(at):
	var e=InputEventMouseButton.new()
	e.position=at
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func shot(index):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/rpg"+str(index)+".png")

func run():
	var w=load("res://world.tscn").instantiate()
	w.get_node("Arena").free()
	root.add_child(w)
	current_scene=w
	var s=w.get_node("Hero/Spells")
	var c=w.get_node("Core")
	var bar=s.bar
	c.rng.seed=542
	for i in 10: await physics_frame
	check(s.save_path=="" and s.equipped==s.DNA.ORIGINALS,"originais")
	check(s.aim_point().distance_to(c.global_position)<.1,"mira no centro")
	c.take_damage(49)
	check(c.pending.size()==0 and c.progress==49,"49")
	c.take_damage(1)
	check(c.pending.size()==1 and c.progress==0,"50")
	c.take_damage(120)
	check(c.pending.size()==3 and c.progress==20,"120")
	for i in 25: await physics_frame
	await shot(120)
	key(KEY_E)
	check(s.codes.size()==9 and c.pending.size()==0,"coleta E")
	key(KEY_ESCAPE)
	click(Vector2(370,668))
	check(bar.opened and bar.selected==0,"descrição por clique")
	await shot(121)
	check(bar.page==1,"segunda página")
	click(bar.origin()+Vector2(45,449))
	click(bar.origin()+Vector2(143,83))
	var chosen=bar.selected
	var g=s.DNA.decode(chosen)
	check(chosen==s.codes.back() and (g.has("form") or g.extra!=g.base),"DNA válido")
	await shot(122)
	click(bar.origin()+Vector2(380,433))
	check(s.equipped[0]==chosen,"equipar")
	key(KEY_TAB)
	check(not bar.opened,"voltar")
	s.save_path="user://temp_test_"+str(Time.get_ticks_usec())+".cfg"
	c.take_damage(50)
	s.save_book()
	s.codes.assign([0,1,2,3,4])
	s.unclaimed.clear()
	s.equipped.assign([0,1,2,3,4])
	s.load_book()
	check(s.equipped[0]==chosen and s.codes.size()==9 and s.unclaimed.size()==1 and s.saved_progress==20,"save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s.save_path))
	s.save_path=""
	w.get_node("Hero").position.z=3.8
	var before=c.progress+50*c.pending.size()
	Input.action_press("spell_1")
	for i in 4: await physics_frame
	Input.action_release("spell_1")
	for i in 110: await physics_frame
	print(g)
	check(c.progress+c.pending.size()*50-before>=g.damage,"dano principal")
	s.remaining.fill(0.)
	Input.action_press("spell_1")
	for i in roundi(g.channel*60)+3: await physics_frame
	check(s.released and s.power==16 and s.remaining[0]>0,"canalização individual")
	Input.action_release("spell_1")
	# Aguarda o último impacto da rajada e todos os pulsos da zona persistente.
	for i in 360: await physics_frame
	check(c.pending.size()>1,"drops após rajada")
	if DisplayServer.get_name()=="headless":
		var pairs={}
		for code in range(5,2000):
			var skill=s.DNA.decode(code)
			var pair=skill.base*5+skill.extra
			if pairs.has(pair): continue
			pairs[pair]=true
			s.codes.append(code)
			s.set_slot(2,code)
			s.remaining.fill(0.)
			var start=c.progress+c.pending.size()*50
			Input.action_press("spell_3")
			for f in 4: await physics_frame
			Input.action_release("spell_3")
			for f in 126: await physics_frame
			var delta=c.progress+c.pending.size()*50-start
			check(delta==skill.damage+skill.bonus,[skill.name,delta,skill.damage+skill.bonus])
			if pairs.size()==20:break
		check(pairs.size()==20,"20 fusões antigas")
	for f in 220: await physics_frame
	print("Falhas ",fails)
	quit(fails)




