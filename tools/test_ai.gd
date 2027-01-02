extends SceneTree
const DNA=preload("res://skill_dna.gd")
var fails:=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func frames(n):
	for i in n:await physics_frame
func run():
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var hero=w.get_node("Hero")
	var arena=w.get_node("Arena")
	for ally in arena.allies:
		ally.set_physics_process(false)
		ally.position=Vector3(80,0,-80)
	var e=arena.enemies[0]
	for other in arena.enemies:
		if other!=e:other.set_physics_process(false)
	hero.set_process_input(false)
	hero.position=Vector3(0,0,20)
	var beam
	var pulse
	for k in 500:
		var gene=DNA.decode(DNA.SOLO+k)
		if gene.form==6 and gene.trait_id=="chain":beam=gene
		if gene.base==4:pulse=gene
		if beam and pulse:break
	e.skills.assign([beam,pulse])
	e.position=Vector3(0,0,12)
	e.delay=15.
	e.ready_in[1]=6.
	arena.started=true
	await frames(25)
	check(e.global_position.distance_to(hero.position)>9.,"recua com feixe")
	e.next_slot=1
	e.ready_in[0]=5.
	e.ready_in[1]=0.
	await frames(50)
	check(e.global_position.distance_to(hero.position)<7.,"aproxima com pulso")
	e.next_slot=0
	e.position=Vector3(0,0,8)
	e.ready_in.fill(0.)
	arena.rng.seed=1
	for k in 5:
		var mark=hero.body.global_position+Vector3.FORWARD*12.
		var escape=e._escape_vector(DNA.decode(k),hero.body.global_position,mark)
		check(escape.is_zero_approx()==(k==4),["ameaça a 12 m",k])
	hero.camera_rig.rotation=Vector3(-.075,0.,0.)
	var before=e.position
	Input.action_press("spell_3")
	await frames(4)
	check(e.dodges==0,"reação não instantânea")
	await frames(30)
	print("esquivas ",e.dodges," trajeto ",before," até ",e.position)
	check(e.dodges==1 and absf(e.position.x)>1.5,"sai da trajetória")
	check(e.movement_audio.previous.has("rolamento"),"som de esquiva")
	Input.action_release("spell_3")
	await frames(64)
	check(e.body.hp==e.body.max_hp,"evitou o feixe")
	check(e.dodge_cooldown>0,"intervalo de esquiva")
	hero.body.max_hp=10000
	hero.body.hp=10000
	hero.safe_time=-100.
	e.position=Vector3(0,0,8)
	e.delay=0.
	await frames(14)
	check(e.cast_index==0 and e.planned_tier>=1 and e.charge>0,"decide canalizar")
	check(e.charge_audio.playing,"carga espacial da IA")
	e.body.apply_status({"element":"gelo","intensity":18,"duration":.4},hero.position)
	await frames(3)
	check(e.cast_index==-1 and not is_instance_valid(e.aura),"interrupção")
	check(not e.charge_audio.playing,"interrupção silencia a carga")
	e.delay=9.
	await frames(30)
	for tier in 5:
		hero.body.clear_effects()
		e.position=Vector3(0,0,8)
		e.next_slot=0
		e._begin_cast()
		e.planned_tier=tier
		var start=hero.body.hp
		for i in 270:
			await physics_frame
			if e.released:break
		check(e.released and e.last_power==(1<<tier) and start-hero.body.hp==beam.damage*(1<<tier),["potência e dano",1<<tier,start-hero.body.hp])
		e._cancel()
		e.delay=9.
		await frames(6)
	hero.body.clear_effects()
	hero.body.hp=1
	hero.safe_time=0.
	e.position=Vector3(0,0,8)
	e.next_slot=0
	e._begin_cast()
	e.planned_tier=1
	await frames(115)
	check(hero.body.hp==0 and e.cast_index<0,"derrota por feixe canalizado")
	await frames(210)
	print("Falhas ",fails)
	# Libera os canais antes de encerrar o mixer, inclusive com --fixed-fps.
	for voice in current_scene.get_node("Arena").sounds.get_children():voice.stop()
	for bot in arena.enemies+arena.allies:bot.movement_audio.silence()
	OS.delay_msec(120)
	quit(fails)
