extends SceneTree
const DNA=preload("res://skill_dna.gd")
const P=preload("res://attack_pattern.gd")
const VFX=preload("res://variant_fx.gd")
const RITES=preload("res://rites.gd")
var fails=0
var visual=false
func check(ok,label):
	if not ok:
		print("FAIL ",label)
		fails+=1
func _initialize():call_deferred("run")
func frames(n):
	for i in n:await physics_frame
func shot(name):
	if not visual:return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../.engine/pattern_"+name+".png")
func run():
	visual=DisplayServer.get_name()!="headless"
	if visual:
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(960,540)
	var rng=RandomNumberGenerator.new()
	rng.seed=229
	var attacks={}
	var shapes={}
	var paths={}
	var hits={}
	var relay
	var skull
	var circular
	var mist
	var sweep
	for i in 10000:
		var g=DNA.decode(DNA.roll_drop(rng))
		check(g==DNA.decode(g.code) and g.extra==-1 and not g.has("partner"),"código")
		attacks[[g.base,g.pattern]]=g
		hits[[g.base,g.hit_mode]]=true
		if g.has("shape"):shapes[[g.shape,g.pattern]]=true
		if g.base in [0,1]:paths[[g.base,g.path_id]]=g
		if g.get("shape")==0 and g.hit_mode==1 and g.aspect==0:relay=g
		if g.get("shape")==4 and g.pattern==2:skull=g
		if g.get("shape")==5 and g.pattern==2:circular=g
		if g.get("shape")==7 and g.pattern==1 and g.pulses==5:mist=g
		if g.base==2 and g.pattern==1 and g.rhythm==0:sweep=g
	check(attacks.size()==21 and shapes.size()==24 and paths.size()==8 and hits.size()==21,"cobertura")
	check(not DNA.decode(DNA.SOLO+99).has("pattern") and not DNA.decode(DNA.RITE_DNA+98).has("pattern"),"compatibilidade")
	print("10 mil códigos, ",attacks.size()," pares de escola e padrão, ",shapes.size()," padrões de Luz e Escuridão")
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var h=w.get_node("Hero")
	var s=h.spells
	var a=w.get_node("Arena")
	var e=a.enemies[0]
	var ally=a.allies[0]
	for bot in a.allies+a.enemies:
		bot.set_physics_process(false)
		bot.position=Vector3(45,0,40)
	await frames(6)
	h.set_physics_process(false)
	h.position=Vector3(0,0,30)
	e.body.max_hp=99999
	e.body.hp=99999
	e.position=h.position+Vector3.FORWARD*10.
	var origin=h.body.global_position
	var aim=e.body.global_position
	var cam=Camera3D.new()
	w.add_child(cam)
	cam.make_current()
	cam.position=h.position+Vector3(7,4,2)
	cam.look_at(origin+Vector3.FORWARD*5.)
	for g in [mist,attacks[[0,2]],relay]:
		s.codes.append(g.code)
		s.bar.show_book(g.code,0)
		await shot("book"+str(g.base))
		s.bar.close_book()
	s.bar.hide()
	for base in [3,4]:
		for pattern in [1,2]:
			var g=attacks[[base,pattern]]
			e.opponent=h
			e.skills[0]=g
			e.next_slot=0
			e._begin_cast()
			check(e.warning.get_child_count()==3,"aviso triplo")
			for i in 3:
				check(e.warning.get_child(i).global_position.is_equal_approx(P.zone_center(g,e.global_position,e.mark,i,3)),"aviso alinhado")
			e._cancel()
			await frames(2)
	for key in paths:
		var g=paths[key]
		var mid=P.flight(g,origin,aim,.25,0.)
		check((mid.distance_to(origin.lerp(aim,.25))>.05)==(g.path_id!=0),"trajetória")
		check(P.flight(g,origin,aim,1.,0.)==aim,"destino")
	for key in attacks:
		var g=attacks[key]
		if g.base>4:continue
		e.position=h.position+Vector3.FORWARD*(3. if g.base==4 else 10.)
		e.body.clear_effects()
		var hp=e.body.hp
		var fx=VFX.new()
		w.add_child(fx)
		fx.fire(g,h.position,origin,e.body.global_position,1)
		await frames(12)
		if g.pattern==2:await shot("cast"+str(g.base))
		await frames(60)
		check(e.body.hp<hp,["acerto",key,g.mechanics])
		fx.queue_free()
		await frames(2)
	e.position=h.position+Vector3.FORWARD*10.
	e.body.hp=99999
	e.body.evading=true
	var volley=VFX.new()
	w.add_child(volley)
	volley.fire(sweep,h.position,origin,aim,16)
	await frames(32)
	check(e.body.hp==99999,"esquiva")
	e.body.evading=false
	ally.position=h.position+Vector3.RIGHT*(relay.radius+2.)
	ally.body.hp=50
	RITES.cast(h,relay,origin,aim,1,"magic_targets",e.body)
	await frames(3)
	check(ally.body.hp>50 and e.body.hp==99999,"salto da cura")
	RITES.cast(h,skull,origin,aim,1,"magic_targets",e.body)
	await frames(19)
	await shot("skulls")
	await frames(84)
	check(e.body.hp<99999,"caveiras convergentes")
	var initial=e.body.hp
	e.position=h.position+Vector3.BACK*2.
	RITES.cast(h,circular,origin,aim,1,"magic_targets",e.body)
	check(e.body.hp<initial,"giro completo")
	await frames(180)
	print("Falhas ",fails)
	# O mixer usa tempo real mesmo durante a simulação acelerada.
	for voice in a.sounds.get_children():voice.stop()
	OS.delay_msec(120)
	quit(fails)
