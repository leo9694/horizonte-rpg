extends "geometry.gd"
var green=preload("geometry.gd").new()
var wood=preload("geometry.gd").new()
var water=preload("geometry.gd").new()
var crowns=[]
var flowers=[]
var leaves=[]
var rng:RandomNumberGenerator

# As fraturas continuam entre camadas; pares de anéis formam cornijas erodidas.
func crag(p,w,h,col,n=10,cap=true):
	var near=p.length_squared()<9000. or not cap
	var detail=quality if near else 0
	n+=detail*4
	var profile=[Vector2(0,1.22),Vector2(.38,1.05),Vector2(.65,.95),Vector2(.84,.88),Vector2(.95,.76),Vector2(.993,.61),Vector2(1.013,.23)]
	if detail>0:
		profile.insert(2,Vector2(.408,1.13))
		profile.insert(4,Vector2(.67,1.02))
		profile.insert(6,Vector2(.865,.92))
	if detail==2:
		profile.insert(1,Vector2(.18,1.12))
		profile.insert(2,Vector2(.205,1.19))
		profile.insert(9,Vector2(.935,.81))
	var shift=rng.randf_range(-.18,.18)
	var phase=rng.randf()*TAU
	var foundation=not cap and Vector2(p.x,p.z).length()<33.
	var prev=[]
	var ridges=[]
	for i in n:
		var a=TAU*i/n
		ridges.append(.112*cos(5.*a+phase)+.065*sin(3.*a)+rng.randf_range(-.06,.06))
	for k in profile.size():
		var row=[]
		var y=profile[k].x
		for i in n:
			var a=TAU*i/n+phase
			var r=w*profile[k].y*(1.+ridges[i]+.045*sin(4.*a+y*7.)+rng.randf_range(-.033,.033))
			var rise=h*y+minf(h*.035,w*.22)*(sin(3.*a+y*3.)+.4*cos(7.*a))
			if foundation:rise=minf(rise,-.68-p.y)
			row.append(p+polar(a,r,rise)+X*shift*w*y+Z*(.08*w*sin(y*5.)))
		if k:
			var ledge=profile[k].y>profile[k-1].y
			for i in n:
				var tone=clampf(.94+ridges[i]*.45+.04*sin(k*5.+i)+rng.randf_range(-.03,.03),.73,1.12)
				var c=col*Color(tone,tone,tone,1.)
				if ledge:c=c.darkened(.21)
				elif cap and y>.96:c=Color("22533d").lerp(Color("82a958"),rng.randf())
				elif k+1<profile.size() and profile[k+1].y>profile[k].y:c=c.lightened(.06)
				tri(prev[i-1],prev[i],row[i],c)
				tri(prev[i-1],row[i],row[i-1],c.lightened(.018))
		prev=row
	if cap:
		for j in 12+quality*6:
			var a=rng.randf()*TAU
			var point=p+U*h*.994+X*shift*w+polar(a,w*rng.randf_range(.1,.72))
			var r=w*rng.randf_range(.105,.32)
			leaves.append(Transform3D(Basis(U,a).scaled(Vector3(r,r*.84,r)),point))
	for i in n:tri(prev[i-1],prev[i],p+U*h*1.02+X*shift*w,Color("76a454") if cap else col)

func mountains(random):
	rng=random
	for j in 44:
		var angle=TAU*j/44
		crag(polar(angle,22.45,-58),rng.randf_range(4.6,7.4),rng.randf_range(54,57),Color("625e75"),9,false)
		crag(polar(angle,23. if cos(angle)<-.35 else 26.1,-12),3.45,11.,Color("716570"),8,false)
	# Núcleo sólido e contrafortes abaixo do anel, visíveis durante o voo.
	crag(Vector3(0,-60,0),22.,53.,Color("514c66"),42,false)
	for i in 32:
		var a=TAU*(i+.33)/32
		var r=21.8 if cos(a)<-.35 else 26.4
		var p=polar(a,r,-54)
		crag(p,rng.randf_range(3.4,5.4),rng.randf_range(46.,51.),Color("60566a"),8,false)
	for layer in 3:
		var count=[34,44,57][layer]
		for i in count:
			var a=(i+.52)*TAU/count
			var r=[73.,134.,226.][layer]+rng.randf_range(-11.,14.)
			var h=rng.randf_range(.04,.39)*r+8.*layer
			var w=r*rng.randf_range(.105,.19)
			var c=[Color("435575"),Color("486588"),Color("718eb0")][layer]
			crag(polar(a,r,-60),w,h+60.,c,14-3*layer,layer<2)
			if layer==0:
				for j in 4+quality*3:
					var p=polar(a+rng.randf_range(-.118,.118),r-w*.62,-46)
					crag(p,w*.34,46.+h*rng.randf_range(.38,1.04),c,7)
	for i in 9:
		var a=i*TAU/9+.19*sin(i*1.77)
		var h=14.+7.*sin(i*3.67)
		var p=polar(a,60.,-52)
		crag(p,10.,h+52.,Color("41647a"),14)
		for s in [-1,1]:crag(p+polar(a+PI*.5,s*8.),6.,56.+h,Color("396074"),11)
	sector(.001,280.,0.,TAU,-48,1.,Color("39acc5"),96)

func falls(random):
	rng=random
	for i in 9:
		var a=i*TAU/9+.19*sin(i*1.77)
		var h=14.+7.*sin(i*3.67)
		water.frame=Transform3D(Basis(U,-a),polar(a,49.,h-.65))
		for j in 9:
			var x=(j-4)*.88
			var w=rng.randf_range(.42,.72)
			var f=rng.randf_range(.5,1.8)
			var c=Color("0888aa").lerp(Color("79e4ec"),rng.randf())
			var last=[]
			for k in 19:
				var t=k/18.
				var p=Vector3(x+sin(t*9.+j)*.32,-(h+47.)*t*t,f+8.*t-9.*exp(-t*19.))
				var d=X*w*(1.+t*.66)
				if k:water.quad(last[0],last[1],p+d,p-d,c,(k-1)/18.,t)
				last=[p-d,p+d]
		for j in 14:
			water.oval(Vector3(rng.randf_range(-6,6),-h-47.,9.+rng.randf()*4),Vector3(2,1.2,2),Color("b1edef"),0.,6)

func bush(p,r,flower=false,orange=false):
	var c=Color("c73310") if orange else Color("204f40")
	var b=Color("ff951c") if orange else Color("89af36")
	for i in 6+quality*3:
		var v=polar(rng.randf()*TAU,rng.randf()*r,rng.randf_range(-.23,.61)*r)
		var s=r*rng.randf_range(.24,.59)
		var shade=c.lerp(b,clampf(.3+v.y/r*.61+rng.randf_range(-.21,.27),.03,.99))
		var basis=Basis(Z,rng.randf_range(-.55,.55))*Basis.from_scale(Vector3(s*1.38,s*.87,s))
		crowns.append([Transform3D(basis,p+v),shade])
		if orange or flower:
			for k in 3+quality*2:
				var scale_factor=s*rng.randf_range(.18,.44)
				var at=p+v+polar(k*2.4,s*.89,rng.randf_range(-.65,.78)*s)
				var leaf_basis=Basis(U,k*2.4).scaled(Vector3(scale_factor,scale_factor*.7,scale_factor))
				crowns.append([Transform3D(leaf_basis,at),shade.lightened(.08)])
		if flower and i%2==0:
			for j in 3:
				var q=p+v+U*s*.73+polar(j*2.,s*.57)
				flowers.append(Transform3D(Basis(U,j*2.).rotated(X,.78).scaled(Vector3.ONE*rng.randf_range(.11,.2)),q))

func garden(random):
	rng=random
	for s in [-1,1]:
		for i in 7:
			var a=s*[.21,.395,.515,1.025,1.27,1.89,2.45][i]
			var p=polar(a,22.72,.49)
			bush(p,.92,true)
			if i<6:
				for j in 5+quality:
					var q=polar(a+sin(j*.63)*.023,27.91-j*.73,4.54-j*.56)
					bush(q,.78,true)
		for i in 4:
			var a=s*(1.54+i*.26)
			var p=polar(a,31.,-7.)
			crag(p-U*46.,5.1,46.62,Color("595671"),10,false)
			wood.curve([p,p+U*3.,p+U*3.+polar(a,-5.),p+U*4.+polar(a,-8.)],1.36,.63,Color("56302a"))
			var trunk=p+U*(11.+rng.randf()*4)
			wood.curve([p,p+U*7.,trunk+X*2-U*4,trunk],1.54,.39,Color("56302a"))
			for j in 7+quality*2:
				var end=trunk+polar(j*2.4,3.+rng.randf()*4.,rng.randf_range(.4,6.))
				wood.curve([trunk-U*2,trunk+U,end-U*3,end],.42,.08,Color("713f28"))
				bush(end,1.97,false,true)
				for k in [-1,1]:
					var tip=end+X*k*2.+U*1.38
					wood.rod(end,tip,.1,.025,Color("642d20"))
					bush(tip,1.32,false,true)
	for i in 44+quality*14:
		var a=rng.randf()*TAU
		var p=polar(a,24.24 if cos(a)<-.35 else 29.44,.0)
		var l=rng.randf_range(2.,9.)
		green.curve([p,p-U*3,p+X-U*l*.6,p-U*l],.095,.025,Color("40631e"),6,4)
		for j in 4:bush(p-U*l*j/4.,.94,false)
	for s in [-1,1]:
		for i in 9:
			var p=Vector3(s*(5.34+.49*i),.54+sin(i*.76)*.32,-21.68)
			bush(p,.84,true)
		for j in 5:
			var start=Vector3(s*(5.9+.74*j),2.85,-21.54)
			var end=start+Vector3(s*.44,-1.83+sin(j*13.)*.64,.56)
			green.curve([start,start+Z*.66,end-U*.04,end],.055,.012,Color("507336"),8,5)
			for i in 14:
				var q=start.lerp(end,i/14.)+Z*.29+X*.11*pow(-1.,i)
				green.oval(q,Vector3(.195,.088,.11),Color("628932"),-.8*pow(-1.,i),5)
	for i in 52:
		var a=TAU*(i+.5)/52
		var rim=24.18 if cos(a)<-.35 else 29.33
		var p=polar(a,rim,-1.7)
		bush(p,.63+rng.randf()*.56,i%4==0)
	for i in 126:
		var p=polar(rng.randf()*TAU,rng.randf_range(15.,22.3),.012)
		tri(p,p+X*.16,p+Z*.092,Color("e97f17"))

func flower_mesh():
	var g=preload("geometry.gd").new()
	for i in 6:
		var a=i*PI/3
		g.quad(U*.1,polar(a-.6,.63,.22),polar(a,1.,.5),polar(a+.6,.63,.22),Color("ff710d") if i%2 else Color("ffae1a"))
	g.oval(U*.31,Vector3(.4,.3,.4),LIGHT,0.,5)
	return g.mesh()
