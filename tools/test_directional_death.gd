extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:failures+=1
func frames(n):
	for i in n:await physics_frame
func run():
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var h=w.get_node("Hero")
	var a=w.get_node("Arena")
	await frames(8)
	var actors=a.enemies+[h,a.allies[0]]
	for bot in a.allies+a.enemies:bot.set_physics_process(false)
	var fx=preload("res://variant_fx.gd").new()
	w.add_child(fx)
	fx.g={"status":{"element":"fogo","duration":1.,"intensity":10}}
	var directions=[Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT,Vector3.BACK]
	var names=["Backward","Forward","Right","Left","Backward"]
	var cameras=[]
	var cam=Camera3D.new()
	w.add_child(cam)
	cam.make_current()
	h.spells.bar.hide()
	for i in actors.size():
		var unit=actors[i]
		unit.position=Vector3((i-2)*5.,0,30)
		unit.model.rotation.y=PI if i==4 else 0.
		var p=unit.body.global_position
		var dir=directions[i]
		fx.target_group="magic_targets" if i<3 else "hero_hitbox"
		fx.origin_point=p-dir*5.
		if i==0:fx.deal(p-dir*2.,p+dir*2.,.3,1000)
		elif i==4:
			unit.body.hp=8
			fx.deal(p-dir*.65,p-dir*.65,1.,1)
			unit.body.tick(.5)
		else:fx.deal(p-dir*.65,p-dir*.65,1.,1000)
		var ap=h.player if i==3 else unit.anim
		check(ap.current_animation=="death/"+names[i],"queda "+str(i)+" "+ap.current_animation)
	check(a.drops.is_empty(),"sem drop antecipado")
	for k in 199:
		await physics_frame
		if DisplayServer.get_name()!="headless" and k>182:
			var i=int((k-183)/4.)
			var at=actors[i].position+directions[i]*.8+Vector3.UP*.29
			cam.position=at+Vector3(1.45,1.38,2.21)
			cam.look_at(at)
			cam.reset_physics_interpolation()
			if k%4==2:
				await RenderingServer.frame_post_draw
				var image=root.get_texture().get_image()
				image.resize(560,315)
				image.save_png("res://../.engine/fall%d.png"%i)
	check(a.drops.is_empty(),"aguarda todos os clipes")
	await frames(32)
	check(a.drops.size()==3 and not h.visible,"três drops após as quedas")
	for item in a.drops:
		var p=item.entry.position
		var i=roundi(p.x/5.)+2
		check(i in [0,1,2] and (p-Vector3((i-2)*5.,0,30)).dot(directions[i])>.6,"orbe no local da queda")
	await frames(136)
	check(a.enemies.size()==3 and a.allies.size()==2 and h.visible and h.body.hp>0 and h.body.fatal_direction==Vector3.ZERO,"renascimento e limpeza")
	quit(failures)
