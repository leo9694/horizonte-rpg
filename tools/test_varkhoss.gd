extends SceneTree
const D=preload("res://dungeon/boss/definition.gd")
var failures=0
func _initialize():call_deferred("run")
func check(ok,msg):
	print("OK " if ok else "FALHA ",msg)
	if not ok:failures+=1
func frames(n):
	for i in n:await physics_frame
func run():
	var variants={}
	for key in [1,2,44,79,317]:
		var map=preload("res://dungeon/layout.gd").new().build(key)
		var r=map.find_room(18)
		check(map.errors.is_empty() and r.type=="BossRoom" and r.diameter>=10.*D.height() and r.height>=3.*D.height() and 17 in r.neighbors and 32 in r.neighbors,"Covil %d"%key)
		for i in 3:
			var spell=D.gene(key,i)
			variants[spell.form]=true
			check(spell.code==D.gene(key,i).code and spell.base==[0,2,1][i],"DNA %d / %d"%[key,i])
	check(variants.size()>3,"Variação")
	change_scene_to_file("res://dungeon/vale.tscn")
	await scene_changed
	var world=current_scene
	var arena=world.get_node("Arena")
	var hero=world.hero
	var room=world.map.find_room(18)
	world.teleport(18)
	hero.position=room.pos+Vector3.BACK*42.
	await frames(18)
	var bot=arena.boss
	check(bot.state==bot.State.Rest and bot.rig.arms.size()==3 and bot.rig.legs.size()==2,"Trono e anatomia")
	var expected_hp=15*D.BASE.base_life(1,10)
	check(is_equal_approx(D.height(),D.BASE.stature()*5.) and bot.body.hp==expected_hp,"Escala e vida")
	hero.position=room.pos
	await frames(4)
	check(bot.state==bot.State.Intro and hero.body.shield>0 and bot.body.shield>0,"Introdução")
	var event=InputEventKey.new()
	event.keycode=KEY_ENTER
	event.pressed=true
	Input.parse_input_event(event)
	await frames(4)
	check(bot.chamber.active and bot.chamber.wards.collision_layer==1 and bot.state==bot.State.Battle,"Pular e bloquear")
	for gate in bot.chamber.wards.get_children():
		var p=gate.global_position
		var z=gate.global_basis.z
		check(not arena.clear_path(p-z,p+z),"Barreira física")
	bot.god=true
	hero.position=room.pos+Vector3.BACK*12.
	var max_speed=0.
	var longest=0.
	var windup=0
	for j in 395:
		await physics_frame
		max_speed=maxf(max_speed,bot.velocity.slide(Vector3.UP).length())
		var hand=bot.rig.arms[0]
		if hand.shots==0 and hand.busy():windup+=1
		if hand.shots==1:longest=maxf(longest,hero.position.distance_to(hand.last_origin))
	print("Fase inicial ",max_speed," m/s, disparo a ",longest," m, preparo ",windup," quadros")
	check(is_equal_approx(max_speed,14.4) and longest>24. and longest<=48. and windup>0 and windup<=33,"Velocidade e alcance")
	check(bot.position.distance_to(room.boss_spawn)>16. and bot.position.y<2.2,"Perseguição")
	hero.pad.lock_nearest(hero)
	check(hero.pad.target==bot,"Mira")
	var arms=bot.rig.arms
	var overlap=[0,0,0]
	var volleys=[0,0,0]
	var moving=false
	var origins=true
	var grounded=true
	for phase in 3:
		bot.body.hp=roundi(expected_hp*[1.,.66,.315][phase])
		var last=bot.position
		for j in 465:
			var prev=arms.map(func(arm):return arm.shots)
			await physics_frame
			if arms.all(func(arm):return arm.shots>prev[arm.index]):volleys[phase]+=1
			var busy=arms.filter(func(arm):return arm.busy()).size()
			overlap[phase]=maxi(overlap[phase],busy)
			if busy and last.distance_to(bot.position)>.01:moving=true
			last=bot.position
			for i in 3:
				var arm=arms[i]
				if arm.shots>prev[i] and arm.emitter.global_position.distance_to(arm.last_origin)>.001:origins=false
			if minf(bot.rig.legs[0].foot.global_position.y,bot.rig.legs[1].foot.global_position.y)>2.2:grounded=false
		check(bot.ai.phase==phase and bot.body.max_hp==expected_hp,"Fase %d"%(phase+1))
	print("Picos ",overlap," disparos ",arms.map(func(x):return x.shots))
	print("Salvas simultâneas ",volleys)
	check(volleys.min()>0,"Três disparos no mesmo quadro em cada fase")
	check(overlap==[3,3,3] and moving,"Canais e movimento")
	check(origins and arms.all(func(x):return x.shots>0),"Disparo das mãos")
	check(grounded,"Apoio dos pés")
	# Distância curta na terceira fase não garante aceleração máxima.
	bot.ai.preview="Chase"
	bot.ai.remaining=1.3
	await frames(68)
	var clips=preload("res://assets/animations.gd").combat
	for key in ["Idle","WalkForward","RunForward","Sprint","Fire","Ice","Direct2H01"]:
		check(bot.rig.motion.tracks.has(clips.get_animation(key)),"Clipe base "+key)
	var tactics=bot.ai.tactics
	var magic=hero.spells
	magic.aim_origin=hero.body.global_position
	magic.aim_mark=bot.body.global_position
	magic.danger_time=.5
	tactics.steer(bot,2,21.2)
	check(tactics.decision=="Esquivar" and tactics.cooldown>0.,"Reage a magia na sua trajetória")
	magic.danger_time=0.
	var test_ai=preload("res://dungeon/boss/tactics.gd").new()
	var runner={"velocity":Vector3.RIGHT*8.,"body":{"evading":true}}
	test_ai.observe(runner,.25)
	runner.body.evading=false
	runner.velocity=Vector3.LEFT*8.
	test_ai.observe(runner,.016)
	check(test_ai.opening>0. and test_ai.reversal>0. and test_ai.observed.x<0.,"Fim da esquiva e inversão de direção")
	bot.body.take_damage(1)
	await frames(4)
	check(bot.rig.motion.tracks.has(clips.get_animation("Hit")),"Reação ao golpe")
	bot.god=false
	hero.body.shield=0.
	hero.body.hurt(hero.body.hp)
	await frames(6)
	check(not is_instance_valid(bot) and hero.encounter_zoom==0.,"Limpeza na derrota")
	await frames(370)
	check(hero.body.hp==hero.body.max_hp,"Retorno do jogador")
	world.teleport(18)
	await frames(322)
	bot=arena.boss
	check(bot.body.hp==expected_hp and bot.rig.arms.all(func(x):return x.shots==0 and x.cooldown==0.),"Reinício")
	bot.position=room.pos+Vector3.BACK*9.
	bot.ai.force=true
	await frames(107)
	bot.body.take_damage(bot.body.max_hp)
	await frames(4)
	check(arena.boss_defeated and not bot.chamber.active and not is_instance_valid(bot.ai.attacks),"Morte e remoção dos ataques")
	await frames(255)
	check(arena.rewarded and arena.drops.size()==1 and not is_instance_valid(bot),"Recompensa")
	world.teleport(18)
	await frames(30)
	check(not is_instance_valid(arena.boss) and arena.drops.size()==1,"Sem duplicação")
	world.regenerate(44)
	await frames(6)
	check(not arena.rewarded and not arena.boss_defeated,"Nova expedição")
	world.teleport(18)
	await frames(326)
	bot=arena.boss
	hero.position=bot.position+Vector3.BACK*15.
	var panel=world.debug.get_children().filter(func(x):return x is PanelContainer)[0]
	panel.equip(4,0)
	panel.equip(1,1)
	panel.equip(8,2)
	panel.wire()
	panel.phase(2)
	bot.ai.force=true
	var hp=hero.body.hp
	await frames(178)
	check(bot.rig.arms.all(func(x):return x.shots>0) and hero.body.hp<hp,"Seed 44, troca de mãos e dano real")
	panel.wire()
	var hit=preload("res://variant_fx.gd").new()
	world.add_child(hit)
	var life=bot.body.hp
	hit.fire(D.gene(1,1),hero.position,hero.body.global_position,bot.global_position+Vector3.UP*1.6,1)
	check(bot.body.hp<life,"Feixe do jogador contra a parte inferior do chefe")
	print("Falhas ",failures)
	quit(failures)
