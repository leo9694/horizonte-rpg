extends SceneTree
const DNA=preload("res://skill_dna.gd")
const FX=preload("res://variant_fx.gd")
var capture=AudioEffectCapture.new()
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:
		failures+=1
		print("FAIL ",label)
func frames(n):
	for i in n:await physics_frame
func energy():
	var result=Vector2.ZERO
	for frame in capture.get_buffer(capture.get_frames_available()):result+=frame*frame
	return result
func run():
	capture.buffer_length=2.
	AudioServer.add_bus_effect(0,capture)
	for path in ["res://arena_match.tscn","res://heron_match.tscn"]:
		change_scene_to_file(path)
		await scene_changed
		var a=current_scene.get_node("Arena")
		var manager=a.projectiles
		for bot in a.allies+a.enemies:
			bot.set_physics_process(false)
			bot.position=Vector3(0,0,16)
		a.hero.set_physics_process(false)
		a.hero.position=Vector3.ZERO
		a.hero.camera_rig.rotation=Vector3.ZERO
		a.hero.reset_physics_interpolation()
		await frames(10)
		var code=DNA.SOLO
		while DNA.decode(code).base!=0:code+=1
		var g=DNA.decode(code)
		g.velocity=15./DNA.PROJECTILE_SCALE
		var fx=FX.new()
		current_scene.add_child(fx)
		fx.target_group="hero_hitbox"
		var start=Vector3(-12,1.5,-2.5)
		capture.clear_buffer()
		fx.fire(g,start,start,start+Vector3.RIGHT*24,1)
		await frames(30)
		var left=energy()
		var f=manager.flights.values()[0]
		check(f.voice.pitch_scale>1. and f.voice.global_position.distance_to(f.node.global_position)<.3,"aproximação")
		await frames(36)
		var center=energy()
		check(f.voice.pitch_scale<1.,"afastamento")
		await frames(31)
		var right=energy()
		print(path," ",left," ",center," ",right)
		check(left.x>left.y*2. and right.y>right.x*2.,"estéreo")
		check(center.length()>left.length() and center.length()>right.length(),"passagem próxima")
		await frames(3)
		check(manager.flights.is_empty() and manager.get_child_count()==0,"fim da trajetória")
		var shots=[]
		for i in 12:
			var n=Node3D.new()
			current_scene.add_child(n)
			n.position=Vector3(i-6,1,-5)
			shots.append(n)
			manager.follow(n,[0,1,3,6,7][i%5],"hero_hitbox" if i==11 else "magic_targets")
		await frames(5)
		check(manager.get_child_count()==6 and manager.flights[shots[11].get_instance_id()].voice!=null,"limite e prioridade")
		var key=InputEventKey.new()
		key.keycode=KEY_F7
		key.pressed=true
		a.sounds._input(key)
		await frames(4)
		check(manager.get_child_count()==0,"F7")
		a.sounds._input(key)
		await frames(4)
		check(manager.get_child_count()==6,"reativação")
		for n in shots:n.queue_free()
		await frames(12)
		check(manager.flights.is_empty(),"limpeza")
	AudioServer.remove_bus_effect(0,0)
	print("Falhas ",failures)
	quit(failures)
