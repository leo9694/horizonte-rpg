extends SceneTree
const DNA=preload("res://skill_dna.gd")
func _initialize():call_deferred("run")
func run():
	change_scene_to_file("res://arena_match.tscn")
	await scene_changed
	var h=current_scene.get_node("Arena").hero
	var s=h.spells
	var rng=RandomNumberGenerator.new()
	rng.seed=1293
	var times=[[],[],[],[],[],[],[],[]]
	for i in 5000:
		var g=DNA.decode(DNA.roll_drop(rng))
		times[g.base].append(DNA.PREP[g.base]/g.speed)
	for i in times.size():
		var arr=times[i]
		if i==5:continue
		assert(not arr.is_empty())
		arr.sort()
		assert(arr.front()>=.26 and arr.back()<=.72)
		print(DNA.NAMES[i]," %.3f / %.3f / %.3f"%[arr.front(),arr[arr.size()/2],arr.back()])
	for bot in current_scene.get_node("Arena").allies+current_scene.get_node("Arena").enemies:
		bot.set_physics_process(false)
		bot.position=Vector3(60.,0.,60.)
	await physics_frame
	var seen=[]
	while seen.size()<7:
		var code=DNA.roll_drop(rng)
		var g=DNA.decode(code)
		if g.base in seen:continue
		seen.append(g.base)
		if code not in s.codes:s.codes.append(code)
		s.set_slot(0,code)
		s.remaining[0]=0.
		s._start(0)
		var n=0
		while not s.released and n<60:
			await physics_frame
			n+=1
		assert(s.released and absf(n/60.-s.bar.cast_time(g))<.017)
		while s.casting and n<100:
			await physics_frame
			n+=1
		assert(not s.casting)
	print("OK disparos e grimório nas sete escolas")
	quit()
