extends SceneTree
const DNA=preload("res://skill_dna.gd")
var failures:=0

func _initialize():
	call_deferred("run")

func check(ok,what):
	if not ok:
		failures+=1
		print("FAIL ",what)

func steps(n):
	for i in n: await physics_frame

func screenshot(name):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/rpg"+str(name)+".png")

func run():
	var w=load("res://world.tscn").instantiate()
	w.get_node("Arena").free()
	root.add_child(w)
	current_scene=w
	var s=w.get_node("Hero/Spells")
	var c=w.get_node("Core")
	c.visible=false
	c.remove_from_group("magic_targets")
	s.hero.set_process_input(false)
	var dummy=preload("res://target.gd").new()
	dummy.position=Vector3(0,1.15,1.8)
	w.add_child(dummy)
	await steps(6)
	var visual=DisplayServer.get_name()!="headless"
	var sample
	for i in range(1,2000):
		var g=DNA.decode(DNA.HYBRID+i)
		if g.form==4 and g.partner.form==10:
			sample=g
			break
	check(sample!=null,"pais")
	s.codes.append(sample.code)
	s.set_slot(1,sample.code)
	Input.action_press("spell_2")
	await steps(4)
	Input.action_release("spell_2")
	await steps(55)
	check(dummy.active.has("gelo") and dummy.active.has("granizo"),"fusão aplicada")
	check(dummy.speed_factor==0,"congelamento")
	await screenshot(141)
	await steps(55)
	var b=s.bar
	b.show_book(sample.code,1)
	await steps(3)
	await screenshot(142)
	var path="user://test_element_%d.cfg"%Time.get_ticks_usec()
	s.save_path=path
	s.unclaimed.append(DNA.SOLO+21)
	s.saved_progress=17
	s.save_book()
	b.click(b.origin()+Vector2(735,26))
	check(b.confirming,"confirmar")
	await screenshot(143)
	b.click(b.origin()+Vector2(300,301))
	check(s.codes.size()==7 and not b.confirming,"cancelar")
	s.load_book()
	check(s.equipped[1]==sample.code and s.slots[1]==sample,"recarregar fusão")
	b.click(b.origin()+Vector2(735,26))
	b.click(b.origin()+Vector2(600,299))
	s.load_book()
	check(s.codes==DNA.ORIGINALS and s.codes==s.equipped,"reset salvo")
	check(s.unclaimed.size()==1 and s.saved_progress==17,"drops preservados")
	s.save_path=""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	b.close_book()
	await steps(180)
	if not visual:
		dummy.set_physics_process(false)
		for element in DNA.EFFECT_RANGES:
			dummy.hp=500
			dummy.drift=Vector3.ZERO
			dummy.position=dummy.home
			var spec=DNA.make_status(element,123)
			dummy.apply_status(spec,Vector3(0,0,6))
			var factor=dummy.speed_factor
			var exposed=dummy.exposure
			for frame in roundi(spec.duration*60):
				dummy._physics_process(1./60.)
			match element:
				"fogo","lava","meteoro": check(500-dummy.hp==spec.intensity*roundi(spec.duration*2.),element)
				"gelo","granizo": check(factor==0 and exposed>0,element)
				"luz","plasma": check(exposed>0,element)
				"água","pulso": check(abs(dummy.drift.length()-spec.intensity*.1)<.005,element)
				_: check(abs(factor-(1.-spec.intensity*.01))<.001,element)
			check(dummy.active.is_empty() and dummy.speed_factor==1. and dummy.exposure==0.,element+" expirou")
		print("Efeitos ",DNA.EFFECT_RANGES.size())
	print("Falhas ",failures)
	quit(failures)
