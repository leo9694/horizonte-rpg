extends SceneTree
var errors:=0
func _initialize():
	call_deferred("run")

func run():
	var w=load("res://world.tscn").instantiate()
	w.get_node("Arena").free()
	root.add_child(w)
	current_scene=w
	var hero=w.get_node("Hero")
	hero.set_process_input(false)
	for hz in [60,30,120]:
		Engine.physics_ticks_per_second=hz
		for test in [["água",42,.4],["pulso",16,.7],["água",14,1.]]:
			hero.position=Vector3.ZERO
			hero.velocity=Vector3.ZERO
			hero.body.clear_effects()
			for i in 5: await physics_frame
			hero.body.apply_status({"element":test[0],"intensity":test[1],"duration":test[2]},Vector3(0,0,2))
			for i in hz*2:await physics_frame
			var travel=abs(hero.position.z)
			print(hz," Hz ",test[0]," esperado ",test[1]*.1," medido ",snapped(travel,.001)," velocidade final ",hero.velocity.z)
			if abs(travel-test[1]*.1)>.02 or abs(hero.velocity.z)>.01: errors+=1
	print("Falhas ",errors)
	quit(errors)
