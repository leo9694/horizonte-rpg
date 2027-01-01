extends SceneTree
var fails:=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func frames(n):
	for i in n:await physics_frame
func shot(i):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	image.resize(768,432)
	image.save_png(OS.get_environment("TEMP")+"/rpg"+str(i)+".png")
func run():
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var h=w.get_node("Hero")
	var a=w.get_node("Arena")
	for ally in a.allies:
		ally.set_physics_process(false)
		ally.position=Vector3(80,0,-80)
	for e in a.enemies:e.set_physics_process(false)
	h.position=Vector3(0,0,40)
	h.camera_rig.rotation=Vector3(-.18,0,0)
	await frames(6)
	Input.action_press("dash")
	await frames(6)
	Input.action_release("dash")
	check(h.player.current_animation=="move/Roll" and h.position.z<39,"rolamento")
	await shot(171)
	await frames(10)
	await shot(172)
	await frames(20)
	check(absf(h.position.z-35.4)<.02,"distância de 4,6 m")
	Input.action_press("dash")
	await frames(3)
	Input.action_release("dash")
	check(h.dash_left>0 and h.stamina<80,"nova esquiva sem recarga")
	await frames(116)
	Input.action_press("forward")
	Input.action_press("dash")
	await frames(5)
	Input.action_release("forward")
	Input.action_release("dash")
	await frames(3)
	Input.action_press("left")
	Input.action_press("dash")
	await frames(2)
	Input.action_release("left")
	Input.action_release("dash")
	await frames(15)
	check(h.leaping and h.position.y>.55 and h.position.x < -2.,"salto à esquerda")
	await shot(173)
	await frames(25)
	check(h.is_on_floor() and absf(h.position.x+4.2)<.05,"pouso")
	h.camera_rig.rotation.y=PI/2
	Input.action_press("right")
	Input.action_press("dash")
	await frames(3)
	Input.action_release("right")
	Input.action_release("dash")
	check(h.dash_dir.is_equal_approx(Vector3.FORWARD),"direção relativa à câmera")
	await frames(35)
	var s=h.spells
	var path="user://expire_test_"+str(Time.get_ticks_usec())+".cfg"
	s.save_path=path
	a.set_physics_process(false)
	var first=a.enemies[0]
	first.body.take_damage(999)
	await first.anim.animation_finished
	check(a.drops.size()==1 and s.loot[0].remaining==60.,"60 s por esfera")
	a._physics_process(20.)
	var second=a.enemies[0]
	second.body.take_damage(999)
	await second.anim.animation_finished
	var cfg=ConfigFile.new()
	cfg.load(path)
	check(cfg.get_value("book","loot")[0].remaining==40.,"salva tempo restante")
	a._physics_process(39.99)
	check(a.drops.size()==2 and "1 s" in a.drops[0].label.text,"aviso antes de expirar")
	a._physics_process(.01)
	check(a.drops.size()==1 and s.loot.size()==1,"expiração individual")
	a._physics_process(20.)
	s.load_book()
	check(a.drops.is_empty() and s.loot.is_empty(),"remoção persistente")
	s.save_path=""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await frames(5)
	print("Falhas ",fails)
	quit(fails)
