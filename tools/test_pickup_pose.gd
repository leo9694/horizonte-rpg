extends SceneTree
var fails=0
var samples=0
var worst=0.
var spells
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func frames(n):
	for i in n:await physics_frame
func measure():
	if not spells.casting or spells.released or spells.pose.time<.17:return
	var sk=spells.skeleton
	var head=sk.find_bone("Head")
	if head<0:return
	var pose=sk.global_transform*sk.get_bone_global_pose(head)
	var angle=rad_to_deg(pose.basis.z.angle_to(pose.origin.direction_to(spells.aim_mark)))
	worst=maxf(angle,worst)
	samples+=1
func run():
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var h=w.get_node("Hero")
	var a=w.get_node("Arena")
	spells=h.spells
	for bot in a.allies+a.enemies:bot.set_physics_process(false)
	await frames(6)
	var path="user://pickup_pad_%s.cfg"%Time.get_ticks_usec()
	spells.save_path=path
	var foe=a.enemies[0]
	foe.position=h.position+Vector3(1,0,0)
	foe.body.hurt(999)
	var before=spells.codes.size()
	await frames(245)
	check(spells.codes.size()==before and spells.loot.is_empty() and a.drops.is_empty(),"sem coleta durante a queda")
	await foe.anim.animation_finished
	var code=a.drops[0].entry.code
	check(spells.codes.size()==before,"orbe aparece antes da coleta")
	await frames(4)
	check(spells.codes.has(code) and a.drops.is_empty() and spells.loot.is_empty(),"coleta automática de inimigo")
	h.position=Vector3.ZERO
	await frames(5)
	spells.load_book()
	check(spells.codes.has(code) and not w.has_node("Core"),"coleta salva e centro livre")
	spells.save_path=""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	spells.pose.modification_processed.connect(measure)
	h.pad.target=a.enemies[0]
	h.pad.target.position=h.position+Vector3(6,0,4)
	Input.action_press("left")
	Input.action_press("spell_2")
	await frames(21)
	check(h.model.global_basis.z.dot(h.global_position.direction_to(h.pad.target.global_position))>.98,"personagem voltado ao alvo atrás durante deslocamento")
	Input.action_release("left")
	Input.action_release("spell_2")
	await frames(55)
	h.pad.target=null
	h.camera_rig.rotation=Vector3(-.08,0,0)
	Input.action_press("spell_1")
	await frames(24)
	Input.action_release("spell_1")
	await frames(42)
	if spells.skeleton.find_bone("spine_01")>=0:
		print("Amostras ",samples," pior ângulo ",worst)
		check(samples>20 and worst<6.,"rosto acompanha a mira livre e travada")
	print("Falhas ",fails)
	quit(fails)
