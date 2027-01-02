extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:failures+=1
func frames(n):
	for i in n:await physics_frame
func tap(key):
	for pressed in [true,false]:
		var ev=InputEventKey.new()
		ev.keycode=key
		ev.pressed=pressed
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
func run():
	change_scene_to_file("res://menu.tscn")
	await scene_changed
	await frames(4)
	tap(KEY_DOWN)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	await scene_changed
	await frames(45)
	var w=current_scene
	check(w.get_meta("dungeon",false) and w.map.rooms.size()==34,"Catacumbas pelo menu")
	var h=w.hero
	var s=h.spells
	check(h.is_on_floor() and s.codes.size()==5,"piso e grimório")
	var code=s.DNA.SOLO
	while s.DNA.decode(code).base!=0:code+=1
	s.codes.append(code)
	s.set_slot(0,code)
	tap(KEY_F4)
	await frames(2)
	check(paused and w.get_node("Flight").active,"exploração")
	tap(KEY_F4)
	await frames(2)
	check(h.global_position.is_finite() and h.velocity.is_finite(),"posição após F4")
	tap(KEY_F8)
	await frames(2)
	check(paused,"mapa")
	tap(KEY_F8)
	await frames(2)
	Input.action_press("flight_toggle")
	await frames(2)
	Input.action_release("flight_toggle")
	await frames(20)
	check(h.flight.flying,"voo")
	Input.action_press("spell_1")
	await frames(28)
	check(w.sounds.charge_voice!=null and w.sounds.charge_voice.playing,"carga em voo")
	Input.action_release("spell_1")
	await frames(18)
	check(s.released and not w.projectiles.flights.is_empty(),"projétil em voo")
	tap(KEY_F7)
	await frames(3)
	check(w.sounds.muted and w.projectiles.get_child_count()==0,"F7")
	tap(KEY_F7)
	await frames(120)
	check(w.projectiles.flights.is_empty(),"fim do disparo")
	print("Falhas ",failures)
	quit(failures)
