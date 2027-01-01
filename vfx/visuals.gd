extends RefCounted

const GLYPH = preload("res://vfx/glyph.gdshader")
const MOTES = preload("res://vfx/motes.gdshader")
const REFRACT = preload("res://vfx/refraction.gdshader")
const RIBBON = preload("res://vfx/ribbon.gdshader")
static var FIRE:Texture2D = preload("res://vfx/art.gd").make("FIRE")
static var FLAME:Texture2D = preload("res://vfx/art.gd").make("FLAME")
static var FROST:Texture2D = preload("res://vfx/art.gd").make("FROST")
static var ICE:Texture2D = preload("res://vfx/art.gd").make("ICE")
static var SEAL:Texture2D = preload("res://vfx/art.gd").make("SEAL")
static var RING:Texture2D = preload("res://vfx/art.gd").make("RING")
static var WAVE:Texture2D = preload("res://vfx/art.gd").make("WAVE")
static var SMOKE:Texture2D = preload("res://vfx/art.gd").make("SMOKE")
static var STAR:Texture2D = preload("res://vfx/art.gd").make("STAR")
static var ARC:Texture2D = preload("res://vfx/art.gd").make("ARC")
static var BURN:Texture2D = preload("res://vfx/art.gd").make("BURN")
static var SHIELD:Texture2D = preload("res://vfx/art.gd").make("SHIELD")
static var CONE:Texture2D = preload("res://vfx/art.gd").make("CONE")
static var reduced := false
static var quad := QuadMesh.new()
static var batches := {}
static var annulus: ArrayMesh

# Evita sombrear o centro vazio e os cantos transparentes das ondas.
static func ring_mesh() -> ArrayMesh:
	if annulus: return annulus
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 64:
		for v in [0,1,2,2,1,3]:
			var a:float=TAU*(i+(v>>1))/64.
			var p:=Vector2(cos(a),sin(a))*(.5 if v%2 else .29)
			surface.set_uv(Vector2(.5+p.x,.5-p.y))
			surface.add_vertex(Vector3(p.x,p.y,0.))
	annulus=surface.commit()
	return annulus

static func material(shader:Shader,params:Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=shader
	for key in params: mat.set_shader_parameter(key,params[key])
	return mat

static func mesh(parent:Node,geo:Mesh,mat:Material,at:Vector3) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=geo
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position=at
	return node

static func glyph(parent,art,at:Vector3,size:float,tint:Color,flat=false,spin=0.0,turbulence=0.0,opacity=1.0,halo=0.0) -> MeshInstance3D:
	var mat=material(GLYPH,{"art":art,"tint":tint,"opacity":opacity,"spin":spin,"turbulence":turbulence,"billboard":not flat,"halo":halo,"fire":art==FIRE,"flare":art==STAR})
	var node=mesh(parent,ring_mesh() if flat and art in [WAVE,RING] else quad,mat,at)
	if flat: node.rotation.x=-PI/2
	node.scale=Vector3.ONE*size
	return node

static func fade(node,duration:float,grow:float,opacity=1.0,rise=0.0):
	var tw=node.create_tween().set_parallel()
	tw.tween_property(node,"scale",node.scale*grow,duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node.material_override,"shader_parameter/opacity",0.,duration*.77).from(float(opacity)).set_delay(duration*.23)
	if rise>0: tw.tween_property(node,"position:y",node.position.y+rise,duration)
	tw.chain().tween_callback(node.queue_free)

static func distortion(parent,at:Vector3,size:float,wave:bool,duration:float):
	if reduced: return
	var mat=material(REFRACT,{"power":0.007 if wave else 0.004,"wave":wave})
	mat.render_priority=-10
	var node=mesh(parent,ring_mesh() if wave else quad,mat,at)
	node.scale=Vector3.ONE*size
	if wave: node.rotation.x=-PI/2
	else: node.global_basis=parent.get_viewport().get_camera_3d().global_basis.scaled(Vector3.ONE*size)
	var tw=node.create_tween().set_parallel()
	tw.tween_property(mat,"shader_parameter/power",0.,duration)
	tw.tween_property(node,"scale",node.scale*(4.0 if wave else 1.35),duration)
	tw.chain().tween_callback(node.queue_free)

# Um único lote de quadriláteros para todas as faíscas de cada emissor.
static func motes(parent,at:Vector3,tint:Color,style:int,count:int,radius:float,duration=0.) -> MultiMeshInstance3D:
	if reduced: count=maxi(6,count/2)
	if not batches.has(count):
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=quad
		batch.instance_count=count
		for i in count: batch.set_instance_transform(i,Transform3D.IDENTITY)
		batches[count]=batch
	var node:=MultiMeshInstance3D.new()
	node.multimesh=batches[count]
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb=AABB(Vector3.ONE*(-radius-3),Vector3.ONE*(2*radius+6))
	var mat=material(MOTES,{"tint":tint,"radius":radius,"style":style,"seed":randf()*111.,"phase":0.0})
	node.material_override=mat
	parent.add_child(node)
	node.position=at
	if duration>0:
		var tw=node.create_tween()
		tw.tween_property(mat,"shader_parameter/phase",1.,duration)
		tw.tween_callback(node.queue_free)
	return node

static func flash(parent,at:Vector3,tint:Color,radius:float,energy:float,duration:float):
	if reduced: return
	var lamp:=OmniLight3D.new()
	parent.add_child(lamp)
	lamp.position=at
	lamp.omni_range=radius
	lamp.light_color=tint
	lamp.light_energy=energy
	var tw=lamp.create_tween()
	tw.tween_property(lamp,"light_energy",0.,duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(lamp.queue_free)

# Faixas orientadas para a câmera, inclusive os ramos de uma descarga.
static func ribbon(parent,paths:Array,tint:Color,kind:String) -> MeshInstance3D:
	var geo:=ImmediateMesh.new()
	var eye:Vector3=parent.to_local(parent.get_viewport().get_camera_3d().global_position)
	geo.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for path in paths:
		var points:PackedVector3Array=path[0]
		var width:float=path[1]
		var prev:=Vector3.ZERO
		for i in points.size():
			var p:=points[i]
			var tangent:=points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]
			var axis:=tangent.cross(eye-p).normalized()*width
			if axis.length_squared()<0.000001: axis=Vector3.RIGHT*width
			if i>0:
				if axis.dot(prev)<0: axis=-axis
				for j in [0,1,2,2,1,3]:
					var k:int=i-1+(j>>1)
					geo.surface_set_uv(Vector2(j%2,float(k)/(points.size()-1)))
					geo.surface_add_vertex(points[k]+(axis if k==i else prev)*(-1. if j%2==0 else 1.))
			prev=axis
	geo.surface_end()
	var mat=material(RIBBON,{"tint":tint,"detail":CONE if kind=="beam" else FLAME,"beam":kind=="beam","bolt":kind=="bolt","frost":kind=="ice","opacity":1.})
	return mesh(parent,geo,mat,Vector3.ZERO)

static func crystal(parent,at:Vector3,length:float,axis:Vector3):
	var geo:=CylinderMesh.new()
	geo.radial_segments=5
	geo.top_radius=0.001
	geo.bottom_radius=length*0.16
	geo.height=length
	geo.rings=0
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=ICE
	mat.emission_enabled=true
	mat.emission=Color("2281bd")
	mat.roughness=.15
	var node=mesh(parent,geo,mat,at)
	node.quaternion=Quaternion(Vector3.UP,axis.normalized())
	return node



# A chama é visual. Não aplica queimadura ou dano adicional.
static func black_flame(parent,at:Vector3,width:float,height:float,span:=0.,core:=0.,wind:=0.):
	var mat=material(preload("res://vfx/black_flame.gdshader"),{"opacity":1.,"offset":randf()*53.,"core":core,"wind":wind})
	var node=mesh(parent,quad,mat,at+Vector3.UP*height*.34)
	node.scale=Vector3(width,height,width)
	node.extra_cull_margin=height
	if span>0.:
		var tw=node.create_tween().set_parallel()
		tw.tween_property(node,"scale:y",height,span*.31).from(height*.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(node,"position:y",node.position.y,span*.31).from(at.y+height*.05).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(node,"position:y",node.position.y+height*.16,span*.55).set_delay(span*.45)
		tw.tween_property(mat,"shader_parameter/opacity",0.,span*.61).set_delay(span*.39)
		tw.chain().tween_callback(node.queue_free)
	return node

static func ash_pool(parent,at:Vector3,r:float,span:float):
	var mat=material(preload("res://vfx/black_flame.gdshader"),{"vortex":true,"opacity":1.,"offset":randf()*53.})
	var pool=mesh(parent,quad,mat,at)
	pool.rotation.x=-PI/2
	pool.scale=Vector3.ONE*r*2.1
	fade(pool,span,1.13)

static func ash_ring(parent,at:Vector3,r:float,span:float):
	ash_pool(parent,at,r,span)
	var count=5 if reduced else 12
	var phase=randf()*TAU
	for i in count:
		var theta=phase+TAU*i/count
		var d=Vector3(cos(theta),0,sin(theta))
		var height=clampf(r*.62,.65,1.45)*randf_range(.8,1.2)
		black_flame(parent,at+d*r*.8,minf(1.5,r*.67),height,span,0.,cos(theta)*.45)
