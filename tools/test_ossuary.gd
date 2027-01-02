extends SceneTree
var fails=0
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func _initialize():call_deferred("run")
func frames(n):
	for i in n:await physics_frame
func run():
	change_scene_to_file("res://dungeon/vale.tscn")
	await scene_changed
	var w=current_scene
	var a=w.get_node("Arena")
	var h=w.hero
	var unique={}
	var roles={}
	var count=0
	for entry in a.roster:
		for data in entry.pack:
			unique[data.seed]=1
			roles[data.kind]=1
			count+=1
	print(count," caveiras em ",a.roster.size()," salas")
	check(unique.size()==count and count>=90 and roles.size()==10,"identidades e classes")
	await frames(50)
	print("sala inicial ",a.enemies.size())
	check(a.enemies.size()==2,"dupla de entrada")
	if a.enemies.size()<2:
		quit(1)
		return
	h.pad.lock_nearest(h)
	check(h.pad.has_target(),"trava")
	var bot=a.enemies[1]
	var codes=[bot.skills[0].code,bot.skills[1].code]
	h.pad.target=bot
	print("ataques iniciais ",bot.skills[0].name," ",bot.skills[1].name)
	h.body.hp=10000
	await frames(260)
	print("hp ",h.body.hp," ataques ",bot.casts," ",a.enemies[0].casts)
	check(bot.casts[0]+bot.casts[1]>0,"disparo mágico")
	a.rng.seed=23

	var state
	while true:
		state=a.rng.state
		if a.rng.randf()<.74:break
	a.rng.state=state
	bot.body.take_damage(9999)
	check(a.drops.is_empty() and h.pad.target==a.enemies[0],"troca de alvo e espera da queda")
	await frames(280)
	check(a.drops.size()==1 and a.drops[0].entry.code in codes,"drop do grimório do mago")
	if a.drops.size():
		var code=a.drops[0].entry.code
		h.position=a.drops[0].entry.position+Vector3.UP*.1
		await frames(4)
		check(code in h.spells.codes,"coleta")
	for id in [1,2,3,4,18,25,0]:
		w.teleport(id)
		for i in 130:
			if a.active_rooms.get(id,[]).size()>=(1 if id==0 else 3):break
			OS.delay_msec(2)
			await physics_frame
		await frames(20)
		var names=[]
		for e in a.enemies:names.append(e.title.text)
		print(id," ",names)
		if id==0:check(a.enemies.size()==1,"morto não volta ao trocar de sala")
		else:check(a.enemies.size()>=3,"grupo")
		if id in [1,2]:await frames(190)
	print("Falhas ",fails)
	quit(fails)
