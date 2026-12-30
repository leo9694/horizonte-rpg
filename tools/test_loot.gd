extends SceneTree

var fails:=0
func _initialize(): call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok: fails+=1
func steps(n):
	for i in n: await physics_frame
func run():
	var path="user://loot_test_"+str(Time.get_ticks_usec())+".cfg"
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var hero=w.get_node("Hero")
	var arena=w.get_node("Arena")
	var s=hero.spells
	s.save_path=path
	hero.set_process_input(false)
	await steps(10)
	check(not arena.started,"aguarda movimento")
	var foe=arena.enemies[0]
	var options=[foe.skills[0].code,foe.skills[1].code]
	hero.camera_rig.rotation.y=.34
	check(s.aim_point().distance_to(foe.body.global_position)<.05,"mira no Y Bot")
	foe.delay=5.
	# O teste verifica o drop em um alvo imobilizado. Esquiva é testada em test_ai.
	foe.body.apply_status({"element":"gelo","duration":3.,"intensity":12},hero.position)
	Input.action_press("spell_3")
	await steps(130)
	Input.action_release("spell_3")
	await steps(15)
	check(arena.drops.size()==1 and not is_instance_valid(foe),"abate com feixe 4x")
	if arena.drops.is_empty():
		quit(1)
		return
	var entry=s.loot[0]
	check(entry.code in options,"código do inimigo")
	s.loot.clear()
	s.load_book()
	check(s.loot.size()==1 and s.loot[0].code==entry.code,"drop salvo")
	arena.drops[0].node.queue_free()
	arena.drops.clear()
	arena.show_drop(s.loot[0])
	hero.position=s.loot[0].position+Vector3(0,0,2.2)
	await steps(39)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/rpg154.png")
	var event=InputEventKey.new()
	event.keycode=KEY_E
	event.pressed=true
	root.push_input(event,true)

	s.load_book()

	check(s.codes.back()==entry.code and s.codes.count(entry.code)==1 and s.loot.is_empty(),"coleta salva sem duplicação")
	check(s.unclaimed.size()==4,"recompensas do núcleo separadas")
	s.set_slot(0,entry.code)
	check(s.slots[0]==s.DNA.decode(entry.code),"atributos equipados")
	s.save_path=""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await steps(50)
	print("Falhas ",fails)
	quit(fails)



