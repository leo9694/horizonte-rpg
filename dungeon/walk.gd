extends SceneTree
func _initialize():call_deferred("run")
func run():
	change_scene_to_file("res://dungeon/vale.tscn")
	await scene_changed
	var w=current_scene
	var hero=w.hero
	var tested=[]
	var failed=0
	var stairs=false
	for edge in w.map.links:
		if edge.kind not in ["wood","stone"] and not edge.stairs:continue
		if edge.kind in tested:continue
		if edge.stairs:stairs=true
		tested.append(edge.kind)
		w.teleport(edge.a)
		for id in [edge.b,edge.id]:
			var sector=edge if id==edge.id else w.map.find_room(id)
			if not w.loaded.has(id):w.install(id,w.Builder.new().build(sector,w.cfg,1))
		hero.position=edge.points[0]+Vector3.UP*.1
		hero.sprinting=true
		hero.locomotion=Vector3.ZERO
		hero.velocity=Vector3.ZERO
		for frame in 6:await physics_frame
		Input.action_press("forward")
		var index=1
		var worst=0.
		for frame in 720:
			var delta=(edge.points[index]-hero.position).slide(Vector3.UP)
			if delta.length()<.39:
				index+=1
				if index==edge.points.size():break
			else:hero.camera_rig.rotation.y=atan2(-delta.x,-delta.z)
			await physics_frame
			if not hero.camera.position.is_finite() or hero.camera.position.length()>6.8:failed+=1
			worst=maxf(worst,absf(hero.velocity.y))
		Input.action_release("forward")
		print(edge.a," -> ",edge.b," ",edge.kind," pontos ",index,"/",edge.points.size()," variação vertical ",worst)
		if index!=edge.points.size():failed+=1
		if "stone" in tested and "wood" in tested and stairs:break
	print("Falhas ",failed)
	quit(failed)
