extends SceneTree
var fails=0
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
	var h=w.get_node("Hero")
	var a=w.get_node("Arena")
	var bar=h.spells.bar
	await frames(5)
	for bot in a.allies+a.enemies:bot.set_physics_process(false)
	var first=a.enemies[0]
	var second=a.enemies[1]
	first.position=h.position+Vector3(0,0,-7)
	second.position=h.position+Vector3(-3,0,-6)
	h.pad.target=first
	await frames(22)
	var fx=preload("res://variant_fx.gd").new()
	w.add_child(fx)
	fx.target_group="enemy_hitbox"
	fx.hit_target(first.body,20)
	first.body.shield=.5
	first.body.take_damage(50)
	first.body.shield=0.
	check(bar.damage_hits.is_empty(),"ignora dano aliado e bloqueado")
	fx.target_group="magic_targets"
	fx.hit_target(first.body,40)
	first.body.exposure=.25
	fx.hit_target(first.body,40)
	second.body.take_damage(35)
	await frames(6)
	check(bar.damage_hits.size()==2 and bar.damage_hits[0].total==90 and bar.damage_hits[1].total==35,"soma por alvo após vulnerabilidade")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var im=root.get_texture().get_image()
		im.resize(1024,576)
		im.save_png("res://../.engine/damage.png")
	await frames(55)
	check(bar.damage_hits.is_empty(),"remove após desaparecer")
	first.body.apply_status({"element":"fogo","duration":1.,"intensity":7},h.position)
	first.body.tick(.5)
	check(bar.damage_hits.size()==1 and bar.damage_hits[0].total==7,"dano periódico")
	first.body.tick(.5)
	await frames(16)
	first.body.take_damage(300)
	check(bar.damage_hits.back().total==300 and first.body.hp==0,"golpe final")
	quit(fails)
