extends SceneTree
var errors=0
func _initialize():call_deferred("run")
func check(valid,label):
	print("OK " if valid else "FAIL ",label)
	if not valid:errors+=1
func key(code):
	for state in [true,false]:
		var event=InputEventKey.new()
		event.keycode=code
		event.pressed=state
		Input.parse_input_event(event)
		Input.flush_buffered_events()
func frames(n):
	for i in n:await physics_frame
func run():
	change_scene_to_file("res://menu.tscn")
	await scene_changed
	await frames(4)
	key(KEY_UP)
	check(current_scene.selected==3,"volta para Sair")
	key(KEY_UP)
	check(current_scene.selected==2,"seleção das Catacumbas")
	key(KEY_UP)
	check(current_scene.selected==1,"seleção das Garças")
	key(KEY_ENTER)
	await scene_changed
	await frames(6)
	var a=current_scene.get_node("Arena")
	var g=current_scene.get_node("Scenery")
	var hero=a.hero
	check(a.circular and a.enemies.size()==3 and a.allies.size()==2,"partida 3x3")
	check(hero.is_on_floor() and hero.spells.equipped.size()==5,"chão e cinco magias")
	var saved=hero.position
	hero.position=Vector3(0.,0.,22.)
	Input.action_press("back")
	await frames(32)
	Input.action_release("back")
	check(hero.position.z<=22.001 and hero.is_on_floor(),"contenção circular")
	check(is_equal_approx(hero.camera.position.z,hero.zoom),"zoom preservado junto ao muro")
	hero.position=saved
	await frames(360)
	check(a.enemies.any(func(e):return e.casts[0]+e.casts[1]>0),"lançamento da IA")
	key(KEY_F8)
	await process_frame
	var panel=current_scene.get_node("Inspection")
	check(paused and panel.cam.current,"inspeção")
	for i in 5:
		key(KEY_V)
		await process_frame
	key(KEY_C)
	key(KEY_L)
	key(KEY_L)
	key(KEY_F8)
	check(not paused and hero.camera.current,"retorno ao combate")
	var config="user://test_herons_%d.tres"%Time.get_ticks_usec()
	check(ResourceSaver.save(g.dna,config)==OK,"gravação do preset")
	var loaded=ResourceLoader.load(config,"",ResourceLoader.CACHE_MODE_IGNORE)
	check(loaded.key("floor")==g.dna.key("floor") and loaded.quality==g.dna.quality,"leitura do preset")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(config))
	var base=g.get_node("floor").get_child(0).mesh
	var fresh=g.batches("floor")[0][0].surface_get_arrays(0)
	check(fresh[Mesh.ARRAY_VERTEX]==base.surface_get_arrays(0)[Mesh.ARRAY_VERTEX],"seed determinística")
	var garden=g.get_node("garden").get_child(0).mesh
	g.dna.renew("garden")
	g.generate("garden")
	check(base==g.get_node("floor").get_child(0).mesh and garden!=g.get_node("garden").get_child(0).mesh,"independência das partes")
	g.dna.lock("floor")
	var count=get_node_count()
	for q in [0,2,1]:
		g.dna.quality=q
		g.dna.renew()
		g.generate()
		print("perfil ",q," ms ",g.elapsed)
		check(get_node_count()==count,"número de nós estável")
		check(g.get_node("floor").get_child(0).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==base.surface_get_arrays(0)[Mesh.ARRAY_VERTEX],"piso fixo")
	var bad=0
	var total=0
	for entry in g.cache.values():
		for pair in entry[1]:
			var mesh=pair[0].mesh if pair[0] is MultiMesh else pair[0]
			var arr=mesh.surface_get_arrays(0)
			var xyz=arr[Mesh.ARRAY_VERTEX]
			var idx=arr[Mesh.ARRAY_INDEX]
			for p in xyz:
				if not p.is_finite():bad+=1
			for k in range(0,idx.size(),3):
				var p=xyz[idx[k]]
				if (xyz[idx[k+1]]-p).cross(xyz[idx[k+2]]-p).length_squared()<1e-18:bad+=1
				total+=1
	check(bad==0,"geometria %d triângulos, %d inválidos"%[total,bad])
	print("Falhas ",errors)
	# Encerra os sons antes de finalizar o mixer em simulação acelerada.
	for bot in a.allies+a.enemies:
		bot.charge_audio.stop()
		bot.movement_audio.silence()
	for voice in a.sounds.get_children():voice.stop()
	a.projectiles.silence()
	hero.movement_audio.silence()
	OS.delay_msec(150)
	quit(errors)
