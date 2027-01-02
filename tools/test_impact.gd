extends SceneTree

var failures:=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:failures+=1
func wait_real(seconds):
	await create_timer(seconds,true,false,true).timeout
func run():
	var visual=DisplayServer.get_name()!="headless"
	if visual:
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(960,540)
	change_scene_to_file("res://arena_match.tscn")
	await scene_changed
	await physics_frame
	var a=current_scene.get_node("Arena")
	var h=a.hero
	var feedback=a.feedback
	for bot in a.enemies+a.allies:bot.set_physics_process(false)
	var b=a.enemies[0].body
	var c=a.enemies[1].body
	await wait_real(.28)
	b.take_damage(33,false)
	b.evading=true
	b.take_damage(70)
	b.evading=false
	b.shield=1.
	b.take_damage(30)
	b.shield=0.
	b.periodic_damage({"value":12,"from_player":true})
	await process_frame
	check(feedback.pending==-1 and h.shake_amount==0.,"ignora bloqueio, esquiva, aliados e dano periódico")
	b.take_damage(12)
	await process_frame
	if feedback.pending>=0:await process_frame
	check(not feedback.stopping and h.shake_amount>0.,"leve sem pausa")
	await wait_real(.17)
	h.camera_shake=false
	b.take_damage(35)
	await process_frame
	if feedback.pending>=0:await process_frame
	check(feedback.stopping and Engine.time_scale<.1 and h.shake_amount==0.,"médio e tremor desativado")
	h.spells.bar.show_book(-1,0)
	await wait_real(.1)
	check(paused and Engine.time_scale==1.,"restaura velocidade com grimório aberto")
	h.spells.bar.close_book()
	h.camera_shake=true
	for i in 24:await physics_frame
	b.take_damage(30)
	c.take_damage(80)
	await process_frame
	if feedback.pending>=0:await process_frame
	check(feedback.stopping and h.shake_amount>.018,"área usa só o maior impacto")
	c.take_damage(62)
	await wait_real(.10)
	check(not feedback.stopping and Engine.time_scale==1.,"rajada sem pausas acumuladas")
	for i in 22:await physics_frame
	c.hp=5
	c.take_damage(6)
	await process_frame
	if feedback.pending>=0:await process_frame
	check(feedback.stopping and h.shake_amount>.018,"finalização")
	check(feedback.get_child_count()==0,"sem reprodutores de áudio")
	var flight=current_scene.get_node("Flight")
	flight.start()
	await wait_real(.10)
	check(Engine.time_scale==0. and flight.active,"voo durante impacto")
	flight.finish()
	check(Engine.time_scale==1. and not feedback.stopping,"retorno sem câmera lenta")
	for i in 22:await physics_frame
	feedback.register_hit(80,false)
	await process_frame
	if feedback.pending>=0:await process_frame
	check(feedback.stopping,"novo impacto antes da troca")
	current_scene.queue_free()
	await process_frame
	await process_frame
	check(Engine.time_scale==1.,"troca de cena")
	await wait_real(.15)
	print("Falhas ",failures)
	quit(failures)
