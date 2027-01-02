extends SceneTree
const DNA=preload("res://skill_dna.gd")
var h
var w
var fails=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func frames(n):
	for i in n:await physics_frame
func roll():
	h.stamina=60.
	h.pad.press_b(true)
	h.pad.roll_axis=Vector2.RIGHT
	h.pad.press_b(false)
	await frames(1)
func attack(base):
	var code=DNA.SOLO
	while DNA.decode(code).base!=base:code+=1
	var gene=DNA.decode(code)
	var fx=preload("res://variant_fx.gd").new()
	w.add_child(fx)
	fx.target_group="hero_hitbox"
	var p=h.roll_origin
	fx.fire(gene,p+Vector3.FORWARD*2.,p+Vector3.FORWARD*1.1,p,1)
func run():
	w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	h=w.get_node("Hero")
	var a=w.get_node("Arena")
	for bot in a.allies+a.enemies:bot.set_physics_process(false)
	await frames(8)
	var s=h.spells
	h.position=Vector3(0,0,40)
	var probe=preload("res://variant_fx.gd").new()
	w.add_child(probe)
	probe.target_group="hero_hitbox"
	await roll()
	var p=h.roll_origin
	probe.targets(p+Vector3.UP*5.,p+Vector3.UP*5.,.5)
	probe.deal(p,p,1.,10,false)
	check(h.stamina==40. and not s.instant_ready,"sem bônus por erro ou zona persistente")
	await frames(9)
	probe.deal(h.body.global_position,h.body.global_position,1.,10)
	check(h.stamina==40. and not s.instant_ready and h.body.hp==450,"esquiva comum após janela")
	await frames(21)
	for i in 5:
		await roll()
		await frames(2)
		attack([0,1,2,4,2][i])
		await frames(4)
		check(h.stamina==60. and s.instant_ready and h.body.hp==450,"esquiva perfeita "+str(i))
		probe.targets(h.roll_origin,h.roll_origin,1.)
		check(h.stamina==60.,"uma recompensa")
		if DisplayServer.get_name()!="headless" and i==0:
			await RenderingServer.frame_post_draw
			var im=root.get_texture().get_image()
			im.resize(800,450)
			im.save_png("res://../.engine/perfect.png")
		var key="spell_"+str(i+1)
		Input.action_press(key)
		await frames(2)
		Input.action_release(key)
		check(not s.casting and s.instant_ready,"reserva durante a esquiva")
		while h.dash_left>0.:await physics_frame
		check(not s.instant_ready and s.released and s.slot==i and s.power==1 and s.remaining[i]>0 and s.charges.is_empty(),"disparo imediato "+str(i))
		await frames(48)
		h.position=Vector3(0,0,40)
	await roll()
	probe.targets(h.roll_origin,h.roll_origin,1.)
	await frames(27)
	s.remaining[0]=1.
	Input.action_press("spell_1")
	await frames(2)
	Input.action_release("spell_1")
	check(s.instant_ready,"recarga não gasta bônus")
	h.body.hurt(9999)
	check(not s.instant_ready,"morte limpa bônus")
	for voice in w.get_node("Arena").sounds.get_children():voice.stop()
	OS.delay_msec(120)
	quit(fails)
