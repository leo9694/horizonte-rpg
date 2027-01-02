extends SceneTree
const DNA=preload("res://skill_dna.gd")
var failures:=0
func check(ok,label):
	if not ok:
		print("FAIL ",label)
		failures+=1
func frames(n):
	for i in n:await physics_frame
func _initialize():call_deferred("run")
func run():
	change_scene_to_file("res://arena_match.tscn")
	await scene_changed
	var a=current_scene.get_node("Arena")
	var s=a.hero.spells
	var audio=a.sounds
	for bot in a.allies+a.enemies:bot.set_physics_process(false)
	await frames(5)
	var rng=RandomNumberGenerator.new()
	rng.seed=2383
	var seen={}
	for i in 500:
		var g=DNA.decode(DNA.roll_drop(rng))
		if seen.has(g.base):continue
		s.codes.append(g.code)
		s.set_slot(0,g.code)
		Input.action_press("spell_1")
		await frames(5)
		check(s.channeling and not audio.charge_voice,"toque curto")
		await frames(19)
		var voice=audio.charge_voice
		if not voice:
			quit(1)
			return
		seen[g.base]=voice.stream.resource_path
		check(voice.playing and voice.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,"loop")
		check(voice.stream.resource_path.ends_with("carga_"+audio.NAMES[g.base]+".wav"),"classe")
		var volume=voice.volume_db
		var pitch=voice.pitch_scale
		await frames(47)
		check(voice==audio.charge_voice and voice.volume_db>volume and voice.pitch_scale>pitch,"crescimento")
		Input.action_release("spell_1")
		await frames(2)
		check(not audio.charge_voice,"soltura")
		s.interrupt()
		s.remaining.fill(0.)
		await frames(2)
	check(seen.size()==7,"sete classes")
	Input.action_press("spell_1")
	await frames(25)
	var key=InputEventKey.new()
	key.keycode=KEY_F7
	key.pressed=true
	audio._input(key)
	await frames(4)
	check(not audio.charge_voice,"F7")
	audio._input(key)
	await frames(4)
	check(audio.charge_voice!=null,"retomada")
	await frames(ceili(s.max_charge*60))
	check(not audio.charge_voice and s.released and s.power==16,"disparo automático")
	Input.action_release("spell_1")
	s.interrupt()
	await frames(2)
	s.remaining.fill(0.)
	Input.action_press("spell_1")
	await frames(22)
	check(audio.charge_voice!=null,"nova carga")
	a.hero.body.hurt(9999)
	await frames(3)
	Input.action_release("spell_1")
	check(not audio.charge_voice and not s.casting,"morte")
	for v in audio.get_children():v.stop()
	OS.delay_msec(120)
	print("Classes ",seen.size()," Falhas ",failures)
	quit(failures)
