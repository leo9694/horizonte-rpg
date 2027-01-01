extends SceneTree
var fails=0
var before:Vector3
var after:Vector3
var leg:Transform3D
var leg_ok=true
var samples=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func frames(n):
	for i in n:await physics_frame
func sample(sk,first):
	var head=sk.get_bone_global_pose(sk.find_bone("Head")).origin
	var foot=sk.get_bone_global_pose(sk.find_bone("foot_l"))
	if first:
		before=head
		leg=foot
	else:
		after=head
		samples+=1
		leg_ok=leg_ok and foot.is_equal_approx(leg)
func run():
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var h=w.get_node("Hero")
	var a=w.get_node("Arena")
	for bot in a.allies+a.enemies:bot.set_physics_process(false)
	var sk=h.spells.skeleton
	h.spells.pose.modification_processed.connect(sample.bind(sk,true))
	h.hit_pose.modification_processed.connect(sample.bind(sk,false))
	h.position=Vector3(0,0,34)
	h.body.hp=5000
	h.body.max_hp=5000
	h.model.rotation.y=.93
	await frames(8)
	var dirs={"Front":Vector3.FORWARD,"Back":Vector3.BACK,"Left":Vector3.LEFT,"Right":Vector3.RIGHT}
	for key in dirs:
		for heavy in [false,true]:
			var amount=95 if heavy else 30
			var label=("Heavy" if heavy else "Light")+key
			var v=h.model.global_basis*dirs[key]
			h.body.take_damage(amount,false,v)
			check(h.hit_pose.clip==h.hit_pose.LIB.get_animation(label),label)
			await frames(7 if heavy else 5)
			var offset=after-before
			print("deslocamento ",offset.snapped(Vector3.ONE*.001)," proj ",offset.dot(dirs[key]))
			check(offset.dot(dirs[key])>.015,"sentido "+label)
			await frames(22)
	check(leg_ok and samples>50,"pernas livres")
	h.body.shield=.2
	h.body.take_damage(90,false,Vector3.LEFT)
	check(not h.hit_pose.active,"escudo")
	h.body.shield=0.
	Input.action_press("right")
	await frames(12)
	var start=h.position
	h.body.take_damage(90,false,Vector3.LEFT)
	h.body.take_damage(4,false,Vector3.RIGHT)
	await frames(7)
	check(h.hit_pose.active and h.hit_pose.heavy and h.position.distance_to(start)>.45,"movimento durante rajada")
	h.pad.press_b(true)
	h.pad.press_b(false)
	await frames(2)
	check(h.dash_left>0 and not h.hit_pose.active,"esquiva tem prioridade")
	Input.action_release("right")
	var bot=a.enemies[0]
	bot.model.rotation.y=PI
	bot.body.take_damage(60,true,Vector3.BACK)
	check(bot.hit_pose.clip==bot.hit_pose.LIB.get_animation("HeavyFront"),"inimigo girado")
	bot.body.hurt(999)
	check(not bot.hit_pose.active,"morte tem prioridade")
	quit(fails)
