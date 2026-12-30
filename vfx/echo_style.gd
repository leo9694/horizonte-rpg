extends RefCounted
const V=preload("res://vfx/visuals.gd")
const SKIN=preload("res://vfx/echo.gdshader")
static var gem:Mesh
static var halo:Mesh

# Um lote de cristais por miniatura. A silhueta identifica a função mesmo à distância.
static func dress(e,model):
	var rng:=RandomNumberGenerator.new()
	rng.seed=e.gene.code*37+e.role*11+e.index
	var color:Color=e.tint
	var edge:Color=e.gene.partner.color if e.gene.has("partner") else color.lightened(.56)
	var family:=0
	match e.element:
		"lava","meteoro","fogo","cinza","plasma","choque":family=1
		"granizo","neve","gelo","terra":family=2
		"água","vida":family=3
	var mat=V.material(SKIN,{"tint":color,"edge":edge,"phase":rng.randf()*TAU,"family":family})
	for part in model.find_children("*","MeshInstance3D",true,false):
		part.material_override=mat
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not gem:
		var crystal=SphereMesh.new()
		crystal.radial_segments=5
		crystal.rings=1
		crystal.height=1.
		crystal.radius=.5
		gem=crystal
		var ring=TorusMesh.new()
		ring.inner_radius=.164
		ring.outer_radius=.189
		ring.rings=24
		ring.ring_segments=6
		halo=ring
	var shards:=MultiMeshInstance3D.new()
	shards.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.add_child(shards)
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=gem
	shards.multimesh=batch
	var bright:=StandardMaterial3D.new()
	bright.albedo_color=color.lerp(edge,.28)
	bright.emission_enabled=true
	bright.emission=color
	bright.emission_energy_multiplier=.34
	shards.material_override=bright
	var n:=rng.randi_range(3,5)
	var size:=rng.randf_range(.9,1.12)
	match e.role:
		0: # Coroa de focos em órbita
			batch.instance_count=n+1
			for i in n+1:
				var a:=TAU*i/(n+1)
				var pos:=Vector3(cos(a)*.23,1.06+.045*cos(a*2.),sin(a)*.23)
				add_gem(batch,i,pos,0.,Vector3(.085,.18,.085)*size)
			var tw=shards.create_tween().set_loops()
			tw.tween_property(shards,"rotation:y",TAU,2.7).from(0.)
		1: # Espinhos inclinados e núcleo nas costas
			batch.instance_count=7
			add_gem(batch,0,Vector3(0,.65,-.16),0.,Vector3(.32,.42,.32)*size)
			for i in 6:
				var side:=1. if i%2==0 else -1.
				var row:=floorf(i*.5)
				add_gem(batch,i,Vector3(side*(.14+.045*row),.86-.09*row,-.11),-side*(.45+.44*row),Vector3(.115,.39,.115)*size)
			V.glyph(e,V.FLAME,Vector3(0,.74,-.24),.5,color,false,.4,.19)
		2: # Asas em leque e auréola
			batch.instance_count=n*2
			for i in n*2:
				var side:=1. if i%2==0 else -1.
				var f:=floorf(i*.5)/(n-1.)
				add_gem(batch,i,Vector3(side*(.30+.07*f),.81-.25*f,-.14),-side*(.67+1.35*f),Vector3(.115,.62-.28*f,.075)*size)
			V.mesh(e,halo,bright,Vector3.UP*1.12)
	var art=V.SEAL
	if family==2:art=V.FROST
	elif family==3:art=V.RING
	elif family==1:art=V.WAVE
	V.glyph(e,art,Vector3.UP*.035,1.15,color,true,1.5)

static func add_gem(batch:MultiMesh,i:int,at:Vector3,angle:float,dimensions:Vector3):
	batch.set_instance_transform(i,Transform3D(Basis(Vector3.BACK,angle).scaled_local(dimensions),at))
