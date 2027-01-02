extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:failures+=1
func frames(n):
	for i in n:await physics_frame

func follow(hero,n):
	for i in n:
		await physics_frame
		hero._follow_camera(1./60.)

func run():
	change_scene_to_file("res://world.tscn")
	await scene_changed
	var w=current_scene
	var h=w.get_node("Hero")
	h.set_process_input(false)
	h.pending_mouse=Vector2.ZERO
	for bot in w.get_node("Arena").allies+w.get_node("Arena").enemies:
		bot.set_physics_process(false)
	await frames(8)
	# Isola a medição de entradas reais do controle durante o teste gráfico.
	h.set_physics_process(false)
	h.camera_rig.rotation=Vector3(-.085,0.,0.)
	await follow(h,32)
	var rig=h.camera_rig
	var arm=h.camera.position
	var pillar=StaticBody3D.new()
	var hit=CollisionShape3D.new()
	hit.shape=BoxShape3D.new()
	hit.shape.size=Vector3(.12,3.,.12)
	pillar.add_child(hit)
	w.add_child(pillar)
	pillar.global_position=rig.to_global(arm*.5+Vector3.RIGHT*.21)
	await follow(h,2)
	check(h.camera.position.length()<3. and h.camera.position.length()>2.3,"lateral da coluna fora do raio central")
	pillar.collision_layer=2
	await follow(h,2)
	check(h.camera.position.length()<4.,"retorno gradual")
	await follow(h,30)
	check(h.camera.position.is_equal_approx(arm),"zoom restaurado e personagens ignorados")
	pillar.collision_layer=1
	pillar.global_position=rig.to_global(arm.normalized()*.31)
	await follow(h,2)
	check(h.camera.position.length()<.25 and not h.mannequin.visible,"parede encostada no início da haste")
	pillar.collision_layer=1
	pillar.global_position=rig.to_global(arm*.35)
	await follow(h,20)
	check(h.camera.position.length()<2. and h.camera.position.length()>1.4 and h.mannequin.visible,"obstáculo sem material de transparência")
	change_scene_to_file("res://dungeon/vale.tscn")
	await scene_changed
	await frames(35)
	h=current_scene.hero
	h.set_physics_process(false)
	# Isole a parede de teste do muro real a menos de seis metros do spawn.
	h.position=Vector3(0.,30.,0.)
	h.camera_rig.rotation=Vector3(-.1,0.,0.)
	var wall=StaticBody3D.new()
	wall.add_child(CollisionShape3D.new())
	var box=BoxShape3D.new()
	box.size=Vector3(4.,4.,.25)
	wall.get_child(0).shape=box
	current_scene.add_child(wall)
	wall.global_position=h.camera_rig.to_global(Vector3(0.,0.,1.))
	await follow(h,35)
	check(is_equal_approx(h.zoom,4.) and is_equal_approx(h.camera.position.length(),3.0),"limite de aproximação nas Catacumbas")
	check(h.dungeon_blocked>.99,"parede amplia o recorte da câmera")
	wall.global_position=h.camera_rig.to_global(Vector3(0.,0.,3.6))
	await follow(h,42)
	check(h.camera.position.length()>3. and h.camera.position.length()<3.4,"haste respeita a parede")
	wall.position+=Vector3.RIGHT*12.
	await follow(h,2)
	check(h.camera.position.z<3.6,"saída suave da parede")
	await follow(h,55)
	check(is_equal_approx(h.camera.position.z,h.zoom),"recupera enquadramento")
	check(h.dungeon_blocked==0.,"recorte volta ao normal ao liberar a visão")
	h.camera_rig.rotation.x=-1.
	box.size=Vector3(12.,.25,12.)
	wall.global_position=h.camera_rig.global_position+Vector3.UP*3.8
	await follow(h,40)
	check(h.camera.global_position.y<wall.global_position.y-.18 and h.camera.position.length()>=3.44,"câmera sob teto baixo")
	print("Falhas ",failures)
	quit(failures)
