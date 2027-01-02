extends Node3D
const Layout=preload("layout.gd")
const Builder=preload("builder.gd")
@export var dungeon_seed:int=1
@export var layout_options:Dictionary={}
var cfg={"decorate":true,"density":1.,"humidity":0.,"damage":0.,"quality":1,"particles":true,"light":1.22,"budget_ms":3.}
var map
var loaded={}
var pending={}
var atmosphere=preload("atmosphere.gd").new()
var epoch=0
var started=0
var elapsed=0
var last_safe=0
var navigation={}
var contact
var shape_cache={}
var sectors_root=Node3D.new()
var hero
@onready var sounds=preload("res://spell_audio.gd").new()
@onready var projectiles=preload("res://projectile_audio.gd").new()
var debug
var distance_update=0.
var queue=[]
var mesh_cache={}
var distant_shell=[]
var collision_view=false

func _ready():
	hero=$Hero
	for audio in [sounds,projectiles]:
		audio.process_mode=Node.PROCESS_MODE_PAUSABLE
		add_child(audio)
	process_physics_priority=10
	hero.process_mode=Node.PROCESS_MODE_PAUSABLE
	process_mode=Node.PROCESS_MODE_ALWAYS
	atmosphere.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(sectors_root)
	add_child(atmosphere)
	atmosphere.setup(cfg)
	contact=MeshInstance3D.new()
	contact.mesh=PlaneMesh.new()
	contact.mesh.size=Vector2(1.83,1.83)
	contact.material_override=atmosphere.mats[7]
	add_child(contact)
	var lake=preload("lake.gd").new()
	for key in lake.create():
		var mesh=MeshInstance3D.new()
		mesh.mesh=lake.batches[key].mesh()
		mesh.material_override=atmosphere.mats[key]
		distant_shell.append(mesh)
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh)
	# A abóbada do lago também limita o voo em áreas sem corredor.
	var boundary=StaticBody3D.new()
	add_child(boundary)
	for pair in [[Vector3(57,15.,5),Vector3(167,2,210)],[Vector3(135,5,0),Vector3(3,27,222)],[Vector3(-136,5,0),Vector3(3,27,222)],[Vector3(0,5,-285),Vector3(280,27,3)],[Vector3(0,5,116),Vector3(280,27,3)]]:
		var hit=CollisionShape3D.new()
		hit.shape=BoxShape3D.new()
		hit.shape.size=pair[1]
		hit.position=pair[0]
		boundary.add_child(hit)
	regenerate(dungeon_seed)
	debug=preload("debug.gd").new()
	add_child(debug)

func regenerate(value):
	var next=Layout.new().build(value,layout_options)
	if next.errors:
		push_warning(str(next.errors))
		return
	epoch+=1
	mesh_cache.clear()
	started=Time.get_ticks_usec()
	elapsed=0
	dungeon_seed=value
	map=next
	$Arena.populate(map)
	navigation.clear()
	for node in sectors_root.get_children():node.free()
	loaded.clear()
	queue.clear()
	atmosphere.apply()
	teleport(0)
func teleport(id):
	var room=map.find_room(id)
	if room==null:return
	last_safe=id
	hero.pad.target=null
	if not loaded.has(id):
		install(id,Builder.new().build(room,cfg,cfg.quality))
	hero.flight.reset()
	hero.position=room.pos+Vector3(0,.23,6. if id==0 else (room.radius*.46))
	hero.velocity=Vector3.ZERO
	hero.locomotion=Vector3.ZERO
	hero.camera_rig.rotation=Vector3(-.085,0,0)
	hero.model.rotation.y=PI
	hero.reset_physics_interpolation()
	refresh(hero.position)
func focus():
	if $Flight.active and $Flight.free_camera:return $Flight.drone.global_position
	return hero.position

func refresh(p):
	queue.clear()
	# Os interiores fechados ocultam o lago; manter vistas abertas pelos portais.
	var enclosed=false
	for room in map.rooms:
		if room.region=="Catacumbas" and room.pos.distance_to(p)<room.radius and room.id not in [0,12]:
			enclosed=true
			break
	for mesh in distant_shell:mesh.visible=not enclosed
	var lair=map.find_room(18)
	var inside=(p-lair.pos).slide(Vector3.UP).length()<lair.radius-4.
	if inside:
		for mesh in distant_shell:mesh.hide()
	var reach=[42.,57.,75.][cfg.quality]
	for s in map.sectors:
		var extent=s.get("radius",s.get("length",0.)*.5)
		var d=p.distance_to(s.center)-extent
		var near_hero=hero.position.distance_to(s.center)-extent<18.
		if loaded.has(s.id):
			loaded[s.id].node.visible=not inside or s.id==18 or s.get("a")==18 or s.get("b")==18
		if d>reach and not near_hero:
			if d>reach+13. and loaded.has(s.id):
				loaded[s.id].node.queue_free()
				loaded.erase(s.id)
			continue
		if inside and not near_hero and s.id!=18 and s.id not in lair.neighbors and s.get("a")!=18 and s.get("b")!=18:continue
		var lod=cfg.quality if near_hero or d<24. else 0
		if s.id==18:lod=cfg.quality
		if pending.has(s.id):continue
		if loaded.has(s.id) and loaded[s.id].lod>=lod:continue
		queue.append([s,lod,d if not near_hero else d-30.])
	queue.sort_custom(func(a,b):return a[2]<b[2])
func _process(delta):
	var p=focus()
	distance_update-=delta
	if distance_update<=0.:
		refresh(p)
		distance_update=.29
	var tick=Time.get_ticks_usec()
	for id in pending.keys():
		var job=pending[id]
		if not WorkerThreadPool.is_task_completed(job.task):continue
		WorkerThreadPool.wait_for_task_completion(job.task)
		pending.erase(id)
		if job.epoch==epoch and not job.result.is_empty():
			if not loaded.has(id) or loaded[id].lod<job.result.lod:install(id,job.result)
		if Time.get_ticks_usec()-tick>cfg.budget_ms*1000.:break
	while pending.size()<2 and queue:
		var entry=queue.pop_front()
		var s=entry[0]
		if pending.has(s.id):continue
		var job={"epoch":epoch,"result":{}}
		var options=cfg.duplicate()
		if mesh_cache.has(s.id) and mesh_cache[s.id].lod>=entry[1]:
			install(s.id,mesh_cache[s.id])
			break
		var work=func():job.result=Builder.new().build(s,options,entry[1])
		job.task=WorkerThreadPool.add_task(work,false,"Catacumbas")
		pending[s.id]=job
	if not elapsed and not pending and not queue:elapsed=(Time.get_ticks_usec()-started)/1000.
	atmosphere.update(p,loaded,delta)

func install(id,data):
	if loaded.has(id):loaded[id].node.free()
	if not data.has("meshes"):
		data.meshes={}
		data.mats={}
		for key in data.arrays:
			var mesh=ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data.arrays[key])
			data.meshes[key]=mesh
		data.erase("arrays")
	mesh_cache[id]=data
	if mesh_cache.size()>12:mesh_cache.erase(mesh_cache.keys()[0])
	var node=Node3D.new()
	node.name="Sector_%s"%id
	sectors_root.add_child(node)
	for key in data.meshes:
		var m=data.meshes[key]
		var part=MeshInstance3D.new()
		part.mesh=m
		var mode=key%10
		if not data.mats.has(mode):
			data.mats[mode]=atmosphere.lit_material(mode,data.lights) if mode in [0,2] else atmosphere.mats[mode]
		part.material_override=data.mats[mode]
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key>=10:part.visibility_range_end=50.
		node.add_child(part)
	if id<100 and cfg.decorate and data.lod>0:
		var gravel=preload("scatter.gd").gravel(map.find_room(id),cfg.density,data.lod==2)
		if gravel:
			gravel.material_override=data.mats[0]
			node.add_child(gravel)
	var body=StaticBody3D.new()
	node.add_child(body)
	for shape in data.shapes:
		var size=shape[1]
		if not shape_cache.has(size):
			var resource
			if size is Vector2:
				resource=CylinderShape3D.new()
				resource.radius=size.x
				resource.height=size.y
			else:
				resource=BoxShape3D.new()
				resource.size=size
			if shape_cache.size()<700:shape_cache[size]=resource
			else:shape_cache={size:resource}
		var hit=CollisionShape3D.new()
		hit.transform=shape[0]
		hit.shape=shape_cache[size]
		if shape[2]:hit.set_meta("decor",true)
		body.add_child(hit)
	loaded[id]={"node":node,"lights":data.lights,"effects":data.effects,"lod":data.lod,"count":data.count}
	if id<100:
		navigation[id]=data.shapes
	if collision_view:show_shapes(node)

func show_shapes(node):
	var lines=MeshInstance3D.new()
	lines.name="Wire"
	var mesh=ImmediateMesh.new()
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("33ff99")
	mat.no_depth_test=true
	mesh.surface_begin(Mesh.PRIMITIVE_LINES,mat)
	for hit in node.find_children("*","CollisionShape3D",true,false):
		var shape=hit.shape
		var n=24 if shape is CylinderShape3D else 4
		var h=shape.height if n==24 else shape.size.y
		var p=[]
		for i in n:
			var a=TAU*(i+.5)/n
			if n==24:p.append(Vector3(cos(a),0,sin(a))*shape.radius)
			else:p.append(Vector3(sign(cos(a)),0,sign(sin(a)))*shape.size*.5)
		for i in n:
			var y=Vector3.UP*h*.5
			for q in [p[i]-y,p[i]+y,p[i]+y,p[i-1]+y,p[i]-y,p[i-1]-y]:mesh.surface_add_vertex(hit.transform*q)
	mesh.surface_end()
	lines.mesh=mesh
	node.add_child(lines)

func _physics_process(_delta):
	if get_tree().paused or not is_instance_valid(hero):return
	if hero.position.y< -5. or absf(hero.position.x)>146. or hero.position.z>125. or hero.position.z< -290.:
		teleport(last_safe)
	for room in map.rooms:
		if hero.position.distance_squared_to(room.pos)<room.radius*room.radius*.55:last_safe=room.id
	var foot=hero.position+Vector3.UP*.26
	var ground=PhysicsRayQueryParameters3D.create(foot,foot-Vector3.UP*3.,1,[hero.get_rid()])
	var landing=get_world_3d().direct_space_state.intersect_ray(ground)
	contact.visible=not landing.is_empty() and hero.visible
	if contact.visible:
		contact.position=landing.position+Vector3.UP*.049
		contact.basis=Basis(Quaternion(Vector3.UP,landing.normal))

func _exit_tree():
	for job in pending.values():WorkerThreadPool.wait_for_task_completion(job.task)
