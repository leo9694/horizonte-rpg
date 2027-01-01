extends SceneTree
var fails=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func run():
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var h=w.get_node("Hero")
	var a=w.get_node("Arena")
	for bot in a.allies+a.enemies:bot.set_physics_process(false)
	for i in 8:await physics_frame
	var fx=preload("res://variant_fx.gd").new()
	w.add_child(fx)
	fx.target_group="hero_hitbox"
	fx.g={"status":{"element":"pulso","duration":.3,"intensity":20}}
	var b=h.body
	var hp=b.hp
	h.position=Vector3(0,0,40)
	for locked in [false,true]:
		if locked:h.pad.target=a.enemies[0]
		h.pad.press_b(true)
		h.pad.roll_axis=Vector2.RIGHT
		h.pad.press_b(false)
		for i in 15:
			await physics_frame
			var p=b.global_position
			var hits=fx.deal(p-Vector3.RIGHT,p+Vector3.RIGHT,.5,10)
			b.take_damage(10)
			b.apply_status(fx.g.status,p)
			if b in hits or b.hp!=hp or not b.active.is_empty():fails+=1
		check(b.hp==hp and b.active.is_empty() and not fx.affected.has(b) and b.shield==0.,"15 quadros protegidos a 60 Hz, lock="+str(locked))
		await physics_frame
		var pos=b.global_position
		fx.deal(pos,pos,1.,10)
		hp-=10
		check(h.dash_left>0. and b.hp==hp and b.active.has("pulso"),"vulnerável na recuperação")
		b.clear_effects()
		fx.affected.clear()
		for i in 14:await physics_frame
	h.stamina=0.
	h.pad.press_b(true)
	h.pad.roll_axis=Vector2.LEFT
	h.pad.press_b(false)
	await physics_frame
	b.take_damage(10)
	check(not b.evading and b.hp==hp-10,"sem proteção quando falta stamina")
	quit(fails)
