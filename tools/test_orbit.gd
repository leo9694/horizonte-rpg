extends SceneTree
var fails=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func frames(n):
	for i in n:await physics_frame
func run():
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var h=w.get_node("Hero")
	var a=w.get_node("Arena")
	for bot in a.allies+a.enemies:bot.set_physics_process(false)
	await frames(6)
	var t=a.enemies[0]
	t.position=Vector3(0,0,40)
	h.pad.target=t
	h.position=t.position+Vector3.BACK*2.
	await frames(16)
	check(h.camera.position.z>5.5,"câmera afastada")
	Input.action_press("right")
	var turn=0.
	var facing=1.
	for i in 180:
		var yaw=h.camera_rig.rotation.y
		await physics_frame
		turn=maxf(turn,absf(angle_difference(yaw,h.camera_rig.rotation.y)))
		facing=minf(facing,h.model.global_basis.z.dot(h.position.direction_to(t.position)))
	Input.action_release("right")
	await frames(6)
	var d=h.position.distance_to(t.position)
	check(absf(d-2.)<.03,"raio lateral %.3f m"%d)
	check(facing>.995,"alinhamento %.4f"%facing)
	Input.action_press("forward")
	await frames(46)
	d=h.position.distance_to(t.position)
	check(d>=.9 and d<1.5,"distância de aproximação %.2f"%d)
	check(h.player.current_animation=="move/Idle","não corre parado no alvo")
	Input.action_press("right")
	h.sprinting=true
	for i in 75:
		var yaw=h.camera_rig.rotation.y
		await physics_frame
		turn=maxf(turn,absf(angle_difference(yaw,h.camera_rig.rotation.y)))
	check(turn<.075,"giro máximo por quadro %.2f graus"%rad_to_deg(turn))
	Input.action_release("right")
	Input.action_release("forward")
	await frames(10)
	var start=h.position
	var next=a.enemies[1]
	next.position=start+Vector3.RIGHT*6.
	h.pad.target=next
	await frames(20)
	check(h.position.distance_to(start)<.01 and h.model.global_basis.z.dot(Vector3.RIGHT)>.99,"troca de alvo parado")
	Input.action_press("back")
	await frames(12)
	Input.action_release("back")
	check(h.position.x<start.x-.8,"recuo relativo ao novo alvo")
	quit(fails)
