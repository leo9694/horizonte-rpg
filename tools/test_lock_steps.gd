extends SceneTree
var h
var min_gap=10.
var high=0.
var low=10.
var samples=0
var fails=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func sample():
	if not h.steps.active or h.steps.influence<.99:return
	var sk=h.spells.skeleton
	var l=sk.get_bone_global_pose(h.steps.legs[0][2]).origin
	var r=sk.get_bone_global_pose(h.steps.legs[1][2]).origin
	# No passo lateral o pé passa à frente do outro. Verifica a separação em 3D.
	min_gap=minf(min_gap,l.distance_to(r))
	high=maxf(high,l.y)
	low=minf(low,l.y)
	samples+=1
func frames(n):
	for i in n:await physics_frame
func run():
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	h=w.get_node("Hero")
	var a=w.get_node("Arena")
	for bot in a.allies+a.enemies:bot.set_physics_process(false)
	await frames(6)
	h.pad.target=a.enemies[0]
	h.pad.target.position=h.position+Vector3(0,0,-8)
	h.steps.modification_processed.connect(sample)
	var s=h.spells
	if 2 not in s.codes:s.codes.append(2)
	s.set_slot(2,2)
	for keys in [["right"],["left"],["back"],["right","back"],["left","forward"]]:
		for k in keys:Input.action_press(k)
		await frames(36)
		var toward=h.position.direction_to(h.pad.target.position)
		var v=h.locomotion.normalized()
		check(h.model.global_basis.z.dot(toward)>.99 and h.steps.active,str(keys)+" mirando")
		if keys.has("back"):check(v.dot(toward)<-.6,"recuo")
		if keys.has("right"):check(v.dot(toward.cross(Vector3.UP))>.6,"direita")
		if keys.has("left"):check(v.dot(toward.cross(Vector3.UP))<-.6,"esquerda")
		for k in keys:Input.action_release(k)
	print("passos ",samples," distância ",min_gap," alturas ",low," ",high)
	check(samples>20 and min_gap>.14 and high-low>.08,"passos alternados com tornozelos separados")
	Input.action_press("left")
	Input.action_press("spell_3")
	await frames(30)
	check(s.charges.size()==2 and s.pose.clip==s.LIB.get_animation("Direct2H01"),"feixe com duas mãos")
	Input.action_release("spell_3")
	await frames(50)
	Input.action_release("left")
	h.pad.target=null
	await frames(12)
	check(not h.steps.active,"retorno à movimentação livre")
	h.movement_audio.silence()
	for voice in a.sounds.get_children():voice.stop()
	OS.delay_msec(150)
	quit(fails)
