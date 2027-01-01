extends SceneTree
const DNA=preload("res://skill_dna.gd")
const FX=preload("res://rites.gd")
var fails=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func frames(n):
	for i in n:await physics_frame
func run():
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var h=w.get_node("Hero")
	var a=w.get_node("Arena")
	var s=h.spells
	var e=a.enemies[0]
	var ally=a.allies[0]
	for bot in a.allies+a.enemies:
		bot.set_physics_process(false)
		bot.position=Vector3(20,0,-30)
	await frames(5)
	h.position=Vector3(0,0,25)
	e.position=h.position+Vector3.FORWARD*4.
	ally.position=h.position+Vector3.RIGHT*2.
	h.pad.target=e
	h.body.hp=200
	ally.body.hp=100
	e.body.hp=200
	for i in 4:
		var code=DNA.RITES+i
		s.codes.append(code)
		s.bar.show_book(code,i)
		s.bar.equip(i)
		s.bar.close_book()
		check(s.slots[i].code==code and FX.emblem(i).get_width()>0,"equipar "+s.slots[i].name)
		Input.action_press("spell_"+str(i+1))
		await frames(2)
		Input.action_release("spell_"+str(i+1))
		await frames(40)
		match i:
			0:check(h.body.hp==246 and ally.body.hp==146 and e.body.hp==200,"cura por equipe")
			1:
				h.body.hurt(55)
				check(h.body.hp==246 and ally.body.shield>0 and e.body.shield==0,"égide")
			2:check(e.body.hp==152,"caveira")
			3:check(e.body.hp==116 and h.body.hp==260,"ceifa")
	e.body.evading=true
	FX.cast(h,s.slots[2],h.body.global_position,e.body.global_position,16,"magic_targets",e.body)
	await frames(25)
	check(e.body.hp==116,"esquiva contra caveira")
	e.body.evading=false
	e.body.shield=1.
	FX.cast(h,s.slots[3],h.position,h.position,16,"magic_targets",null)
	check(h.body.hp==260 and e.body.hp==116,"sem roubo contra escudo")
	FX.cast(e,s.slots[0],e.position,h.position,16,"hero_hitbox",null)
	check(e.body.hp==208 and h.body.hp==260,"cura inimiga carregada")
	var rng=RandomNumberGenerator.new()
	var found={}
	for i in 1000:
		var g=DNA.decode(DNA.roll_drop(rng))
		if g.extra!=-1 or g.has("partner"):fails+=1
		if g.has("rite"):found[g.rite]=g.code
	check(found.size()==4,"quatro variantes sem fusões")
	s.save_path="user://rites_%s.cfg"%Time.get_ticks_usec()
	s.codes.append(found[2])
	s.set_slot(4,found[2])
	s.save_book()
	s.load_book()
	check(s.equipped[4]==found[2] and s.codes.size()==14,"save sem duplicação")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s.save_path))
	s.save_path=""
	quit(fails)
