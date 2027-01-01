extends SceneTree
var fails=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func frames(n):
	for i in n:await physics_frame
func shot(name):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../.engine/vitals_"+name+".png")
func run():
	if DisplayServer.get_name()!="headless":
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(1280,720)
	change_scene_to_file("res://arena_match.tscn")
	await scene_changed
	var a=current_scene.get_node("Arena")
	for bot in a.allies+a.enemies:bot.set_physics_process(false)
	var h=a.hero
	var s=h.spells
	var bar=s.bar
	await frames(8)
	await shot("idle")
	check(bar.previous_level==Vector3(1,0,1),"repouso")
	Input.action_press("spell_1")
	await frames(roundi(s.slots[0].channel*37))
	h.body.hurt(150)
	h.stamina=40.
	await frames(3)
	await shot("hit")
	check(bar.previous_level.y>.5 and bar.previous_level.y<.75,"carga")
	check(is_equal_approx(bar.previous_level.x,2./3.) and bar.trailing_level.x==1. and bar.trailing_level.z==1.,"perda recente")
	Input.action_release("spell_1")
	await frames(48)
	check(bar.previous_level.y==0 and bar.previous_level.x==bar.trailing_level.x,"fim do rastro")
	h.body.hp=5
	h.stamina=1.
	bar.trailing_level=Vector3.ZERO
	await frames(2)
	await shot("low")
	check(bar.previous_level.x>0 and bar.previous_level.x<.02,"vida crítica")
	bar.pause_toggle()
	await frames(3)
	check(not bar.vitals.visible,"pausa")
	bar.pause_toggle()
	bar.show_book(s.codes[0],0)
	await frames(3)
	check(not bar.vitals.visible,"grimório")
	bar.close_book()
	h.body.hurt(500)
	await frames(3)
	check(not bar.vitals.visible,"morte")
	h.respawn_in=.02
	await frames(6)
	check(bar.vitals.visible and bar.previous_level==Vector3(1,0,1),"retorno")
	quit(fails)
