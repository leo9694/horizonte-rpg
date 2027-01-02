extends SceneTree
var failures:=0
func check(ok,label):
	if not ok:
		print("FAIL ",label)
		failures+=1
func _initialize():call_deferred("run")
func run():
	change_scene_to_file("res://arena_match.tscn")
	await scene_changed
	var arena=current_scene.get_node("Arena")
	for bot in arena.allies+arena.enemies:bot.set_physics_process(false)
	var sounds=arena.sounds
	var victim=arena.enemies[0].body
	victim.hp=10000
	victim.shield=1.
	victim.take_damage(65,true,Vector3.ZERO,0)
	victim.shield=0.
	victim.evading=true
	victim.take_damage(65,true,Vector3.ZERO,0)
	victim.evading=false
	victim.periodic_damage({"value":11,"from_player":true})
	victim.take_damage(70,false,Vector3.ZERO,1)
	sounds.impact(6,40,Vector3.ZERO)
	check(sounds.pending_hits.is_empty(),"bloqueio, esquiva, efeito periódico, IA e suporte")
	var seen={}
	for school in [0,1,2,3,4,7]:
		var volume=-100.
		for tier in 3:
			var amount=[27,28,60][tier]
			victim.take_damage(5,true,Vector3.ZERO,school)
			victim.take_damage(amount,true,Vector3.ZERO,school)
			await process_frame
			check(sounds.get_child_count()==1,"um impacto por classe no quadro")
			if sounds.get_child_count()==0:continue
			var v=sounds.get_child(0)
			check(v.playing and v.stream==sounds.impacts[school][tier],[school,tier])
			check(v.volume_db>volume and v.global_position==victim.global_position,"força e posição")
			volume=v.volume_db
			seen[v.stream.resource_path]=true
			v.stop()
			v.free()
	check(seen.size()==18,"18 sons")
	sounds.last_hits.clear()
	var fx=preload("res://variant_fx.gd").new()
	current_scene.add_child(fx)
	fx.g={"base":3}
	fx.hit_target(victim,61)
	await process_frame
	check(sounds.get_child_count()==1,"impacto procedural")
	fx.hit_target(victim,10)
	await process_frame
	check(sounds.get_child_count()==1,"limite da rajada")
	for school in [0,1,2,4,7]:sounds.impact(school,30+school,Vector3.ZERO)
	await process_frame
	check(sounds.get_children().filter(func(v):return not v.is_queued_for_deletion()).size()==3,"limite de vozes")
	await create_timer(1.3,true,false,true).timeout
	check(sounds.get_child_count()==0,"fim dos impactos")
	print("Impactos ",seen.size()," Falhas ",failures)
	quit(failures)
