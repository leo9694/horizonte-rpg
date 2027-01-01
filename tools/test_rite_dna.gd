extends SceneTree
const DNA=preload("res://skill_dna.gd")
const FX=preload("res://rites.gd")
var fails=0
func check(ok,label):
	if not ok:
		print("FAIL ",label)
		fails+=1
func _initialize():call_deferred("run")
func run():
	var rng=RandomNumberGenerator.new()
	rng.seed=413
	var samples={}
	for i in 10000:
		var g=DNA.decode(DNA.roll_drop(rng))
		check(g.extra==-1 and not g.has("partner"),g.code)
		if not g.has("shape"):continue
		check(g==DNA.decode(g.code),"DNA")
		check((g.base==DNA.LIGHT)==(g.aspect<3) and (g.shape<4)==(g.base==DNA.LIGHT),"escola")
		if g.base==DNA.LIGHT:
			check(g.damage==0 and g.aspect in [0,1,2] and g.rite in [DNA.Rite.MIRACLE,DNA.Rite.AEGIS],"Luz exclusivamente de suporte")
		samples[[g.shape,g.aspect,g.mode]]=g
	print("Combinações ",samples.size())
	check(samples.size()==48,"variedade")
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var h=w.get_node("Hero")
	var a=w.get_node("Arena")
	var e=a.enemies[0]
	var ally=a.allies[0]
	for bot in a.allies+a.enemies:
		bot.set_physics_process(false)
		bot.position=Vector3(30,0,-30)
	for i in 6:await physics_frame
	h.set_physics_process(false)
	h.position=Vector3(0,0,28)
	e.position=h.position+Vector3.FORWARD*3.
	ally.position=h.position+Vector3.RIGHT
	for g in samples.values():
		for actor in [h,e,ally]:
			actor.body.clear_effects()
			actor.body.hp=180
			actor.body.shield=0.
		h.body.hp=340
		ally.body.hp=90
		h.spells.codes.append(g.code)
		h.spells.set_slot(0,g.code)
		check(FX.emblem(g.icon).get_width()>0,g.name)
		FX.cast(h,g,h.body.global_position,e.body.global_position,1,"magic_targets",e.body)
		for i in (10 if g.shape==DNA.Shape.SCYTHE else 28):await physics_frame
		var label=[g.name,g.mode]
		if g.base==DNA.LIGHT:
			check(e.body.hp==180 and e.body.shield==0. and e.body.active.is_empty(),label)
			match g.aspect:
				0:check(ally.body.hp>90,label)
				1:check(ally.body.shield>0.,label)
				2:
					ally.body.hurt(50)
					check(ally.body.hp>40,label)
		else:
			check(e.body.hp<180 and ally.body.hp==90,label)
			match g.aspect:
				3:check(h.body.hp>340,label)
				4:check(e.body.exposure>0.,label)
				5:
					var old=e.body.hp
					e.body.tick(.51)
					check(e.body.hp<old,label)
		if g.pulses>1:
			var prev=e.body.hp
			for i in ceili(65.*g.interval*(g.pulses-1))+4:await physics_frame
			if g.base==DNA.DARK:check(e.body.hp<prev,label)
			else:check(e.body.hp==prev,["pulsos aliados não atingem adversários",label])
		for i in 40:await physics_frame
	print("Falhas ",fails)
	quit(fails)
