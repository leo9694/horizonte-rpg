extends Node3D
const DNA=preload("preset.gd")
const Floor=preload("sanctuary_floor.gd")
const Valley=preload("valley.gd")
const Palace=preload("architecture.gd")
const Herons=preload("herons.gd")
const SAVE="user://solar_sanctuary.tres"
static var cache={}
var dna=DNA.new()
var stats={}
var materials=[]
var elapsed=0
var noise:ImageTexture
static var paint_cache={}

func _ready():
	if ResourceLoader.exists(SAVE):dna=ResourceLoader.load(SAVE,"",ResourceLoader.CACHE_MODE_IGNORE)
	for level in ["LOW","MEDIUM","HIGH"]:
		if OS.get_cmdline_user_args().has(level):dna.quality=["LOW","MEDIUM","HIGH"].find(level)
	generate()
	var particles=CPUParticles3D.new()
	particles.name="Folhas"
	particles.amount=32
	particles.lifetime=9.
	particles.preprocess=4.
	particles.position=Vector3(0,13,0)
	particles.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents=Vector3(20,2,20)
	particles.direction=Vector3(1,-1,0)
	particles.initial_velocity_min=.5
	particles.initial_velocity_max=2.
	particles.gravity=Vector3(0,-.32,.13)
	particles.angular_velocity_max=135.
	particles.angular_velocity_min=-95.
	var leaf=QuadMesh.new()
	leaf.size=Vector2(.13,.068)
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("ff8120")
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	leaf.material=mat
	particles.mesh=leaf
	add_child(particles)
	_spray()

func _spray():
	var foam=CPUParticles3D.new()
	foam.emitting=dna.quality>0
	foam.name="Spray"
	foam.amount=64
	foam.lifetime=2.8
	foam.preprocess=2.8
	foam.position=Vector3(0,13,-48)
	foam.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	foam.emission_box_extents=Vector3(4.5,.42,.8)
	foam.direction=Vector3(0,-1,1)
	foam.initial_velocity_min=1.
	foam.initial_velocity_max=3.
	foam.gravity=Vector3(0,-8.,1.)
	var drop=QuadMesh.new()
	drop.size=Vector2(.058,.15)
	var white=StandardMaterial3D.new()
	white.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color=Color("defaff")
	white.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	drop.material=white
	foam.mesh=drop
	add_child(foam)

func lighting():
	var env=get_node("../Daylight")
	env.environment=env.environment.duplicate(false)
	var e=env.environment
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		e.sky=Sky.new()
		e.sky.radiance_size=Sky.RADIANCE_SIZE_64
		var sky_mat=ShaderMaterial.new()
		sky_mat.shader=preload("sky.gdshader")
		sky_mat.set_shader_parameter("cloud",noise)
		e.sky.sky_material=sky_mat
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("b6c4fa")
	e.ambient_light_energy=.58
	e.fog_density=.0032
	e.fog_light_color=Color("a8dafa")
	e.fog_sky_affect=.24
	var sun=get_node("../Sun")
	sun.rotation_degrees=Vector3(-49,-32,0)
	sun.light_energy=.89
	sun.directional_shadow_max_distance=54.
	sun.shadow_blur=1.4

func palette():
	if paint_cache.get("id")==[dna.key("paint"),dna.wind]:
		noise=paint_cache.noise
		materials=paint_cache.materials
		lighting()
		return
	var fn=FastNoiseLite.new()
	fn.seed=dna.key("paint")%2147483647
	fn.frequency=.023
	fn.fractal_octaves=5
	var img=fn.get_seamless_image(384,384)
	img.generate_mipmaps()
	noise=ImageTexture.create_from_image(img)
	materials=[]
	for i in 6:
		var mat=ShaderMaterial.new()
		mat.shader=preload("paint.gdshader")
		mat.set_shader_parameter("kind",i)
		mat.set_shader_parameter("wash",noise)
		mat.set_shader_parameter("wind",dna.wind)
		materials.append(mat)
	paint_cache={"id":[dna.key("paint"),dna.wind],"noise":noise,"materials":materials}
	lighting()

func batches(part):
	var rng=dna.random(part)
	var results=[]
	match part:
		"floor","mosaic":
			var g=Floor.new()
			if part=="floor":g.build(rng)
			else:g.emblem(rng)
			results.append([g.mesh(),0 if part=="floor" else 1])
		"herons":
			var g=Herons.new()
			g.quality=dna.quality
			g.plume=rng.randf_range(.9,1.1)
			for s in [-1,1]:g.build(s)
			results.append([g.mesh(),0])
		"arches":
			var g=Palace.new()
			g.quality=dna.quality
			g.build(rng,dna.stand_degrees)
			results=[[g.mesh(),0],[g.trim.mesh(),1],[g.fabric.mesh(),2]]
		"mountains","garden","falls":
			var g=Valley.new()
			g.quality=dna.quality
			if part=="mountains":
				g.mountains(rng)
				results=[[g.mesh(),5]]
			elif part=="falls":
				g.falls(rng)
				results=[[g.water.mesh(),4]]
			else:
				g.garden(rng)
				results=[[g.green.mesh(),3],[g.wood.mesh(),5],[g.mesh(),0]]
				var flowers=MultiMesh.new()
				flowers.transform_format=MultiMesh.TRANSFORM_3D
				flowers.mesh=g.flower_mesh()
				flowers.instance_count=g.flowers.size()
				for i in g.flowers.size():flowers.set_instance_transform(i,g.flowers[i])
				results.append([flowers,3])
				var sectors={}
				for entry in g.crowns:
					var p=entry[0].origin
					var id=floori(atan2(p.x,p.z)*6./PI)
					if not sectors.has(id):sectors[id]=[]
					sectors[id].append(entry)
				var shape=Valley.new()
				shape.oval(Vector3.ZERO,Vector3.ONE,Color.WHITE,0.,4+dna.quality)
				var crown=shape.mesh()
				for items in sectors.values():
					var cluster=MultiMesh.new()
					cluster.transform_format=MultiMesh.TRANSFORM_3D
					cluster.use_colors=true
					cluster.mesh=crown
					cluster.instance_count=items.size()
					for j in items.size():
						cluster.set_instance_transform(j,items[j][0])
						cluster.set_instance_color(j,items[j][1])
					results.append([cluster,3])
			if part=="mountains":
				var leaves=MultiMesh.new()
				var shape=Valley.new()
				var tint=Color("6eaa57")
				shape.oval(Vector3.ZERO,Vector3(1.35,1.,1.),tint,.3,4)
				leaves.transform_format=MultiMesh.TRANSFORM_3D
				leaves.use_colors=true
				leaves.mesh=shape.mesh()
				leaves.instance_count=g.leaves.size()
				for j in g.leaves.size():
					var tr=g.leaves[j]
					leaves.set_instance_transform(j,tr)
					leaves.set_instance_color(j,Color.WHITE.darkened(rng.randf()*.37))
				results.append([leaves,3])

	return results

func generate(only=""):
	var start=Time.get_ticks_usec()
	if has_node("Spray"):$Spray.emitting=dna.quality>0
	if materials.is_empty() or only=="paint" or (only=="" and paint_cache.get("id")!=[dna.key("paint"),dna.wind]):
		palette()
		stats["paint"]=roundi((Time.get_ticks_usec()-start)/1000.)
		for group in get_children():
			for obj in group.get_children():
				if obj.has_meta("kind"):obj.material_override=materials[obj.get_meta("kind")]
	for part in DNA.PARTS:
		if part=="paint" or (not only.is_empty() and only!=part):continue
		var t=Time.get_ticks_usec()
		var old=get_node_or_null(part)
		if old:old.free()
		var group=Node3D.new()
		group.name=part
		add_child(group)
		var key=[dna.key(part),dna.quality,dna.stand_degrees]
		if not cache.has(part) or cache[part][0]!=key:cache[part]=[key,batches(part)]
		for pair in cache[part][1]:
			var obj
			if pair[0] is MultiMesh:
				obj=MultiMeshInstance3D.new()
				obj.multimesh=pair[0]
			else:
				obj=MeshInstance3D.new()
				obj.mesh=pair[0]
			obj.material_override=materials[pair[1]]
			obj.set_meta("kind",pair[1])
			if part in ["mountains","falls","mosaic","floor"] or (part=="garden" and dna.quality==0):obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			group.add_child(obj)
		stats[part]=roundi((Time.get_ticks_usec()-t)/1000.)
	elapsed=roundi((Time.get_ticks_usec()-start)/1000.)
