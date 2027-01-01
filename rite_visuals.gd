extends RefCounted
const V=preload("res://vfx/visuals.gd")
const DNA=preload("res://skill_dna.gd")
static var models={}

static func cast_clip(g:Dictionary)->String:
	if g.base==DNA.LIGHT:
		return "Bestow" if g.get("shape") in [DNA.Shape.ORB,DNA.Shape.CIRCLE] else "Bless"
	return "Hex" if g.rite==DNA.Rite.SKULL and g.get("shape",DNA.Shape.SKULL)==DNA.Shape.SKULL else "Reap"

# Geometria compartilhada entre conjuradores, com cor por vértice.
static func oval(st:SurfaceTool,p:Vector3,size:Vector3,tint:Color,angle:=0.,axis:=Vector3.ZERO):
	var sphere=SphereMesh.new()
	sphere.radial_segments=12
	sphere.rings=6
	sphere.height=2.
	sphere.radius=1.
	var data=sphere.get_mesh_arrays()
	var rotation=Basis(Vector3.FORWARD,angle) if axis.is_zero_approx() else Basis(Quaternion(Vector3.UP,axis.normalized()))
	var basis=rotation*Basis.from_scale(size)
	for k in data[Mesh.ARRAY_INDEX]:
		st.set_color(tint)
		st.set_normal((basis*data[Mesh.ARRAY_NORMAL][k]).normalized())
		st.add_vertex(p+basis*data[Mesh.ARRAY_VERTEX][k])

static func model(kind:String):
	if models.has(kind):return models[kind]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bone=Color("a9aaac")
	var shade=Color("0a0b0e")
	if kind=="skull":
		oval(st,Vector3.UP*.06,Vector3(.28,.255,.235),bone)
		oval(st,Vector3(0,-.096,.069),Vector3(.205,.144,.161),bone)
		for side in [-1,1]:
			oval(st,Vector3(side*.111,.022,.202),Vector3(.09,.079,.047),shade,side*-.26)
			oval(st,Vector3(side*.111,.017,.244),Vector3(.038,.022,.012),Color("ffffff"),side*-.26)
			oval(st,Vector3(side*.178,-.07,.13),Vector3(.06,.05,.074),bone)
		oval(st,Vector3(0,-.083,.221),Vector3(.033,.047,.021),shade)
		for i in 7:oval(st,Vector3((i-3)*.041,-.202,.177-abs(i-3)*.011),Vector3(.018,.059,.028),Color("ebece7"))
	else:
		oval(st,Vector3(0,.36,0),Vector3(.054,.47,.052),bone)
		oval(st,Vector3(.098,.36,0),Vector3(.041,.46,.046),bone,.1)
		oval(st,Vector3(0,.86,0),Vector3(.15,.17,.06),bone)
		for i in 5:
			var angle=(i-2)*.22
			var joint=Vector3((i-2)*.08,.98-.038*abs(i-2),0)
			var wrist=Vector3((i-2)*.021,.71,0)
			oval(st,(wrist+joint)*.5,Vector3(.035,wrist.distance_to(joint)*.54,.037),bone,angle,joint-wrist)
			for k in 3:
				var d=Vector3(sin(angle),cos(angle+k*.42),k*.35)*(.185-.017*abs(i-2))
				oval(st,joint+d*.5,Vector3(.037,d.length()*.65,.044),bone,angle,d)
				joint+=d
	st.index()
	models[kind]=st.commit()
	return models[kind]

static func apparition(parent,kind:String,pos:Vector3):
	var mat=V.material(preload("res://vfx/ashen_bone.gdshader"),{})
	return V.mesh(parent,model(kind),mat,pos)

static func skull(parent,heading:Vector3,color:Color):
	var mesh=apparition(parent,"skull",Vector3.ZERO)
	mesh.material_override.set_shader_parameter("skull",true)
	mesh.quaternion=Quaternion(Vector3.BACK,heading.normalized())
	var flame=V.black_flame(mesh,Vector3.ZERO,2.08,2.08,0.,1.)
	flame.position=Vector3.FORWARD*.09
	flame.material_override.set_shader_parameter("trail",true)
	if not V.reduced:
		var tail=V.black_flame(mesh,Vector3.ZERO,1.65,1.65,0.,.65,-.22)
		tail.position=Vector3.FORWARD*.82+Vector3.UP*.09
		tail.material_override.set_shader_parameter("trail",true)
		for i in [-1,1]:
			var path=PackedVector3Array()
			for k in 18:
				var f=k/17.
				path.append(Vector3(i*.21*cos(f*5.),.14*sin(f*6.),-f*1.55))
			V.ribbon(mesh,[[path,.095]],color,"fire")
	return mesh

static func hand(world,spot:Vector3,angle:float,tint:Color,span:float):
	var arm=apparition(world,"hand",spot-Vector3.UP*1.55)
	arm.rotation.y=angle+PI
	arm.rotation.z=.16
	var tw=arm.create_tween()
	tw.tween_property(arm,"position",spot,span*.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(arm,"position",spot-Vector3.UP*1.55,span*.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(arm.queue_free)
	V.black_flame(world,spot,1.56,2.38,span,.1,sin(angle)*.32)

static func sweep_fire(world,at:Vector3,start:float,sweep:float,r:float):
	var count=clampi(ceili(absf(sweep)*r*.97),7,32)
	if V.reduced:count=maxi(4,count/2)
	var trail=world.create_tween().set_parallel()
	for i in count:
		var f=float(i)/(count-1)
		var dir=Vector3.BACK.rotated(Vector3.UP,start+sweep*f)
		var spot=at+dir*r*(.75+.06*sin(f*PI))
		var h=1.65+1.18*sin(PI*f)+.61*sin(i*2.4)
		trail.tween_callback(V.black_flame.bind(world,spot,2.32,h,.57,.13,-signf(sweep)*.32)).set_delay(.29*f)

static func blade(pivot,r:float,side:float,tint:Color):
	var paths=[]
	var haft=PackedVector3Array([Vector3(0,-.25,.25),Vector3(0,.06,r*.82)])
	paths.append([haft,.065])
	for j in 4:
		var edge=PackedVector3Array()
		for k in 25:
			var f=k/24.
			var angle=side*(.09-f*.95)
			edge.append(Vector3(sin(angle),0,cos(angle))*r*(.82+.15*sin(f*PI)-j*.018*(1.-f))+Vector3.UP*(.12-.27*f))
		paths.append([edge,.09-j*.013])
	V.ribbon(pivot,paths,tint,"beam")
	for i in (3 if V.reduced else 7):
		var f=i/(3. if V.reduced else 7.)
		V.black_flame(pivot,Vector3.BACK.rotated(Vector3.UP,-side*f*.96)*r*(.82+.13*sin(f*PI)),1.25,1.26,0.,.25,-.45*side)
	V.glyph(pivot,V.STAR,Vector3.BACK*r*.82,.65,tint,false,3.)

static func radiance(world,at:Vector3,g:Dictionary,span:float):
	var paths=[]
	var count=4 if V.reduced else g.get("spokes",7)
	for i in count:
		var angle=TAU*i/count
		var path=PackedVector3Array()
		for k in 12:
			var f=k/11.
			var dist=g.radius*(.75-.42*f)
			path.append(at+Vector3(sin(angle+f*.65)*dist,f*(1.45+.42*(i%3)),cos(angle+f*.65)*dist))
		paths.append([path,.024])
	V.fade(V.ribbon(world,paths,g.color,"beam"),span,1.)
	V.fade(V.glyph(world,V.RING,at+Vector3.UP*.08,g.radius*1.4,g.accent,true,-.9),span,1.25,.62,.52)
	V.flash(world,at+Vector3.UP*1.2,g.color,3.,.85,.24)
