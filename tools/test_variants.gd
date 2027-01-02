extends SceneTree
const DNA=preload("res://skill_dna.gd")
class Victim extends Node3D:
	var damage:=0
	func take_damage(n):
		damage+=n

var errors:=0
func test(ok,msg):
	if not ok:
		errors+=1
		print("FAIL ",msg)

func wait_steps(n):
	for i in n: await physics_frame

func _initialize():
	call_deferred("run")

func run():
	var w=load("res://world.tscn").instantiate()
	w.get_node("Arena").free()
	root.add_child(w)
	current_scene=w
	var s=w.get_node("Hero/Spells")
	# Gerador de recompensas legado, apenas para este teste.
	var c=preload("res://core.gd").new()
	c.position=Vector3(0,1.15,0)
	w.add_child(c)
	await wait_steps(4)
	var initial=s.codes.size()
	c.rng.seed=2026
	c.take_damage(50*203)
	c.collect()
	var path="user://distribution_%d.cfg"%Time.get_ticks_usec()
	s.save_path=path
	s.save_book()
	var saved=s.codes.duplicate()
	s.codes.clear()
	s.load_book()
	test(s.codes==saved,"persistência dos códigos")
	s.save_path=""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	c.take_damage(50*797)
	c.collect()
	var drops=s.codes.slice(initial)
	test(drops.size()==1000,"quantidade de drops")
	var unique={}
	var solos={}
	var shapes={}
	var patterns={}
	for code in drops:
		var g=DNA.decode(code)
		test(not unique.has(code),"drop duplicado")
		unique[code]=true
		test(g.code==code and g==DNA.decode(code),"reprodução")
		test(code>=DNA.PATTERN_DNA and g.extra==-1 and not g.has("partner"),"DNA sem fusão")
		test(g.channel>=2 and g.channel<=4 and g.cooldown>=DNA.COOLDOWN_SCALE,"tempos")
		test(g.damage==0 if g.base==DNA.LIGHT else g.damage>0,"dano por classe")
		test(g.pattern in [0,1,2] and g.hit_mode in [0,1,2],"padrão de ataque")
		patterns[[g.base,g.pattern]]=true
		if g.base in [DNA.LIGHT,DNA.DARK]:
			var light=g.base==DNA.LIGHT
			test(g.shape in range(0,4) if light else g.shape in range(4,8),"forma do rito")
			test(g.aspect in range(0,3) if light else g.aspect in range(3,6),"aspecto do rito")
			shapes[[g.shape,g.aspect]]=true
		elif g.base in range(5):
			test(g.form/3==g.base and g.trait_id in DNA.FORMS[g.form][4],"forma inválida")
			# O dano exato abaixo pressupõe um disparo. test_patterns cobre as salvas.
			if g.pattern==0:solos[[g.form,g.trait_id]]=g
		else:
			test(false,["classe inativa",g.base])
	print(drops.size()," variantes, ",solos.size()," perfis, ",shapes.size()," combinações de rito, ",patterns.size()," pares de classe e padrão")
	test(solos.size()==30 and shapes.size()==24 and patterns.size()==21,"cobertura")
	c.remove_from_group("magic_targets")
	c.visible=false
	var victim=Victim.new()
	var neighbor=Victim.new()
	for v in [victim,neighbor]:
		w.add_child(v)
		v.add_to_group("magic_targets")
	victim.position=Vector3(0,1.15,0)
	neighbor.position=Vector3(3.55,1.15,0)
	var entries=solos.values()
	var visual=DisplayServer.get_name()!="headless"
	s.hero.position=Vector3(-.47,0,3.95)
	s.hero.set_process_input(false)
	var shown=[]
	for g in entries:
		if visual:
			if not g.has("form") or not g.form in [0,3,6,9,12] or g.form in shown: continue
			if g.form in [0,12] and g.trait_id!="pool":continue
			shown.append(g.form)
		if g.get("form")==14 and g.trait_id=="focus":
			victim.position=s.hero.position+Vector3(0,1.06,-1.)
			neighbor.position=s.hero.position+Vector3((g.zone+g.radius)*.5,1.06,0)
		else:
			victim.position=Vector3(0,1.15,0)
			neighbor.position=Vector3(3.55,1.15,0)
		s.set_slot(0,g.code)
		s.remaining.fill(0.)
		victim.damage=0
		neighbor.damage=0
		Input.action_press("spell_1")
		await wait_steps(4)
		Input.action_release("spell_1")
		test(s.pose.gesture==s.pose.select_gesture(g) and s.pose.clip!=null,"gesto")
		for frame in 120:
			if s.released:break
			await physics_frame
		if not s.released:
			test(false,["disparo",g.code])
			quit(errors)
			return
		if visual:
			await wait_steps([22,5,6,14,16][g.base])
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/rpg"+str(130+g.base)+".png")
			s.bar.show_book(g.code,0)
			await wait_steps(2)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/rpg"+str(135+g.base)+".png")
			s.bar.close_book()
		var extra_time:float=g.get("interval",.1)*g.get("repeats",1)
		await wait_steps(maxi(90,ceili(60*(extra_time+.58))) if not visual else 75)
		var expected=g.damage
		if g.hit_mode==1:expected+=maxi(1,roundi(g.damage*.24))
		# A onda extra também alcança a borda, mas o bônus de foco só atinge o centro.
		if g.form==14 and g.trait_id=="focus":
			test(neighbor.damage==expected,["borda sem bônus de foco",g.code,expected,neighbor.damage])
		if g.trait_id=="chain":test(neighbor.damage==g.secondary,["salto",g.name,neighbor.damage])
		else:expected+=g.secondary*g.repeats
		if not visual: test(victim.damage==expected,[g.name,g.get("trait_id"),expected,victim.damage])
	await wait_steps(280 if not visual else 150)
	print("Falhas ",errors)
	quit(errors)
