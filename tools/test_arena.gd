extends SceneTree
var fails:=0
var visual:=false
func _initialize():
	call_deferred("run")
func check(ok,what):
	if not ok: fails+=1
	print("OK " if ok else "FAIL ",what)
func frames(n):
	for i in n: await physics_frame
func shot(i):
	if visual:
		await RenderingServer.frame_post_draw
		var image=root.get_texture().get_image()
		image.resize(960,540)
		image.save_png(OS.get_environment("TEMP")+"/rpg"+str(i)+".png")
func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
func run():
	visual=DisplayServer.get_name()!="headless"
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var arena=w.get_node("Arena")
	for ally in arena.allies:
		ally.set_physics_process(false)
		ally.position=Vector3(80,0,-80)
	var hero=arena.hero
	var s=hero.spells
	var e=arena.enemies[0]
	var dna=preload("res://skill_dna.gd")
	for enemy in arena.enemies:
		check(enemy.skills.size()==2 and enemy.skills[0].code!=enemy.skills[1].code,"Dupla "+str(enemy.number))
		if enemy!=e: enemy.set_physics_process(false)
	e.skills.assign([dna.decode(dna.HYBRID+19),dna.decode(dna.SOLO+25)])
	var codes=[e.skills[0].code,e.skills[1].code]
	print(e.skills[0].name," / ",e.skills[1].name)
	await frames(5)
	key(KEY_TAB)
	check(paused and s.bar.opened,"pausa")
	key(KEY_TAB)
	check(not paused and not s.bar.opened,"retomar")
	paused=false
	hero.set_process_input(false)
	hero.camera_rig.rotation.y=.32
	# Deixa o alvo resistir às duas magias antes do teste separado de derrota.
	hero.body.hp=1500
	hero.body.max_hp=1500
	arena.started=true
	await frames(45)
	check(e.position.distance_to(e.home)>1.,"perseguição")
	await shot(150)
	await frames(55)
	await shot(151)
	await frames(360)
	print("PV ",hero.body.hp," ataques ",e.casts)
	check(e.casts[0]>=1 and e.casts[1]>=1,"duas magias")
	check(hero.body.hp<hero.body.max_hp,"dano ao herói")
	check(not w.has_node("Core"),"centro sem núcleo")
	e.body.apply_status(dna.make_status("gelo",5),hero.position)
	var frozen=e.position
	await frames(22)
	check(e.position.distance_to(frozen)<.1 and e.cast_index<0,"congelado")
	await shot(152)
	e.body.take_damage(1000)
	await frames(245)
	check(arena.drops.is_empty() and s.loot.is_empty(),"sem magia durante a queda")
	await frames(24)
	check(arena.drops.size()==1 and s.loot[0].code in codes,"drop único")
	var code=s.loot[0].code
	hero.position=s.loot[0].position+Vector3(0,0,.7)
	await frames(3)
	await shot(153)
	check(s.loot.is_empty() and s.codes.back()==code and dna.decode(code).code==code,"coleta por DNA")
	hero.body.take_damage(9999)
	check(hero.body.hp==0 and hero.visible and hero.player.current_animation=="death/Dying","derrota")
	await frames(350)
	check(not hero.visible and hero.body.hp==0,"aguarda os seis segundos")
	await frames(15)
	check(hero.body.hp==hero.body.max_hp and hero.visible and hero.body.shield>0,"retorno")
	if not visual:
		check(arena.enemies.size()==3,"reposição do inimigo")
	print("Falhas ",fails)
	quit(fails)
