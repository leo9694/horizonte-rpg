extends SceneTree
func _initialize():call_deferred("run")
func run():
	change_scene_to_file("res://dungeon/vale.tscn")
	await scene_changed
	var w=current_scene
	var a=w.get_node("Arena")
	var count=0
	var errors=0
	var skins={}
	var magi=0
	for entry in a.roster:
		w.teleport(entry.room.id)
		w.hero.body.shield=4.
		# O relógio acelerado não avança o tempo real das tarefas da malha.
		for i in 130:
			if a.active_rooms.get(entry.room.id,[]).size()==entry.pack.size():break
			OS.delay_msec(2)
			await physics_frame
		for i in 14:await physics_frame
		var actual=0
		for e in a.enemies:
			if e.room_id!=entry.room.id:continue
			actual+=1
			var mesh=e.rig.get_node("Ossada").mesh
			var signature=hash(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
			if skins.has(signature) or not e.is_on_floor():
				print("FAIL posição ou malha ",e.number," ",e.position)
				errors+=1
			skins[signature]=true
			if e.SCHOOLS[e.kind]>=0:
				magi+=1
				if e.skills.size()!=2 or e.skills[0].base!=e.SCHOOLS[e.kind]:errors+=1
		if actual!=entry.pack.size():
			print("FAIL sala ",entry.room.id," ",actual,"/",entry.pack.size())
			errors+=1
		count+=actual
	print("Total ",count," malhas ",skins.size()," magos ",magi," falhas ",errors)
	quit(errors)
