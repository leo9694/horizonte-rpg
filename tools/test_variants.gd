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
	c.rng.seed=2026
	c.take_damage(50*203)
	c.collect()
	var path="user://distribution_%d.cfg"%Time.get_ticks_usec()
	s.save_path=path
	s.save_book()
	s.bag_step=0
	s.fusion_at=0
	s.load_book()
	s.save_path=""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	c.take_damage(50*797)
	c.collect()
	var solos={}
	var pairs={}
	var summons={}
	var fusions:=0
	var batch:=0
	for i in 1000:
		var code=s.codes[i+DNA.ORIGINALS.size()]
		var g=DNA.decode(code)
		test(g==DNA.decode(code),"reprodução")
		test(g.channel<=4 and g.channel>=2 and (g.damage>0 or g.get("role")==2) and g.cooldown>=DNA.COOLDOWN_SCALE,"limites")
		if g.base==5:
			summons[g.role]=true
			if g.has("partner"):
				batch+=1
				fusions+=1
				test(g.partner.base<5,"fusão sem recursão")
		elif g.extra>=0:
			batch+=1
			fusions+=1
			pairs[g.form*15+g.partner.form]=g
			test(g.partner.form in DNA.AFFINITY[g.form] and g.status.element!=g.partner.status.element,"par inválido")
		else:
			test(g.form/3==g.base and g.trait_id in DNA.FORMS[g.form][4],"forma inválida")
			solos[str(g.form)+g.trait_id]=g
		if i%5==4:
			test(batch==1,"lote "+str(i))
			batch=0
	print("Fusões ",fusions," variantes ",1000-fusions," perfis ",solos.size()," pares ",pairs.size())
	test(fusions==200 and summons.is_empty() and solos.size()==30 and pairs.size()>=25,"cobertura")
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
			neighbor.position=s.hero.position+Vector3(g.zone+.5,1.06,0)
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
		test(s.pose.clip==(s.hero.player.get_animation("death/Magic2H") if g.base==2 else s.LIB.get_animation(s.CLIPS[g.base])),"gesto")
		while not s.released: await physics_frame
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
		var expected=g.damage+g.bonus
		if g.has("form"):
			if g.trait_id=="chain": test(neighbor.damage==g.secondary,["salto",g.name,neighbor.damage])
			else: expected+=g.secondary*g.repeats
		if g.get("form")==14 and g.trait_id=="focus":
			test(neighbor.damage==g.damage,"borda sem bônus")
		if not visual: test(victim.damage==expected,[g.name,g.get("trait_id"),expected,victim.damage])
	await wait_steps(280 if not visual else 150)
	print("Falhas ",errors)
	quit(errors)
