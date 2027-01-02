extends SceneTree
var fails=0
var visual=false
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func tap(key):
	for down in [true,false]:
		var e=InputEventJoypadButton.new()
		e.button_index=key
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
func frames(n):
	for i in n:await physics_frame
func shot(name):
	if visual:
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../.engine/arena_"+name+".png")
func run():
	visual=DisplayServer.get_name()!="headless"
	if visual:
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(960,540)
	change_scene_to_file("res://menu.tscn")
	await scene_changed
	await frames(4)
	tap(JOY_BUTTON_DPAD_DOWN)
	if not OS.get_cmdline_user_args().has("--garcas"):tap(JOY_BUTTON_DPAD_UP)
	await shot("menu")
	tap(JOY_BUTTON_A)
	await scene_changed
	var a=current_scene.get_node("Arena")
	check(a.circular==OS.get_cmdline_user_args().has("--garcas"),"arena escolhida no controle")
	var h=a.hero
	var s=h.spells
	var bar=s.bar
	var old=s.codes.duplicate()
	check(s.arena_match and a.enemies.size()==3 and a.allies.size()==2,"3x3")
	check(s.codes.size()==5 and s.equipped==s.codes and s.save_path=="" and not s.reset_book(),"cinco equipadas sem reserva")
	check(a.started and h.is_physics_processing() and s.is_physics_processing(),"início imediato")
	await frames(3)
	check((a.allies+a.enemies).all(func(bot):return bot.chasing),"IA ativa sem entrada do jogador")
	await shot("start")
	tap(JOY_BUTTON_BACK)
	await shot("book")
	await frames(12)
	check(bar.opened and paused,"pausa no grimório")
	tap(JOY_BUTTON_B)
	for bot in a.allies+a.enemies:bot.set_physics_process(false)
	var foe=a.enemies[2]
	foe.position=h.position+Vector3.RIGHT*4.
	foe.body.hurt(999)
	check(s.codes.size()==5 and a.drops.is_empty(),"aguarda morte")
	await foe.anim.animation_finished
	check(a.drops.size()==1 and s.codes.size()==5,"orbe após morte")
	h.position=a.drops[0].node.global_position
	await frames(6)
	check(s.codes.size()==6 and a.drops.is_empty(),"coleta")
	await frames(ceili(a.RESPAWN_SECONDS * Engine.physics_ticks_per_second))
	check(a.enemies.size()==3,"respawn do terceiro rival")
	while s.codes.size()<47:
		var code=s.DNA.roll_drop(a.rng)
		if code not in s.codes:s.codes.append(code)
	var equipped=s.equipped.duplicate()
	tap(JOY_BUTTON_BACK)
	check(bar.selected==bar.listing[0] and bar.page==0,"abre no maior dano")
	for i in range(1,bar.listing.size()):
		check(bar.gene(bar.listing[i-1]).damage>=bar.gene(bar.listing[i]).damage,"dano decrescente")
	check(s.equipped==equipped,"atalhos preservados")
	await shot("grid")
	tap(JOY_BUTTON_DPAD_DOWN)
	check(bar.selected==bar.listing[7] and bar.tile(0).size==Vector2(57,57),"colunas e tamanho")
	for i in 5:tap(JOY_BUTTON_DPAD_DOWN)
	check(bar.page==1 and bar.selected==bar.listing[42],"segunda página")
	tap(JOY_BUTTON_A)
	var choice=bar.selected
	tap(JOY_BUTTON_A)
	check(choice in s.equipped,"equipar")
	tap(JOY_BUTTON_B)
	tap(JOY_BUTTON_START)
	tap(JOY_BUTTON_DPAD_DOWN)
	tap(JOY_BUTTON_DPAD_DOWN)
	tap(JOY_BUTTON_A)
	tap(JOY_BUTTON_DPAD_DOWN)
	tap(JOY_BUTTON_A)
	await scene_changed
	check(current_scene.name=="Menu" and not paused,"voltar ao menu")
	tap(JOY_BUTTON_A)
	await scene_changed
	var fresh=current_scene.get_node("Hero/Spells")
	check(fresh.codes.size()==5 and fresh.codes!=old and fresh.loot.is_empty(),"nova partida limpa")
	await frames(4)
	var bots=fresh.hero.get_parent().get_node("Arena").enemies.duplicate()
	check(bots.size()==3 and bots.all(func(b):return b.chasing),"três adversários em combate")
	await frames(300)
	check(bots.any(func(b):return is_instance_valid(b) and b.cast_serial>0),"ataques automáticos")
	print("Falhas ",fails)
	# Libera os canais antes de encerrar o mixer, inclusive com --fixed-fps.
	var final_arena=current_scene.get_node("Arena")
	final_arena.projectiles.silence()
	for voice in final_arena.sounds.get_children():voice.stop()
	for bot in final_arena.enemies+final_arena.allies:
		bot.movement_audio.silence()
		bot.charge_audio.stop()
	OS.delay_msec(120)
	quit(fails)
