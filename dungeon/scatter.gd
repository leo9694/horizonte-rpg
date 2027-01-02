extends RefCounted
# A origem de cada sala é o plano de assentamento das lajes.
static var pebble:ArrayMesh
static func gravel(room,density,high):
	if not pebble:
		var stone=preload("kit.gd").new()
		stone.rng.seed=440
		stone.rubble(Vector3.ZERO,Vector3(1,.8,1),Color("715770"),6)
		pebble=stone.batch().mesh()
	var rng=RandomNumberGenerator.new()
	rng.seed=hash([room.seed,"gravel"])
	var matrices=[]
	var occupied=[]
	for i in int(room.radius*11*density):
		var a=rng.randf_range(-PI,PI)
		var clear_path=true
		for port in room.ports:
			if absf(angle_difference(a,port.angle))<port.half+.15:clear_path=false
		if not clear_path:continue
		var radius=room.radius-rng.randf_range(.61,2.21)
		var p=Vector3(sin(a)*radius,0,-cos(a)*radius)
		var s=rng.randf_range(.05,.24)
		for entry in occupied:
			if entry[0].distance_squared_to(p)<pow(entry[1]+s,2):clear_path=false;break
		if not clear_path:continue
		occupied.append([p,s])
		var basis=Basis(Vector3.UP,a*3.)
		matrices.append(Transform3D(basis.scaled(Vector3(s,s*.68,s*.76)),p))
	if not matrices:return null
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=pebble
	mm.instance_count=matrices.size()
	for i in matrices.size():mm.set_instance_transform(i,matrices[i])
	var node=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.position=room.pos
	node.visibility_range_end=31. if high else 19.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
