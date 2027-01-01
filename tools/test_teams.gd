extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:failures+=1
func frames(n):
	for i in n:await physics_frame
func check_models(arena):
	for enemy in arena.enemies:
		var ch=enemy.rig.get_node_or_null("Ch30")
		check(ch!=null and ch.visible and ch.skin.get_bind_count()==65 and ch.mesh.get_surface_count()==2,"Ch30 com pele e esqueleto")
		check(enemy.rig.find_children("*","MeshInstance3D",true,false).filter(func(m):return m.visible).size()==1,"sem modelo duplicado")
	for ally in arena.allies:
		check(not ally.rig.has_node("Ch30"),"aliado preservado")
	check(not arena.hero.spells.skeleton.has_node("Ch30"),"jogador preservado")

func run():
	var world=load("res://world.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	var a=world.get_node("Arena")
	var h=a.hero
	await frames(6)
	check(a.allies.size()==2 and a.enemies.size()==3,"3 contra 3")
	check_models(a)
	h.pad.toggle(h)
	check(h.pad.target in a.enemies,"R3 ignora aliados próximos")
	h.pad.toggle(h)
	# Usa o mesmo sorteio em cada execução para reproduzir a luta.
	a.rng.seed=735
	for bot in a.allies+a.enemies:
		bot.skills.clear()
		while bot.skills.size()<2:
			var g=a.DNA.decode(a.DNA.roll_code(a.rng,a.rng.randf()<.2))
			if bot.skills.is_empty() or bot.skills[0].base!=g.base:bot.skills.append(g)
		bot.body.hp=5000
		bot.body.max_hp=5000
		check(not bot.body.is_in_group(bot.target_group),"sem fogo amigo")
		check(get_nodes_in_group(bot.target_group).size()==3,"três alvos válidos")
	h.body.max_hp=5000
	h.body.hp=5000
	a.started=true
	await frames(5)
	var targets=[]
	for enemy in a.enemies:
		if enemy.opponent not in targets:targets.append(enemy.opponent)
	check(targets.size()==3,"oponentes distribuídos")
	await frames(900)
	for bot in a.allies+a.enemies:
		check(bot.casts[0]+bot.casts[1]>0,"IA conjurou")
	check(a.enemies.any(func(e):return e.body.hp<5000),"aliados acertaram inimigos")
	check(a.allies.any(func(e):return e.body.hp<5000),"inimigos acertaram aliados")
	check(not world.has_node("Core") and h.spells.unclaimed.is_empty(),"arena sem núcleo")
	var ally=a.allies[0]
	var foe=a.enemies[0]
	ally.body.hurt(10000)
	check(a.allies.size()==1 and a.drops.is_empty(),"aliado não deixa magia")
	foe.body.hurt(10000)
	check(not h.pad.has_target(),"morte sem lock mantém a mira livre")
	check(a.enemies.size()==2 and a.drops.is_empty(),"sem magia no instante da morte")
	h.body.hurt(10000)
	await frames(10)
	check(a.started and a.enemies[0].opponent==a.allies[0],"combate continua após derrota do jogador")
	for ap in [ally.anim,foe.anim,h.player]:
		check(ap.current_animation=="death/Dying" and ap.current_animation_length>4.3,"Mixamo Dying")
	check(h.collision_layer==0 and ally.collision_layer==0 and foe.collision_layer==0,"sem colisão após morte")
	await frames(270)
	check(a.drops.size()==1,"apenas inimigo deixa magia após a queda")
	check(not is_instance_valid(ally) and not is_instance_valid(foe) and not h.visible,"desaparecem após a queda")
	await frames(79)
	check(a.allies.size()==1 and a.enemies.size()==2 and not h.visible,"ninguém volta antes de 6 s")
	await frames(3)
	check(h.visible and h.body.hp==h.body.max_hp,"jogador volta aos 6 s")
	check(a.allies.size()==2 and a.enemies.size()==3,"reposição nos times")
	check_models(a)
	print("Falhas ",failures)
	quit(failures)
