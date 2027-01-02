extends SceneTree
var issues=[]
var w
var query=PhysicsShapeQueryParameters3D.new()
var samples=0
var max_step=0.
var contacts=0
func _initialize():call_deferred("run")
func clear(p):
	samples+=1
	query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*1.05)
	return w.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func corridor(edge):
	var state=w.get_world_3d().direct_space_state
	var prev=Vector3.INF
	for j in range(1,edge.points.size()):
		var a=edge.points[j-1]
		var b=edge.points[j]
		var n=ceili(a.distance_to(b)/.39)
		for i in n+1:
			var p=a.lerp(b,float(i)/n)
			var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.35,p-Vector3.UP*.42,1,[w.hero.get_rid()])
			var hit=state.intersect_ray(ray)
			if not hit or not clear(p):
				issues.append([edge.a,edge.b,p,"obstrução" if hit else "vão"])
				return
			if prev.is_finite():max_step=maxf(max_step,absf(hit.position.y-prev.y))
			prev=hit.position

func support():
	# Comparar as bases dos volumes decorativos à altura do piso físico local.
	for item in w.loaded.values():
		for body in item.node.get_children():
			if not body is StaticBody3D:continue
			var floor_shapes=[]
			for shape in body.get_children():
				if (shape.shape is CylinderShape3D and shape.shape.radius>=3. and shape.shape.height<1.) or (shape.shape is BoxShape3D and shape.shape.size.x>=3. and shape.shape.size.y<=.5):
					floor_shapes.append(shape)
			for shape in body.get_children():
				if not shape.shape is BoxShape3D:continue
				var size=shape.shape.size
				if not shape.has_meta("decor") and not (size.x>=.6 and size.x<2.95 and size.z>=.6 and size.y>=.76 and size.y<=2.):continue
				var base=shape.transform*(Vector3.DOWN*size.y*.5)
				var distance=INF
				for floor_shape in floor_shapes:
					var local=floor_shape.transform.affine_inverse()*base
					var height=floor_shape.shape.height if floor_shape.shape is CylinderShape3D else floor_shape.shape.size.y
					if floor_shape.shape is BoxShape3D and (absf(local.z)>floor_shape.shape.size.z*.5+.08 or absf(local.x)>floor_shape.shape.size.x*.5+.08):continue
					if floor_shape.shape is CylinderShape3D and Vector2(local.x,local.z).length()>floor_shape.shape.radius:continue
					distance=minf(distance,absf(local.y-height*.5))
				contacts+=1
				if distance>.18:issues.append(["apoio",item.node.name,base,distance])

func check_room(room):
	var walk={}
	var count=ceili(room.radius/.68)
	for x in range(-count,count+1):
		for z in range(-count,count+1):
			var key=Vector2i(x,z)
			var delta=Vector3(x*.68,0,z*.68)
			if delta.length()>room.radius-.46:continue
			if clear(room.pos+delta):walk[key]=room.pos+delta
	var visited={}
	var queue=[]
	var start=room.pos+Vector3.BACK*room.radius*.46
	for key in walk:
		if walk[key].distance_to(start)<.94:
			queue.append(key)
			visited[key]=true
	var k=0
	while k<queue.size():
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var key=queue[k]+d
			if walk.has(key) and not visited.has(key):
				visited[key]=true
				queue.append(key)
		k+=1
	for port in room.ports:
		var closest=INF
		for key in visited:closest=minf(closest,walk[key].distance_to(port.end))
		if closest>1.15:issues.append([room.id,port.edge,"porta",closest])

func run():
	change_scene_to_file("res://dungeon/vale.tscn")
	await scene_changed
	w=current_scene
	if OS.get_cmdline_user_args().size():w.regenerate(int(OS.get_cmdline_user_args()[0]))
	var h=w.hero
	var cap=CapsuleShape3D.new()
	cap.height=1.8
	cap.radius=.31
	query.shape=cap
	query.collision_mask=1
	query.exclude=[h.get_rid()]
	for i in 15:await physics_frame
	var start=h.position
	Input.action_press("forward")
	for i in 32:await physics_frame
	Input.action_release("forward")
	if start.distance_to(h.position)<1. or not h.is_on_floor():issues.append("W")
	if h.camera.position.length()>=h.zoom+.5:issues.append("câmera")
	w.set_process(false)
	h.set_physics_process(false)
	for sector in w.map.sectors:
		if not w.loaded.has(sector.id):w.install(sector.id,w.Builder.new().build(sector,w.cfg,1))
		if sector.id%5==0:await physics_frame
	for i in 3:await physics_frame
	for e in w.map.links:corridor(e)
	for r in w.map.rooms:check_room(r)
	support()
	print("Apoios ",contacts)
	print("Amostras ",samples," maior variação ",max_step," falhas ",issues.size()," ",issues.slice(0,12))
	quit(issues.size())
