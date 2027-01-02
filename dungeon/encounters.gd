extends "res://arena.gd"
const Sentinel=preload("sentinel.gd")
var boss
var boss_defeated=false
var boss_level=0
var rewarded=false
var roster=[]
var active_rooms={}
var scan=0.
var world
const Smith=preload("bone_smith.gd")
var bind_points:Dictionary
var forging={}

func _exit_tree():
	finish_jobs()

func finish_jobs():
	for job in forging.values():
		if job.task>=0:WorkerThreadPool.wait_for_task_completion(job.task)
	forging.clear()

func prepare_room(entry,distance):
	for data in entry.pack:
		var id=data.id
		if forging.has(id):
			var job=forging[id]
			if job.task>=0 and WorkerThreadPool.is_task_completed(job.task):
				WorkerThreadPool.wait_for_task_completion(job.task)
				job.task=-1
			if distance>24. and job.task<0:forging.erase(id)
		elif distance<18. and data.hp!=0 and id not in active_rooms.get(entry.room.id,[]):
			var smith=Smith.new()
			var task=WorkerThreadPool.add_task(smith.prepare.bind(bind_points,data.kind,data.seed),false,"Ossada")
			forging[id]={"task":task,"smith":smith}


func _ready():
	world=get_parent()
	var source=preload("res://assets/UAL.glb").instantiate()
	bind_points=Smith.bind_points(source.get_node("Armature/Skeleton3D"))
	source.free()
	sounds.free()
	projectiles.free()
	add_child(feedback)
	started=true
	rng.randomize()

func reset_boss():
	if is_instance_valid(boss):
		boss.set_physics_process(false)
		boss.remove()
	boss=null

func spawn_boss():
	var room=world.map.find_room(18)
	boss=preload("boss/varkhoss.gd").new()
	boss.setup(self,room,room.difficulty if boss_level<=0 else boss_level)

func reward_boss(pos,genes):
	if rewarded:return
	rewarded=true
	var entry={"code":genes[world.dungeon_seed%genes.size()].code,"position":pos}
	spells.loot.append(entry)
	show_drop(entry)
	spells.save_book()

func populate(layout):
	reset_boss()
	boss_defeated=false
	rewarded=false
	finish_jobs()
	spawn_at=layout.find_room(0).pos+Vector3(0,.23,6.)
	sounds=world.sounds
	projectiles=world.projectiles
	hero.pad.target=null
	for child in get_children():
		if child is Sentinel:child.queue_free()
	for item in drops:item.node.queue_free()
	spells.loot.clear()
	drops.clear()
	enemies.clear()
	active_rooms.clear()
	roster.clear()
	var serial=0
	for room in layout.rooms:
		if room.name=="Descanso":continue
		if room.type=="BossRoom":
			serial+=4 # Preserva as variantes das salas seguintes.
			continue
		var pack=[]
		var count=2 if room.id==0 else (4 if room.name=="Miniboss" else 3+room.id%2)
		for j in count:
			var kind=posmod(serial+layout.key-1,Sentinel.TITLES.size())
			var identity=room.id*8+j
			pack.append({"id":identity,"kind":kind,"seed":int(layout.key)*1024+identity,"hp":-1,"slot":j})
			serial+=1
		roster.append({"room":room,"pack":pack})
		if room.id==0:prepare_room(roster.back(),0.)
	scan=0.

func outside(p:Vector3)->bool:
	return absf(p.x)>144. or p.z>124. or p.z< -289.

func choose_target(bot):
	if hero.body.hp<=0 or hero.body.shield>0:return null
	if hero.position.distance_to(bot.home)>18.:return null
	if not clear_path(bot.body.global_position,hero.body.global_position):return null
	return hero

func clear_path(a,b):
	var ray=PhysicsRayQueryParameters3D.create(a,b,1,[hero.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func safe_point(room,slot):
	var space=get_world_3d().direct_space_state
	var q=PhysicsShapeQueryParameters3D.new()
	q.shape=CapsuleShape3D.new()
	q.shape.height=1.86
	q.shape.radius=.39
	q.collision_mask=3
	for i in 32:
		var point=room.encounters[slot]
		if room.id==0:point=room.pos+Vector3(-3.2 if slot==0 else 3.2,0,-2.8)
		if i:point=room.pos+Vector3.RIGHT.rotated(Vector3.UP,slot*PI*.5+i*2.4)*room.radius*(.28+.11*(i%4))
		var ray=PhysicsRayQueryParameters3D.create(point+Vector3.UP*.8,point-Vector3.UP*.8,1,[hero.get_rid()])
		var ground=space.intersect_ray(ray)
		if not ground or ground.normal.y<.8:continue
		q.transform=Transform3D(Basis.IDENTITY,ground.position+Vector3.UP*1.02)
		if space.intersect_shape(q,1).is_empty():return ground.position+Vector3.UP*.04
	return Vector3.INF

func bring(room,data):
	var p=safe_point(room,data.slot)
	if not p.is_finite():return false
	var bot=preload("sentinel.tscn").instantiate()
	bot.arena=self
	bot.number=data.id+1
	bot.position=p
	bot.smith=forging[data.id].smith
	forging.erase(data.id)
	bot.configure(data,room)
	add_child(bot)
	bot.body.player_hit.connect(spells.bar.damage_number.bind(bot))
	bot.body.direct_player_hit.connect(feedback.register_hit)
	bot.body.spell_impact.connect(sounds.impact)
	enemies.append(bot)
	return true

func _physics_process(delta):
	super(delta)
	scan-=delta
	if scan>0.:return
	scan=.16
	var lair=world.map.find_room(18)
	if not boss_defeated and not is_instance_valid(boss) and hero.position.distance_to(lair.pos)<lair.radius+24. and world.loaded.has(18):
		spawn_boss()
	for entry in roster:
		var room=entry.room
		var d=hero.position.distance_to(room.pos)-room.radius
		prepare_room(entry,d)
		if d>18. and active_rooms.has(room.id):
			for bot in enemies.duplicate():
				if bot.room_id!=room.id:continue
				if hero.pad.target==bot:hero.pad.target=null
				bot.record.hp=bot.body.hp
				enemies.erase(bot)
				bot.queue_free()
			active_rooms.erase(room.id)
		if d>11. or not world.loaded.has(room.id):continue
		if not active_rooms.has(room.id):active_rooms[room.id]=[]
		for data in entry.pack:
			if data.hp==0 or data.id in active_rooms[room.id]:continue
			if not forging.has(data.id) or forging[data.id].task>=0:
				scan=0.
				continue
			if bring(room,data):
				active_rooms[room.id].append(data.id)
				return

func defeat(bot):
	bot.record.hp=0
	enemies.erase(bot)
	if hero.pad.target==bot:hero.pad.lock_nearest(hero)
	var magic=not bot.skills.is_empty()
	if rng.randf()>(.75 if magic else .34):return
	var code=bot.skills[rng.randi_range(0,bot.skills.size()-1)].code if magic else DNA.roll_drop(rng)
	var pos=bot.global_position
	var ray=PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.65,pos-Vector3.UP*4.,1,[hero.get_rid()])
	var floor_hit=get_world_3d().direct_space_state.intersect_ray(ray)
	if floor_hit:pos=floor_hit.position
	var item={"code":code,"position":pos}
	bot.anim.animation_finished.connect(_drop_after_death.bind(item,bot.rig),CONNECT_ONE_SHOT)
