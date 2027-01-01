extends SceneTree

class Dummy extends Node3D:
	var hits := 0
	var total := 0
	func take_damage(amount):
		hits += 1
		total += amount

var failures := 0
func verify(ok,info):
	if not ok:
		failures+=1
		print("FAIL ",info)

func frames(count):
	for i in count: await physics_frame

func _initialize():
	call_deferred("run")

func run():
	var world=load("res://world.tscn").instantiate()
	world.get_node("Arena").free()
	world.get_node("Hero/Spells").reduced_effects=OS.get_cmdline_user_args().has("--light")
	# Cenário isolado para medir as magias originais sem os drops do núcleo.
	world.get_node("Hero").position=Vector3.ZERO
	root.add_child(world)
	current_scene=world
	var hero=world.get_node("Hero")
	# Isole a mira do mouse físico durante o teste de dano.
	hero.set_process_input(false)
	hero.wants_mouse=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var s=hero.spells
	# O grimório sorteia as iniciais. Este teste usa as cinco originais.
	for i in 5:
		if i not in s.codes:s.codes.append(i)
		s.set_slot(i,i)
	var target=Dummy.new()
	world.add_child(target)
	target.add_to_group("magic_targets")
	await frames(6)
	for state in [true,false]:
		Input.action_press("sprint")
		await frames(2)
		Input.action_release("sprint")
		await frames(6)
		verify(hero.sprinting==state,"Shift "+str(state))
	var visual=DisplayServer.get_name()!="headless"
	for id in 5:
		target.position=Vector3(0,1.15,-4 if id==4 else -8)
		for level in range(5):
			if visual and (level!=4 or id!=0): continue
			var key="spell_"+str(id+1)
			var count=1<<level
			target.hits=0
			target.total=0
			s.remaining.fill(0.0)
			Input.action_press(key)
			if visual:
				await frames(214)
				await RenderingServer.frame_post_draw
				var pic=root.get_texture().get_image()
				pic.resize(960,540)
				pic.save_png(OS.get_environment("TEMP")+"/rpg99.png")
				await frames(29)
			else:
				await frames(3+level*60)
			verify(s.power==count,[id,level,s.charge,s.power])
			verify(s.released==(level==4),["auto",id,level])
			if level==4: await frames(15)
			Input.action_release(key)
			await frames(200)
			verify(target.hits==(1 if id==2 else count),["hits",id,level,target.hits])
			verify(target.total==[35,40,60,75,50][id]*count,["damage",id,level,target.total])
			verify(not s.casting and s.charges.is_empty() and s.aura==null,"cleanup")
			verify(world.get_node("Hero/Spells").get_child_count()==1,"aura")
			print(id+1," x",count," hits ",target.hits," damage ",target.total)
	print("Falhas ",failures)
	quit(failures)
