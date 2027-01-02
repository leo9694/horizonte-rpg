extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:failures+=1

func run():
	change_scene_to_file("res://dungeon/vale.tscn")
	await scene_changed
	var arena=current_scene.get_node("Arena")
	arena.set_physics_process(false)
	var hero=arena.hero
	hero.set_physics_process(false)
	hero.position=Vector3(0,25,2)
	hero.body.hp=5000
	hero.body.shield=0.
	for k in 10:
		var bot=load("res://dungeon/sentinel.tscn").instantiate()
		bot.arena=arena
		bot.position=Vector3(0,25,.55)
		bot.configure({"kind":k,"seed":1045+k,"slot":0,"hp":-1},current_scene.map.find_room(0))
		arena.add_child(bot)
		bot.set_physics_process(false)
		bot.opponent=hero
		bot.chasing=true
		bot.delay=0.
		await physics_frame
		if bot.skills.is_empty():
			var life=hero.body.hp
			bot._position_for_cast(Vector3.BACK,1.45,.01)
			check(bot.pose.clip!=null and bot.swing>0.,"preparo "+bot.TITLES[k])
			bot._position_for_cast(Vector3.BACK,1.45,bot.contact-.03)
			await process_frame
			await process_frame
			check(hero.body.hp==life and bot.casts[0]==0,"sem dano adiantado")
			bot._position_for_cast(Vector3.BACK,1.45,.05)
			await process_frame
			await process_frame
			check(bot.casts[0]==1 and bot.weapon_pose.phase>=1.,"contato")
			if bot.ranged:
				check(not bot.weapon_pose.ammo.visible,"disparo sem flecha duplicada")
				for j in 12:await physics_frame
			check(hero.body.hp<life,"acerto "+bot.TITLES[k])
			bot._position_for_cast(Vector3.BACK,1.45,bot.duration)
			check(bot.swing==0. and not bot.pose.clip and bot.casts[0]==1,"fim sem segundo acerto")
			bot._begin_strike()
			if k==3:check(bot.weapon_pose.lead==1,"alternância")
			bot._end_strike()
			check(not bot.pose.clip and bot.weapon_pose.phase==0.,"interrompe")
		else:
			bot._begin_cast()
			check(bot.pose.gesture==bot.CASTS[k] and bot.pose.clip!=null,"cajado "+bot.TITLES[k])
			bot._cancel()
		bot.queue_free()
		await physics_frame
	print("Falhas ",failures)
	quit(failures)
