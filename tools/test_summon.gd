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
	im.resize(960,540)
	im.save_png(OS.get_environment("TEMP")+"/rpg"+str(i)+".png")
func run():
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var h=w.get_node("Hero")
	var s=h.spells
	var a=w.get_node("Arena")
	var e=a.enemies[0]
	for enemy in a.enemies:enemy.set_physics_process(false)
	h.position=Vector3(0,0,50)
	h.camera_rig.rotation=Vector3(-.18,0,0)
	e.position=Vector3(0,0,39)
	h.body.hp=200
	h.safe_time=-100.
	await frames(5)
	check(s.slots.size()==6 and s.slots[5].role==-1,"sexto molde")
	var old=ConfigFile.new()
	var path="user://migration_%d.cfg"%Time.get_ticks_usec()
	old.set_value("book","codes",[0,1,2,3,4,5,DNA.SOLO+52])
	old.set_value("book","equipped",[5,0,1,2,DNA.SOLO+52])
	old.save(path)
	s.save_path=path
	s.load_book()
	check(s.equipped==[5,0,1,2,DNA.SOLO+52,DNA.INVOCATION] and s.codes.size()==8,"migração preserva coleção e teclas")
	s.save_book()
	s.load_book()
	check(s.codes.count(DNA.INVOCATION)==1 and s.slots.size()==6,"migração sem duplicar")
	s.save_path=""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	s.reset_book()
	Input.action_press("spell_6")
	await frames(3)
	Input.action_release("spell_6")
	await frames(34)
	check(get_nodes_in_group("summons").size()==3 and s.remaining[5]>0,"três miniaturas e recarga")
	await shot(181)
	await frames(25)
	check(h.body.hp==236 and e.body.hp<=216,"cura e ataque")
	await shot(182)
	await frames(65)
	check(e.body.hp<=184 and get_nodes_in_group("summons").size()==2,"explosão")
	await frames(90)
	check(get_nodes_in_group("summons").size()==2 and h.body.hp==236,"uma ação e espera de três segundos")
	await frames(21)
	check(get_nodes_in_group("summons").is_empty(),"desaparecimento")
	s.bar.show_book(DNA.INVOCATION,5)
	await frames(2)
	await shot(183)
	s.bar.close_book()
	var roles={}
	for k in 100:
		var g=DNA.decode(DNA.SUMMON+k)
		roles[g.role]=g
		if roles.size()==3:break
	check(roles.size()==3,"três especializações")
	for role in 3:
		var g=roles[role]
		check(g==DNA.decode(g.code) and DNA.describe(g).length()>40,g.name)
		s.codes.append(g.code)
		s.set_slot(5,g.code)
		s.remaining.fill(0.)
		h.body.hp=100
		e.body.hp=240
		e.body.clear_effects()
		Input.action_press("spell_6")
		await frames(3)
		Input.action_release("spell_6")
		await frames(117)
		check(h.body.hp==100+g.healing if role==2 else e.body.hp<240,"ação %d"%role)
		await frames(165)
		check(get_nodes_in_group("summons").is_empty(),"limpeza")
	e.body.hp=10
	ECHO.invoke(e,roles[2],h.position,2,"hero_hitbox")
	await frames(26)
	check(e.body.hp==mini(240,10+roles[2].healing*2),"cura inimiga ×2")
	var fusion=DNA.decode(DNA.SUMMON_FUSION+9)
	s.codes.append(fusion.code)
	s.set_slot(5,fusion.code)
	s.remaining.fill(0.)
	Input.action_press("spell_6")
	await frames(67)
	Input.action_release("spell_6")
	await frames(18)
	check(s.released and s.power>=2 and get_nodes_in_group("summons").size()>=2 and fusion.partner.base<5,"fusão canalizada")
	await frames(300)
	check(get_nodes_in_group("summons").is_empty(),"fim de todas as ações")
	print("Falhas ",fails)
	quit(fails)
