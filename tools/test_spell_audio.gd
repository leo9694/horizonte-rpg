extends SceneTree
const DNA=preload("res://skill_dna.gd")
var failures=0
func check(value,label):
	if not value:
		failures+=1
		print("FAIL ",label)
func _initialize():call_deferred("run")
func run():
	change_scene_to_file("res://heron_match.tscn")
	await scene_changed
	var arena=current_scene.get_node("Arena")
	for bot in arena.allies+arena.enemies:bot.set_physics_process(false)
	var s=arena.sounds
	var rng=RandomNumberGenerator.new()
	rng.seed=155
	var clips={}
	for i in 500:
		var g=DNA.decode(DNA.roll_drop(rng))
		s.cast(g,Vector3.ZERO,1,true)
		var v=s.get_child(0)
		check(v.playing and v.stream.get_length()>.25,g.code)
		clips[v.stream.resource_path]=true
		v.free()
	check(clips.size()==21,"21 arquivos distintos")
	for i in 5:
		s.cast(DNA.decode(i),Vector3.RIGHT*2.,4,false)
		s.cast(DNA.decode(i),Vector3.RIGHT*2.,4,false)
	check(s.get_child_count()==4,"limite das IAs")
	for i in 3:s.cast(DNA.decode(i),Vector3.ZERO,16,true)
	check(s.get_child_count()==6,"prioridade do jogador")
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_F7
	s._input(key)
	await process_frame
	await process_frame
	s.cast(DNA.decode(1),Vector3.ZERO,1,true)
	check(s.get_child_count()==0,"silenciar")
	s._input(key)
	s.cast(DNA.decode(1),Vector3.ZERO,1,true)
	check(s.get_child_count()==1,"reativar")
	await create_timer(2.2,true,false,true).timeout
	check(s.get_child_count()==0,"liberar canais")
	print("Clipes ",clips.size()," Falhas ",failures)
	quit(failures)
