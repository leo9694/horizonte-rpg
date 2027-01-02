extends RefCounted

# Coordenadas da composição dirigida. X a leste, Z ao sul.
const PLAN=[
	[0,90,"Praça da Lanterna"],[-36,90,"Vestíbulo"],[-72,90,"Ossuário"],[-108,90,"Tesouro"],
	[-72,54,"Nicho"],[-108,54,"Segredo"],[-36,54,"Descanso"],[-36,18,"Galeria"],
	[-72,18,"Mausoléu"],[-108,18,"Cripta"],[-108,-18,"Ossuário"],[-72,-18,"Rotunda"],
	[-36,-18,"Miniboss"],[-36,-54,"Santuário"],[-72,-54,"Tumbas"],[-108,-54,"Tesouro"],
	[-72,-90,"Segredo"],[-36,-90,"Portal"],[0,-90,"Tumba do Vale"],
	[36,90,"Gruta"],[72,90,"Geodos"],[108,90,"Segredo"],[108,54,"Tesouro"],
	[108,18,"Cristal"],[108,-18,"Gruta"],[108,-54,"Fenda"],[72,-54,"Miniboss"],
	[36,-54,"Descanso"],[36,-18,"Cais"],[36,18,"Ilha"],[72,18,"Templo"],
	[72,-18,"Cascata"],[36,-90,"Gruta"],[72,-90,"Tesouro"],[108,-90,"Segredo"]]
const LINKS=[[0,1],[1,2],[2,3],[2,4],[4,5],[4,8],[1,6],[6,7],[7,8],[8,9],[9,10],[10,11],[11,8],[11,12],[12,7],[12,13],[13,14],[14,11],[14,15],[14,16],[13,17],[17,18],
	[0,19],[19,20],[20,21],[20,22],[22,23],[23,24],[24,25],[25,26],[26,27],[27,32],[32,18],[32,33],[25,34],
	[12,28],[28,29],[29,30],[30,31],[31,26],[31,24],[27,28]]
const SHORT=[[4,6],[17,14],[29,19],[30,23]]
const ISLANDS=[28,29,30,31]
const BRIDGES=[[12,28],[28,29],[29,30],[30,31],[31,26],[31,24],[27,28]]
const DEFAULTS={"span":580.,"spacing":36.,"ordinary":Vector2(13,20),"special":Vector2(21,25),"boss":38.,"width":Vector2(4.6,6.6),"secrets":3,"treasures":4,"shortcuts":4,"bridges":7,"rests":2,"miniboss":2,"rooms":34,"links":45,"height":2.2}
const Boss=preload("boss/definition.gd")
var rooms=[]
var links=[]
var sectors=[]
var key:int
var cfg
var errors=[]
func stream(id,tag):
	var rng=RandomNumberGenerator.new()
	rng.seed=hash([key,id,tag])
	return rng

func build(value:int,options:Dictionary={}):
	key=value
	cfg=DEFAULTS.merged(options,true)
	# Remover folhas antes dos nós de passagem; a malha central continua ligada.
	var omit=[34,33,16,15,5,3,21,10,9,22].slice(0,clampi(35-cfg.rooms,0,10))
	for id in PLAN.size():
		if id in omit:continue
		var row=PLAN[id]
		var room={"id":id,"name":row[2],"seed":hash([key,id]),"ports":[],"neighbors":[],"sub":{}}
		for tag in ["geometry","decor","light","plants","encounters"]:room.sub[tag]=hash([room.seed,tag])
		rooms.append(room)
	for role in [["Segredo",cfg.secrets,[5,16,21,34,33,15,10,9,25,19,8,7,14]],["Tesouro",cfg.treasures,[3,15,22,33,16,9,23,11,4,20,7,14,13]],["Miniboss",cfg.miniboss,[12,26,13,8]],["Descanso",cfg.rests,[6,27,19,4]]]:
		var remaining=role[1]
		for r in rooms:
			if r.name==role[0]:r.name="Galeria"
		for id in role[2]:
			if not remaining:break
			var room=find_room(id)
			if room==null or room.get("reserved",false):continue
			room.name=role[0]
			room.reserved=true
			remaining-=1
		if remaining:errors.append("quantidade incompatível "+role[0])
	var edges=LINKS.duplicate()
	if 22 in omit:edges.append([20,23])
	var optional=SHORT.duplicate()
	var rng=stream(0,"routes")
	if key!=1:
		if rng.randf()<.5 and not 33 in omit:optional[1]=[25,33]
		if rng.randf()<.5 and not 9 in omit:optional[0]=[9,4]
	optional.append([23,31])
	var extra=[[1,4],[6,8],[7,11],[23,31],[13,11],[19,6]]
	var candidates=edges+optional.slice(0,cfg.shortcuts)
	for pair in extra:
		if not pair in candidates:candidates.append(pair)
	# Priorizar pontes e atalhos, depois completar a árvore e fechar os ciclos.
	var groups={}
	for r in rooms:groups[r.id]=r.id
	var required=[]
	var loops=[]
	var bridges=BRIDGES+[[30,23]]
	for pair in bridges.slice(0,cfg.bridges)+optional.slice(0,cfg.shortcuts)+candidates:
		if pair[0] in omit or pair[1] in omit or pair in required or pair in loops:continue
		var first=groups[pair[0]]
		var second=groups[pair[1]]
		if first==second and not pair in optional.slice(0,cfg.shortcuts) and not pair in bridges.slice(0,cfg.bridges):
			loops.append(pair)
			continue
		required.append(pair)
		for id in groups:
			if groups[id]==second:groups[id]=first
	for pair in required+loops.slice(0,maxi(0,cfg.links-required.size())):
		if pair[0] in omit or pair[1] in omit:continue
		var a=find_room(pair[0])
		var b=find_room(pair[1])
		a.neighbors.append(b.id)
		b.neighbors.append(a.id)
		var kind="path"
		if pair in bridges.slice(0,cfg.bridges):kind="stone" if pair[0]==12 else "wood"
		elif pair in optional.slice(0,cfg.shortcuts):kind="shortcut"
		elif a.name=="Segredo" or b.name=="Segredo":kind="secret"
		links.append({"id":100+a.id*40+b.id,"a":a.id,"b":b.id,"kind":kind})
	for room in rooms:place(room)
	for edge in links:route(edge)
	sectors=rooms+links
	validate()
	return self

func find_room(id):
	for r in rooms:
		if r.id==id:return r
	return null

func place(r):
	var id=r.id
	var rng=stream(id,"geometry")
	var row=PLAN[id]
	var scale_factor=cfg.spacing/36.
	var jitter=0. if key==1 or id in [0,18] else 2.
	var x=row[0]*scale_factor+rng.randf_range(-jitter,jitter)
	var z=row[1]*scale_factor+rng.randf_range(-jitter,jitter)
	var y=rng.randf_range(-.45,.45)*cfg.height
	if id in ISLANDS:y=.1
	if id in [0,12,17,28,32]:y=0.
	r.type="BossRoom" if id==18 else "Room"
	if id==18:
		y=2.
		r.name="Mausoléu das Três Maldições"
		cfg.boss=maxf(cfg.boss,Boss.height()*10.)
		z=-cfg.spacing*2.5-cfg.boss*.5-14.
	if id in [26,13]:y=cfg.height
	r.pos=Vector3(x,y,z)
	r.center=r.pos
	var size=cfg.special if id in [0,30] or r.name=="Miniboss" else cfg.ordinary
	r.radius=cfg.boss*.5 if id==18 else rng.randf_range(size.x,size.y)*.5
	if id==0:r.radius=12.

	if id in [4,9,14,17,20,22,25,33] or cfg.links>45:r.radius=maxf(r.radius,9.6)
	r.diameter=r.radius*2.
	r.elevation=y
	r.island=id in ISLANDS
	r.region="Tumba" if id==18 else ("Caverna" if x>8 else "Catacumbas")
	r.wet=smoothstep(-45.,48.,x)
	if id==18:r.wet=.72
	r.decay=clampf(r.wet*.7+rng.randf_range(.05,.3),0.,1.)
	r.magic=r.wet*.7+.25
	r.density=rng.randf_range(.85,1.15)
	r.plants=r.wet*.9
	r.light=stream(id,"light").randf_range(.85,1.2)
	r.difficulty=roundi(remap(maxf(-95.,z),95.,-95.,1.,10.))
	r.encounters=[]
	var phase=stream(id,"encounters").randf_range(-.34,.34)
	for j in 4:r.encounters.append(r.pos+Vector3.RIGHT.rotated(Vector3.UP,phase+j*PI*.5)*r.radius*.32)
	r.reward=r.pos+Vector3.FORWARD*r.radius*.34
	r.boss_spawn=r.pos-Vector3.BACK*(r.radius-5.5) if id==18 else Vector3.INF
	r.height=Boss.height()*3.6 if id==18 else (7.8 if x<10 else 10.)

func route(e):
	var a=find_room(e.a)
	var b=find_room(e.b)
	var rng=stream(e.id,"geometry")
	var d=(b.pos-a.pos).slide(Vector3.UP).normalized()
	var right=d.cross(Vector3.UP)
	e.width=rng.randf_range(cfg.width.x,cfg.width.y)
	if 18 in [e.a,e.b]:e.width=7.2
	elif absf(d.x*d.z)>.3:e.width=3.6
	if e.kind=="stone":e.width=7.
	if e.kind=="secret":e.width=3.2
	var ends=[]
	for room in [a,b]:
		var normal=d if room==a else -d
		var half=asin((e.width*.5+.32)/room.radius)
		var end=room.pos+normal*(room.radius*cos(half)-.25)
		room.ports.append({"angle":atan2(normal.x,-normal.z),"half":half,"edge":e.id,"end":end})
		ends.append(end)
	var length=ends[0].distance_to(ends[1])
	var bend=0. if e.kind in ["stone","wood"] or length<14. else rng.randf_range(-1.65,1.65)
	e.points=[]
	var n=maxi(3,ceili(length/4.))
	# Patamares horizontais atravessam o recorte circular antes da rampa.
	var landing=minf(1.52,length*.18)/length
	for j in n+3:
		var t=clampf((j-1.)/n,0.,1.)
		var u=lerpf(landing,1.-landing,t)
		if j==0:u=0.
		if j==n+2:u=1.
		var point=ends[0].lerp(ends[1],u)+right*bend*pow(sin(PI*u),2)
		point.y=lerpf(a.pos.y,b.pos.y,t)
		e.points.append(point)
	e.center=e.points[(n+2)/2]
	e.wet=(a.wet+b.wet)*.5
	e.length=length
	e.stairs=absf(a.pos.y-b.pos.y)>1.35
	e.seed=hash([key,e.id])

func validate():
	var seen=[0]
	var cursor=0
	while cursor<seen.size():
		for neighbor in find_room(seen[cursor]).neighbors:
			if not neighbor in seen:seen.append(neighbor)
		cursor+=1
	if seen.size()!=rooms.size() or not 18 in seen:errors.append("grafo desconexo")
	for a in rooms:
		if maxf(absf(a.pos.x),absf(a.pos.z))+a.radius>cfg.span*.5:errors.append("limite")
		for b in rooms:
			if a!=b and a.pos.distance_to(b.pos)<a.radius+b.radius+2.:errors.append("salas")
		for p in a.ports:
			for q in a.ports:
				if p!=q and absf(angle_difference(p.angle,q.angle))<p.half+q.half:errors.append("portas")
	for e in links:
		for i in range(1,e.points.size()):
			var delta=e.points[i]-e.points[i-1]
			if e.width<2. or absf(delta.y)>delta.length()*.55:errors.append("inclinação")
			for r in rooms:
				if r.id in [e.a,e.b]:continue
				if Geometry3D.get_closest_point_to_segment(r.pos,e.points[i-1],e.points[i]).distance_to(r.pos)<r.radius+e.width*.5:errors.append("rota")
