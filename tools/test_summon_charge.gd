extends SceneTree
const DNA=preload("res://skill_dna.gd")
const ECHO=preload("res://summon.gd")
var fails:=0
func _initialize():call_deferred("run")
func check(ok,msg):
	print("OK " if ok else "FAIL ",msg)
	if not ok:fails+=1
func frames(n):
	for i in n:await physics_frame
func shot(i):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	im.resize(1088,612)
	im.save_png(OS.get_environment("TEMP")+"/rpg"+str(i)+".png")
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
	h.position=Vector3(0,0,60)
	h.camera_rig.rotation=Vector3(-.32,0,0)
	h.zoom=6.2
	h.camera.position.z=6.2
	h.body.max_hp=2000
	h.body.hp=100
	h.safe_time=-500.
	var g=DNA.decode(DNA.INVOCATION)
	var roles={}
	var styles={}
	for k in 300:
		var v=DNA.decode(DNA.SUMMON_FUSION+k)
		roles[v.role]=v
		styles[v.elements[v.role]]=true
		if v.role==0 and v.elements[0]!=v.payload.status.element:fails+=1
	check(styles.size()>=13,"elementos "+str(styles.size()))
	await frames(4)
	var visual=DisplayServer.get_name()!="headless"
	if not visual:
		for tier in 5:
			for variant in [g,roles[0],roles[1],roles[2]]:
				var mult=1<<tier
				ECHO.invoke(h,variant,h.position+Vector3.FORWARD*20.,mult,"magic_targets")
				var sums=[0,0,0]
				var echoes=get_nodes_in_group("summons")
				for e in echoes:
					sums[e.role]+=e.power
					e.queue_free()
				check(echoes.size()==(tier+1)*(3 if variant.role==-1 else 1) and (sums==[mult,mult,mult] if variant.role==-1 else sums[variant.role]==mult),[variant.short,mult,sums])
				await frames(1)
	h.body.max_hp=450
	h.body.hp=120
	var enemy=a.enemies[0]
	enemy.position=Vector3(0,0,43)
	enemy.body.hp=3000
	enemy.body.max_hp=3000
	Input.action_press("spell_6")
	await frames(244)
	Input.action_release("spell_6")
	check(get_nodes_in_group("summons").size()==15,"15 em carga máxima")
	await shot(191)
	await frames(22)
	await shot(192)
	var begin=Time.get_ticks_msec()
	await frames(85)
	print("85 frames ms ",Time.get_ticks_msec()-begin)
	check(h.body.hp==450 and enemy.body.hp<2500,"cura limitada e dano")
	await frames(139)
	check(get_nodes_in_group("summons").is_empty(),"limpeza")
	h.body.hp=100
	h.body.max_hp=2000
	ECHO.invoke(h,roles[2],enemy.position,16,"magic_targets")
	await frames(41)
	check(h.body.hp==100+16*roles[2].healing,"cura total ×16")
	await frames(195)
	print("Falhas ",fails)
	quit(fails)
