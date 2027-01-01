extends SceneTree
const DNA=preload("res://skill_dna.gd")
const FX=preload("res://variant_fx.gd")
const RITE=preload("res://rites.gd")
func _initialize():call_deferred("run")
func run():
	var world=Node3D.new()
	root.add_child(world)
	current_scene=world
	var camera=Camera3D.new()
	world.add_child(camera)
	camera.position=Vector3(4,6,5)
	camera.make_current()
	await physics_frame
	var start=Vector3.UP*3.
	var target=start+Vector3.FORWARD*24.
	var samples={}
	for i in 300:
		var g=DNA.decode(DNA.SOLO+i)
		if g.base<2:samples[g.base]=g
	assert(samples.size()==2)
	for g in samples.values():
		var fx=FX.new()
		world.add_child(fx)
		fx.fire(g,start,start,target,1)
		var ball=fx.get_child(0)
		var n=0
		while is_instance_valid(ball) and n<240:
			await physics_frame
			n+=1
			if n==12:assert(is_equal_approx(start.distance_to(ball.position),g.velocity*.765*12./60.))
		var expected=24./(g.velocity*.765)
		print(g.name," 24 m em ",n/60.," s, previsto ",expected)
		assert(absf(n/60.-expected)<.035)
	var skull=RITE.new()
	world.add_child(skull)
	skull.gene=DNA.decode(DNA.RITES+2)
	skull.heading=Vector3.FORWARD
	skull.group="magic_targets"
	skull.position=start
	skull.set_physics_process(false)
	for i in 30:skull._physics_process(1./60.)
	assert(is_equal_approx(skull.position.distance_to(start),16.*.765*.5))
	print("OK velocidade e alcance dos projéteis")
	quit()
