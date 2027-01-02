extends "kit.gd"
const VOID=Color("160f1a")
const LEATHER=Color("563332")
const EDGE=Color("e3e7f499")
static var shared:ShaderMaterial
var ivory:Color
var trim:Color
var steel:Color
var cloth:Color
var jewel:Color
var bones:Dictionary
var arrays=[]
var joints=PackedInt32Array()
var weights=PackedFloat32Array()
var joint=0
var crest
var kind:int

static func material():
	if not shared:
		shared=ShaderMaterial.new()
		shared.shader=preload("bone.gdshader")
	return shared

# Um só lote de vértices para a armadura e a ossatura. Cada peça rígida segue seu osso.
func bind_part(key):
	var end=batch().pos.size()*4
	var start=joints.size()
	joints.resize(end)
	weights.resize(end)
	for i in range(start,end,4):
		joints[i]=joint
		weights[i]=1.
	joint=bones[key][0]
	return bones[key][1]

static func bind_points(skeleton:Skeleton3D):
	var points={}
	for i in skeleton.get_bone_count():
		points[String(skeleton.get_bone_name(i))]=[i,skeleton.get_bone_global_rest(i).origin]
	return points

# Somente dados geométricos na tarefa, sem tocar na árvore ou no renderizador.
func prepare(points,role,identity):
	bones=points
	kind=role
	rng.seed=identity*7159+91
	ivory=Color("f1d0a2").lerp(Color("97745a"),rnd(.08,.42))
	trim=Color.from_hsv(rnd(.057,.102),rnd(.46,.72),rnd(.69,.92),.6)
	steel=Color.from_hsv(rnd(.57,.73),rnd(.17,.34),rnd(.22,.37),.6)
	var dyes=[.76,.98,.54,.035,.68,.44,.89,.606]
	cloth=Color.from_hsv(dyes[posmod(identity,8)]+rnd(-.016,.016),rnd(.60,.87),rnd(.33,.55),.91)
	jewel=Color(["42eeff","ff651b","58ffbd","ff253f","ca5bff","ffad44","3ddbff","a480ff","77efff","ffe42c"][role])
	jewel.a=.1
	crest=rng.randi_range(0,5)
	detail=1
	skull()
	torso()
	for s in [-1,1]:limbs(s)
	bind_part("root")
	var g=batch()
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=g.pos
	arrays[Mesh.ARRAY_NORMAL]=g.normals
	# Coordenadas de repouso para que os veios acompanhem cada osso.
	var coords=PackedVector2Array()
	coords.resize(g.pos.size())
	for i in g.pos.size():
		var v=g.pos[i]
		coords[i]=Vector2(v.x+.42*v.z,v.y-.74*v.z)
	arrays[Mesh.ARRAY_TEX_UV2]=coords
	arrays[Mesh.ARRAY_COLOR]=g.colors
	arrays[Mesh.ARRAY_INDEX]=g.indices
	arrays[Mesh.ARRAY_BONES]=joints
	arrays[Mesh.ARRAY_WEIGHTS]=weights
	batches.clear()

func build(rig,role,identity):
	if arrays.is_empty():prepare(bind_points(rig),role,identity)
	for part in rig.find_children("*","MeshInstance3D",true,false):part.hide()
	var body=MeshInstance3D.new()
	body.name="Ossada"
	body.mesh=ArrayMesh.new()
	body.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	body.skeleton=NodePath("..")
	body.skin=rig.create_skin_from_rest_transforms()
	body.material_override=material()
	body.custom_aabb=AABB(Vector3(-1,-.5,-1),Vector3(2,3,2))
	rig.add_child(body)
	var pose=preload("weapon_pose.gd").new()
	pose.kind=role
	for side in ([-1,1] if role in [3,6] else [1] if role==2 else [-1]):
		batches.clear()
		weapon(side)
		var gear=MeshInstance3D.new()
		gear.name="Arma"
		gear.mesh=batch().mesh()
		gear.material_override=material()
		rig.add_child(gear)
		pose.gear[side]=gear
		if role in [2,5]:
			batches.clear()
			line(-Z*.39,Z*.41,.01,ivory)
			batch().rod(Z*.4,Z*.49,.032,.002,EDGE,6)
			var arrow=MeshInstance3D.new()
			arrow.mesh=batch().mesh()
			arrow.material_override=material()
			gear.add_child(arrow)
			pose.ammo=arrow
			for i in 2:
				var cord=MeshInstance3D.new()
				var strand=BoxMesh.new()
				strand.size=Vector3(.008,.008,1.)
				cord.mesh=strand
				gear.add_child(cord)
				pose.cords.append(cord)
	return pose

# Seções elípticas esculpidas de baixo para cima, com cor por faixa.
func contour(center,sections,color,n=24):
	var prev=[]
	for k in sections.size():
		var row=[]
		var v=sections[k]
		for i in n:
			var a=TAU*i/n
			row.append(center+Vector3(sin(a)*v[1],v[0],cos(a)*v[2]+v[3]))
		if k:
			var c=color.darkened(v[4])
			for j in n:batch().quad(prev[j-1],row[j-1],row[j],prev[j],c)
		prev=row

func skull():
	var h=bind_part("Head")+U*.131+Z*.024
	var w=rnd(.137,.156)
	var shadow=ivory.darkened(.32)
	contour(h,[[-.12,.06,.044,.035,0],[-.079,w*.77,.101,.015,.31],
		[-.035,w*.89,.138,-.004,.16],[.009,w,.155,-.006,.09],
		[.063,w*.99,.15,-.012,.01],[.109,w*.88,.134,-.019,.0],
		[.144,w*.62,.104,-.022,.04],[.164,w*.35,.063,-.021,.06],
		[.173,.001,.001,-.02,.08]],ivory,28)
	# Maxila, mandíbula, dentes encaixados e cavidade nasal.
	var mouth=h-U*.132+Z*.116
	contour(mouth,[[.006,.072,.042,.003,0],[.034,.083,.05,.0,.17],
		[.062,.075,.054,-.009,.05],[.108,.043,.038,-.008,.1]],ivory,18)
	ball(mouth,.079,.04,.038,VOID,0,12)
	contour(mouth,[[-.066,.042,.023,.014,0],[-.056,.067,.04,.008,.25],
		[-.037,.081,.047,0,.07],[-.027,.075,.04,0,.14]],ivory,20)
	for i in range(-4,5):
		var a=i*.296
		var tooth=mouth+Vector3(sin(a)*.079,0.,cos(a)*.047)
		for t in [-1,1]:
			if abs(i)>1 and rng.randf()<.085:continue
			var height=.0125 if abs(i)!=2 else .016
			ball(tooth+U*(t*.017-.008),.0105,height,.010,ivory.darkened(rnd(.01,.19)),0,8)
	for s in [-1,1]:
		var eye=h+X*s*w*.429+Z*.133-U*.025
		# A órbita tem a borda óssea irregular e o fundo escuro.
		var rim=[]
		var widths=[]
		for i in 21:
			var a=TAU*i/20.
			var dx=cos(a)*.051
			rim.append(eye+Vector3(s*dx,sin(a)*.041+dx*.24,.018-dx*.27))
			widths.append(.009+.005*maxf(0.,sin(a)))
		batch().sweep(rim,widths,ivory.darkened(.12),8)
		for i in 20:batch().tri(eye+Z*.014,rim[i],rim[i+1],VOID)
		ball(eye+Z*.017,.022,.021,.009,jewel.darkened(.49),0,12)
		ball(eye+Z*.025,.011,.013,.007,jewel,0,12)
		ball(eye+Z*.032,.005,.006,.003,jewel.lightened(.63))
		batch().sweep([eye-X*s*.055+U*.026+Z*.034,eye+U*.046+Z*.014,eye+X*s*.064+U*.067-Z*.023],[.009,.021,.004],ivory,10)
		batch().sweep([eye+U*.01+X*s*.055,eye+X*s*.047-U*.032,eye-U*.054,eye-X*s*.016-U*.069],[.012,.025,.019,.014],ivory,10)
		batch().sweep([mouth+X*s*.055-U*.047,h+X*s*.10-U*.149+Z*.056,h+X*s*.116-U*.05+Z*.018],[.016,.027,.014],shadow,9)
		var nose=h+Z*.166-U*.048
		batch().tri(nose,nose+X*s*.018-U*.045,nose+U*-.039,VOID)
		line(nose+X*s*.004,nose+X*s*.022-U*.043,.0045,ivory)
		if crest==2 or crest==4:
			var horn=h+X*s*w*.84+U*.045
			var length=rnd(.14,.23)
			for i in 12:
				var t=i/12.
				var q=(i+1)/12.
				var p=horn+X*s*.17*sin(t*1.86)+U*length*t*t-Z*.07*t
				var end=horn+X*s*.17*sin(q*1.86)+U*length*q*q-Z*.07*q
				batch().rod(p,end,.049*(1.-t),.043*(1.-q)+.001,trim if i in [0,2,6] else shadow.lerp(ivory,t),12)
	for i in 2:
		var crack=h+Vector3(rnd(-.055,.055),.032,.143)
		for k in 4:
			var tip=crack+Vector3(rnd(-.009,.012),.014,-.002-k*.002)
			line(crack,tip,.0012,shadow)
			crack=tip
	if crest in [1,2,3]:
		ball(h+U*.074,w+.021,.128,.172,steel,0,16)
		turned(h,[[.033,.161],[.043,.179],[.062,.169]],trim,20)
		for i in 7:
			var a=(i-3)*.41
			var p=h+U*.048+radial(PI+a,.172)
			ball(p,.011,.012,.011,trim)
			if crest==3:batch().rod(p,p+U*(.17-.022*abs(i-3)),.03,.001,trim,7)
		ball(h+U*.054+Z*.179,.021,.028,.013,jewel)
	elif crest==5:
		for i in 5:
			var p=h+U*.11+Z*(i-2)*.048
			batch().rod(p,p+U*rnd(.09,.165)-Z*.046,.033,.002,cloth,7)

func torso():
	var belt=bind_part("pelvis")+U*.025
	ball(belt-U*.04,.154,.086,.107,ivory)
	var wizard=kind in [1,4,7,8,9]
	var n=rng.randi_range(12,17)
	var length=rnd(.30,.38) if not wizard else rnd(.46,.59)
	for i in n:
		var a=TAU*i/n
		var drop=length*rnd(.73,1.1)
		var hem=cloth.darkened(rnd(.0,.28))
		var prev=[]
		for j in 6:
			var t=j/5.
			var row=[]
			for k in 5:
				var f=k*.25
				var angle=a+TAU*(f*1.12-.06)/n
				var depth=.155+t*.109+sin(f*PI)*.023
				var point=belt+radial(angle,depth)-U*drop*(t*.78+(.22*sin(f*PI) if j==5 else 0.))
				row.append(point)
				if j and k:
					var dye=hem.darkened((.2 if k in [1,4] else 0.)+.15*t)
					batch().quad(prev[k-1],prev[k],point,row[k-1],dye)
				if j==5 and k and (i%3==0 or wizard):line(row[k-1],point,.003,trim)
			prev=row
	turned(belt,[[-.06,.147],[-.05,.181],[.042,.183],[.053,.156]],LEATHER,24)
	for v in [-.05,.046]:line_loop(belt+U*v,.18,.006,trim)
	for i in 14:
		var a=i*TAU/14.
		var p=belt+radial(a,.183)
		ball(p,.009,.009,.009,trim)
		if i in [4,10]:
			var old=frame
			frame=at(p,-a)
			block(-U*.055,.091,.127,.057,LEATHER,.011)
			block(-U*.027,.095,.052,.067,LEATHER.lightened(.11),.012)
			ball(-U*.045-Z*.032,.01,.01,.009,trim)
			frame=old
	var buckle=belt+Z*.186
	ball(buckle,.065,.063,.023,steel,0,12)
	ball(buckle+Z*.016,.046,.044,.017,trim,0,12)
	block(buckle+Z*.021-U*.033,.057,.041,.018,trim,.008)
	for side in [-1,1]:ball(buckle+Z*.031+X*side*.019,.014,.013,.007,VOID)
	for i in range(-1,2):line(buckle+Z*.033+X*i*.012-U*.029,buckle+Z*.033+X*i*.012-U*.049,.003,VOID)
	for k in 3:
		var p=bind_part("spine_0"+str(k+1))
		for i in 3:turned(p+U*(i*.048-.04),[[0,.046],[.023,.061],[.046,.044]],ivory,9)
		if k==0:continue
		for j in 3:
			var y=1.153+(k-1)*.141+j*.047
			var w=.135+.042*sin((y-1.15)*9.)
			for s in [-1,1]:
				batch().sweep([Vector3(0,y,-.045),Vector3(w*s*.82,y-.028,-.092),Vector3(w*s,y-.061,.018),Vector3(s*w*.68,y-.056,.098),Vector3(.012*s,y-.011,.124)],[.019,.018,.016,.016,.014],ivory,8)
	var p=Vector3(0,1.43,0)
	if wizard or kind==6:
		# Manto com dobras e pontas de comprimentos diferentes.
		for j in 12:
			var a=(j-6)*.22
			var b=a+.22
			var l=p+radial(a,.219)
			var r=p+radial(b,.219)
			var hem=p-U*(.76 if wizard else .5)
			var v=hem+radial(a,.353 if j%2 else .41)
			var w=hem+radial(b,.41 if j%2 else .353)
			var c=cloth.darkened(.32 if j%2 else .12)
			batch().quad(l,r,w,v,c)
			batch().tri(v,w,(v+w)*.5-U*rnd(.05,.25),c)
			if j in [0,11]:line(l,v,.01,trim)
	if kind in [2,5]:
		var base=p-U*.419-X*.17-Z*.165
		var top=p+X*.215-Z*.171
		line(base,top,.091,LEATHER,0,10)
		line(top,top+U*.018,.096,trim,0,10)
		for k in 6:
			var end=top+radial(k*TAU/6,.067)+X*rnd(.11,.16)+U*rnd(.14,.236)
			line(top+radial(k*TAU/6,.067),end,.009,ivory)
			line(end,end-(X+U)*.05,.022,cloth)
		line(p+X*.165+Z*.13,p-U*.332-X*.155+Z*.139,.026,LEATHER)

	line(p-U*.24+Z*.12,p+Z*.112,.025,ivory)
	for signum in [-1,1]:
		line(p-U*.045,p+X*.21*signum,.036,ivory)
		if kind in [0,3,6]:
			for k in 3:
				var chest=p+X*.078*signum+Z*.112-U*(.16-k*.045)
				var c=steel.lightened(.045*k)
				block(chest,.139,.065,.056,c,.018)
				line(chest-X*.064-U*.025+Z*.025,chest+X*.064-U*.025+Z*.025,.004,trim)
				ball(chest+X*.047*signum+Z*.029,.008,.008,.006,trim)
		if wizard:
			for i in 14:
				var t=i/13.
				var link=p+X*signum*t*.176+Z*(.185-.07*t*t)-U*(.23-.199*t*t)
				ball(link,.009,.011,.007,trim)
	if wizard:
		var token=p+Z*.187-U*.246
		turned(token,[[-.058,.002],[0,.036],[.025,.001]],trim,6)
		ball(token+Z*.028,.013,.019,.008,jewel)
	line(p,p+U*.21,.056,ivory)
	for i in 3:
		ball(p+U*i*.035,.231-i*.019,.071,.167-i*.016,cloth.darkened(.13*i),0,14)
	for i in range(-3,4):
		var a=i*.38
		var tip=p+radial(PI+a,.182)-U*rnd(.105,.216)
		batch().tri(p+radial(PI+a-.26,.182),p+radial(PI+a+.26,.182),tip,cloth)
	ball(p+Z*.178-U*.047,.041,.041,.019,trim)
	ball(p+Z*.199-U*.047,.023,.025,.011,jewel)

func line_loop(p,r,width,col):
	var path=[]
	var radii=[]
	for i in 21:
		path.append(p+radial(i*TAU/20,r))
		radii.append(width)
	batch().sweep(path,radii,col,6)

func limbs(s):
	var suffix="_l" if s>0 else "_r"
	var a=bind_part("upperarm"+suffix)
	var axis=X*s
	line(a,a+axis*.287,.033,ivory,0,10)
	ball(a,.083,.081,.076,ivory)
	var broad=rnd(.111,.133)
	if kind in [3,6]:broad+=.032
	# Lâminas de ombro com crista central, aba, rebites e borda rebatida.
	for i in (3 if kind in [3,6,0] else 2):
		var base=a+axis*(.066*i-.042)
		var r=broad-.013*i
		var row=[]
		for j in 5:
			var prev=row
			row=[]
			for k in 17:
				var angle=(k-8)*.255
				var v=U*cos(angle)+Z*sin(angle)
				var taper=[.28,.84,1.,1.03,.91][j]
				var d=[-.052,-.006,.055,.092,.092][j]+pow(absf(sin(angle)),5.)*.038
				var q=base+axis*d+v*r*taper
				row.append(q)
				if j and k:
					var c=trim if j>=3 or k in [1,16] else steel.lightened(.034*(2-i))
					batch().quad(prev[k-1],prev[k],q,row[k-1],c)
				if j==2 and k in [3,8,13]:ball(q,.011,.011,.011,trim)
	if crest%2 or kind==3:
		for k in range(-1,2):
			var v=U*cos(.63*k)+Z*sin(.63*k)
			var root=a+v*broad*.96
			batch().rod(root,root+axis*.047+v*(.105-.026*abs(k)),.028,.002,trim,9)
	var elbow=bind_part("lowerarm"+suffix)
	ball(elbow,.052,.05,.051,ivory)
	for v in [-1,1]:line(elbow,elbow+axis*.269+Z*v*.022,.019,ivory)
	batch().sweep([elbow+axis*.06,elbow+axis*.09,elbow+axis*.236],[.083,.086,.053],steel,10)
	for k in [.07,.23]:line(elbow+axis*k,elbow+axis*(k+.02),.089 if k<.2 else .059,trim,0,10)
	for i in 4:
		var a0=i*PI*.5
		var v=Z*sin(a0)+U*cos(a0)
		line(elbow+axis*.095+v*.086,elbow+axis*.226+v*.056,.004,trim)
	var hand=bind_part("hand"+suffix)
	ball(hand+axis*.055,.075,.035,.047,ivory)
	for i in 4:
		var p=hand+axis*(.042+.021*i)
		line(p,p+U*.048,.012,ivory)
		line(p+U*.048,p+U*.046-Z*.043,.011,ivory)
	var thigh=bind_part("thigh"+suffix)
	batch().sweep([thigh,thigh-U*.075,thigh-U*.24,thigh-U*.349,thigh-U*.391],[.064,.045,.031,.046,.056],ivory,12)
	turned(thigh-U*.241,[[-.016,.043],[.014,.045]],LEATHER,14)
	ball(thigh-U*.37,.06,.051,.054,ivory)
	var knee=bind_part("calf"+suffix)
	ball(knee,.06,.056,.065,ivory)
	ball(knee+Z*.053,.052,.051,.028,steel if kind in [3,6,0] else ivory,0,12)
	for j in [-1,1]:ball(knee+X*j*.049,.029,.037,.036,ivory)
	for j in [-1,1]:line(knee,knee-U*.408+X*.022*j,.022,ivory)
	turned(knee,[[-.406,.066],[-.32,.055],[-.17,.089],[-.129,.093],[-.117,.041]],steel,12)
	for k in [-.393,-.153]:line_loop(knee+U*k,.07 if k<-.2 else .092,.011,trim)
	var plate=knee-U*.15+Z*.09
	for side in [-1,1]:
		var lip=plate+X*.061*side-Z*.015
		var point=plate-U*.181-Z*.02
		batch().tri(lip,plate+Z*.014,point,steel.lightened(.06 if side==1 else .13))
		line(lip,point,.005,trim)
		line(plate+Z*.014,lip,.006,trim)
	for j in [.238,.327]:
		line_loop(knee-U*j,.079 if j<.3 else .061,.009,LEATHER)
	ball(plate,.016,.016,.015,trim)
	var foot=bind_part("foot"+suffix)
	ball(foot+Z*.071-U*.032,.079,.076,.157,LEATHER,0,12)
	block(foot+Z*.069-U*.081,.16,.038,.313,steel,.034)
	ball(foot+Z*.171-U*.042,.08,.052,.072,steel)
	for i in 3:
		var p=foot+Z*(.083+.049*i)+U*(.033-.011*i)
		block(p,.142,.026,.073,steel.lightened(.03*i),.012)
		line(p-X*.065+Z*.028,p+X*.065+Z*.028,.004,trim)


func weapon(side):
	var o=Vector3.ZERO
	if kind not in [2,5] and not (kind==6 and side>0):
		for k in 10:
			var y=k*.022-.11
			line(U*y,U*(y+.019),.033,LEATHER if k not in [0,9] else trim,0,10)
	if kind==2 or kind==5:
		var bow=kind==2
		var axis=U if bow else X*.67
		for s in [-1,1]:
			var end=axis*s*.73-Z*.21
			batch().sweep([o,axis*s*.32+Z*.046,axis*s*.62-Z*.19,end],[.029,.032,.018,.01],trim,9)
			line(axis*s*.2,axis*s*.33,.034,LEATHER)
			for k in 4:
				var y=.215+k*.031
				line(axis*s*y,axis*s*(y+.009),.035,trim,0,10)
			ball(end,.019,.018,.022,trim)
			batch().sweep([o+Z*.024,axis*s*.32+Z*.07,axis*s*.62-Z*.175,end],[.007,.008,.005,.001],steel,8)
		ball(o+Z*.056,.033,.037,.018,trim)
		ball(o+Z*.073,.018,.021,.011,jewel)
		if not bow:
			block(-Z*.08,.091,.094,.76,LEATHER,.017)
			line(-Z*.36+U*.051,Z*.27+U*.051,.018,steel)
	elif kind==3:
		line(-U*.26,U*.6,.027,LEATHER,0,10)
		for s in [-1,1]:
			var a=U*.47
			var b=a+X*s*.164
			for j in 8:
				var t=j/8.
				var p=b+U*(t-.5)*.32+X*s*.057*sin(t*PI)
				var q=b+U*(t-.375)*.32+X*s*.057*sin((t+.125)*PI)
				for f in [-1,1]:
					var ridge=a+Z*.037*f
					var left=a.lerp(p,.82)+Z*.019*f
					var right=a.lerp(q,.82)+Z*.019*f
					batch().tri(ridge,left,right,steel.lightened(.09))
					batch().quad(left,p,q,right,EDGE)
					line(left,right,.004,trim)
		ball(U*.47,.052,.087,.068,trim)
		ball(U*.47+Z*.068,.024,.024,.017,jewel)
	elif kind==6 and side>0:
		var center=Z*.105
		for i in 8:
			var a=TAU*(i+.5)/8
			var b=a+TAU/8
			var p=center+X*sin(a)*.29+U*cos(a)*.377
			var q=center+X*sin(b)*.29+U*cos(b)*.377
			batch().tri(center+Z*.078,p,q,steel)
			line(p,q,.024,trim,0,8)
			var inner=center+Z*.078
			line(p.lerp(inner,.16),q.lerp(inner,.16),.006,trim)
			line(p.lerp(inner,.21),q.lerp(inner,.21),.004,EDGE)
			ball(p.lerp(q,.5)+Z*.021,.012,.012,.012,trim)
			ball(p+Z*.018,.018,.018,.018,trim)
			if i%2==0:
				line(center+Z*.091+X*.08*sin(a-PI/8)+U*.151*cos(a-PI/8),center+Z*.091+X*.08*sin(b+PI/8)+U*.151*cos(b+PI/8),.014,jewel)
	elif kind in [0,6]:
		var base=U*(.78 if kind==0 else .142)
		line(U*(-.79 if kind==0 else -.16),base,.025,LEATHER,0,10)
		for s in [-1,1]:
			batch().sweep([base,base+X*s*.10,base+X*s*.16+U*.025,base+X*s*.19+U*.083],[.035,.023,.022,.002],trim,10)
			line(base+X*s*.034+U*.089,base+U*(.32 if kind==0 else .62),.005,trim)
		if kind==6:ball(-U*.172,.044,.052,.045,trim)
		var tip=base+U*(.399 if kind==0 else .757)
		for s in [-1,1]:
			var edge=base+X*.062*s+U*.075
			for f in [-1,1]:
				var root=base+Z*.027*f
				batch().tri(root,edge,tip,EDGE if s==1 else steel.lightened(.42))
				batch().tri(root,base,edge,trim)
		ball(base,.044,.055,.042,jewel)
	else:
		turned(o,[[-.82,.012],[-.72,.034],[.55,.028],[.69,.058]],LEATHER,10)
		for y in [-.74,-.13,.13,.56,.66]:line(U*y,U*(y+.03),.047,trim,0,10)
		var center=U*.84
		for i in (3+crest%3):
			var d=radial(i*TAU/(3+crest%3),1.)
			batch().sweep([U*.64,center+d*.136-U*.044,center+d*.104+U*.135],[.041,.026,.002],trim,8)
		turned(center,[[-.139,.003],[0,.093],[.163,.002]],jewel,6)
		if kind==4:
			ball(center,.108,.113,.104,ivory)
			block(center-U*.084+Z*.047,.119,.084,.086,ivory,.019)
			for s in [-1,1]:
				ball(center+X*s*.041+Z*.09,.039,.038,.023,VOID)
				ball(center+X*s*.041+Z*.111,.018,.018,.011,jewel)
		elif kind==1:
			for i in 5:
				var d=radial(i*TAU/5,.068)
				batch().sweep([center-U*.033,center+d,center+d*1.3+U*.063,center+d*.83+U*rnd(.11,.2)],[.036,.033,.021,.001],jewel,7)
		elif kind in [7,9]:
			for i in 12:
				var a=TAU*i/12.
				var b=a+TAU/12.
				line(center+(U*cos(a)+X*sin(a))*.192,center+(U*cos(b)+X*sin(b))*.192,.012,trim)
