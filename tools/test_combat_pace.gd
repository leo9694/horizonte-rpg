extends SceneTree
const DNA=preload("res://skill_dna.gd")
var fails=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func frames(n):
	for i in n:await physics_frame
func tap_b():
	for state in [true,false]:
		var e=InputEventJoypadButton.new()
		e.device=0
		e.button_index=JOY_BUTTON_B
		e.pressed=state
		Input.parse_input_event(e)
		Input.flush_buffered_events()
func run():
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var h=w.get_node("Hero")
	var s=h.spells
	var a=w.get_node("Arena")
	for bot in a.allies+a.enemies:bot.set_physics_process(false)
	for i in 5:
		if i not in s.codes:s.codes.append(i)
		s.set_slot(i,i)
	await frames(8)
	h.position=Vector3(0,0,40)
	h.camera_rig.rotation.y=0
	Input.action_press("spell_3")
	await frames(9)
	Input.action_press("spell_2")
	await frames(1)
	check(a.sounds.charge_voice!=null,"carga audível antes da esquiva")
	tap_b()
	await frames(1)
	check(a.sounds.charge_voice==null,"esquiva silencia a carga")
	check(h.dash_left>0 and h.dash_dir.z>.99 and not s.casting and s.pose.clip==null and not s.channeling and s.charges.is_empty() and s.aura==null and s.queued==-1 and s.remaining[2]==0,"B neutro interrompe a carga e limpa a fila sem recarga")
	Input.action_release("spell_2")
	Input.action_release("spell_3")
	await frames(30)
	check(not s.casting and s.cast_serial==1,"sem disparo atrasado")
	for i in 5:
		var key="spell_"+str(i+1)
		Input.action_press(key)
		await frames(1)
		if not s.casting:await frames(1)
		check(s.casting and s.slot==i, DNA.NAMES[i])
		Input.action_release(key)
		var n=1
		while not s.released and n<60:
			await frames(1)
			n+=1
		var prep=DNA.PREP[i]/s.slots[i].speed
		check(s.casting and s.released and absf(n/60.-prep)<.017 and is_equal_approx(s.remaining[i],s.slots[i].cooldown),"%s disparo %.3f s recarga %.2f s"%[DNA.NAMES[i],n/60.,s.remaining[i]])
		Input.action_press("right")
		tap_b()
		await frames(1)
		Input.action_release("right")
		check(h.dash_left>0 and h.dash_dir.x>.99 and not s.casting and s.pose.clip==null and s.remaining[i]>0,"esquiva após disparo mantém recarga")
		await frames(34)
	h.pad.target=a.enemies[0]
	h.pad.target.position=h.position+Vector3(8,0,0)
	h.stamina=0.
	Input.action_press("spell_1")
	await frames(3)
	tap_b()
	await frames(1)
	check(s.casting and h.dash_left==0,"sem stamina mantém ataque")
	h.stamina=100.
	tap_b()
	await frames(1)
	check(h.locked_roll and h.dash_dir.x<-.99 and not s.casting,"cancelamento com R3")
	Input.action_release("spell_1")
	for code in [DNA.SOLO+21,DNA.HYBRID+72]:
		var old=DNA.fuse(code) if code>=DNA.HYBRID else DNA.original_gene(code)
		var g=DNA.decode(code)
		check(is_equal_approx(g.speed,(DNA.BEAM_RATE if old.base==2 else DNA.CAST_RATE)*clampf(sqrt(old.speed/1.55),.84,1.16)) and is_equal_approx(g.cooldown,old.cooldown*.7) and g.damage==old.damage and g.channel==old.channel,"variante ou fusão ajustada uma vez")
	for voice in a.sounds.get_children():voice.stop()
	OS.delay_msec(120)
	quit(fails)
