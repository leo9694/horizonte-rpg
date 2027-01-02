extends "cave.gd"

func build(sector,settings,lod):
	cfg=settings
	detail=lod
	wet=clampf(sector.wet+cfg.humidity,0.,1.)
	decay=clampf(sector.get("decay",wet*.67)+cfg.damage,0.,1.)
	rng.seed=sector.sub.geometry if sector.has("sub") else hash([sector.seed,"geometry"])
	green.seed=sector.sub.plants if sector.has("sub") else hash([sector.seed,"plants"])
	if sector.has("ports"):room(sector)
	else:passage(sector)
	var arrays={}
	for mode in batches:
		var b=batches[mode]
		if not b.pos.size():continue
		var data=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=b.pos
		data[Mesh.ARRAY_NORMAL]=b.normals
		data[Mesh.ARRAY_COLOR]=b.colors
		data[Mesh.ARRAY_TEX_UV]=b.uv
		data[Mesh.ARRAY_INDEX]=b.indices
		arrays[mode]=data
	return {"arrays":arrays,"lights":lights,"effects":effects,"shapes":shapes,"count":count,"lod":lod}

func wall(r,a,b):
	var radius=r.radius
	var height=r.height
	var natural=r.region=="Caverna"
	var n=maxi(1,ceili((b-a)*radius/(2.55 if natural else 1.65)))
	var old=frame
	for i in n:
		var l=lerpf(a,b,float(i)/n)
		var t=lerpf(a,b,float(i+1)/n)
		var mid=(l+t)*.5
		var w=2.*radius*sin((t-l)*.5)
		frame=old*at(radial(mid,radius*cos((t-l)*.5)),-mid)
		solid(U*height*.5,w+.26,height+.8,.65)
		if natural:
			for j in 3:
				rubble(U*(j*height/3.)-Z*.21,Vector3(w*.99,height*.54,rnd(1.33,2.13)),tint(ROCK))
		else:
			cube(U*height*.5-Z*.32,w+.23,height+.1,.54,DARK)
			for j in (9 if detail else 5):
				var h=height/(9 if detail else 5)
				var v=U*(j+.5)*h
				if j%2 and detail:
					for s in [-1,1]:block(v+X*s*w*.25+Z*rnd(-.065,.06),w*.5-.015,h-.026,.54,tint(STONE,.19))
				else:block(v+Z*rnd(-.06,.084),w-.022,h-.025,.51,tint(STONE,.21))
			for y in [.22,height-.51]:block(U*y+Z*.13,w+.08,.31,.7,TRIM)
			if wet>.16 and rng.randf()<decay:rubble(Z*.22,Vector3(1.1,rnd(1.,3.),1.16))
		frame=old
		batch().sector(radius-.51,radius+2.6,l,t,-.54,.49,ROCK)
		if natural:batch().sector(radius-.26,radius+2.,l,t,0,height,ROCK)
	frame=old

func room(r):
	frame=at(r.pos)
	var base=frame
	var radius=r.radius
	var natural=r.region=="Caverna"
	disc(-U*.35,radius,.7)
	batch().sector(.001,radius,0,TAU,-.67,.613,DARK,48)
	var rows=ceili(radius/(1.24 if detail else 2.15))
	var dr=radius/rows
	for j in rows:
		var n=maxi(6,roundi(TAU*(j+.54)*dr/(1.76 if detail else 3.)))
		var a=rnd(0,TAU)
		for i in n:
			var l=a+i*TAU/n
			var gap=.009/((j+.6)*dr)
			batch().sector(maxf(.001,j*dr-.041),(j+1)*dr+.009,l+gap,l+TAU/n-gap,-.132,rnd(.122,.132),tint(STONE.lerp(ROCK,wet*.82),.19),2,.024)
	if r.island:
		for j in 30:
			var a=j*TAU/30
			rubble(radial(a,radius-1.36)-U*5.4,Vector3(2.1,5.17,2.1),ROCK)
			if j%3==0:ball(radial(a,radius+.88)-U*(1.5+r.pos.y),.66,.065,.67,Color("47e2e0"),4)
	else:
		var ports=r.ports.duplicate()
		ports.sort_custom(func(x,y):return x.angle<y.angle)
		for i in ports.size():
			var p=ports[i]
			var q=ports[(i+1)%ports.size()]
			var end=q.angle-q.half+(TAU if i==ports.size()-1 else 0.)
			wall(r,p.angle+p.half,end)
			frame=at(p.end,-p.angle)
			var width=radius*sin(p.half)*2.-.58
			if not natural or r.id==26:
				portal(width)
				var top=3.25+width*.5
				cube(U*(top+r.height)*.5,width+1.35,r.height-top+.2,1.22,STONE)
				solid(U*(top+r.height)*.5,width+1.35,r.height-top+.22,.8)
				for s in [-1,1]:banner(Vector3(s*(width*.5+.47),3.44,.61),2.33)
			else:
				for s in [-1,1]:rubble(X*s*(width*.5+1.04),Vector3(1.44,6.4,1.75),ROCK)
				spikes(U*9.,2.65,true)
			frame=base
		disc(U*(r.height+.55),radius+.85,1.)
		batch().sector(.001,radius+1.4,0,TAU,r.height,.49,ROCK if natural else DARK,40)
		for j in 18:
			var a=j*TAU/18
			if natural:
				rubble(radial(a,radius*.7)+U*(r.height-.85),Vector3(3.8,1.6,3.8))
			else:
				var b=a+TAU/18
				var h=r.height
				batch().quad(radial(a,radius)+U*(h-1.48),radial(b,radius)+U*(h-1.48),radial(b,radius*.43)+U*h,radial(a,radius*.43)+U*h,tint(STONE))
	if r.id==0:
		statue(-Z*2.1)
		seal(-Z*2.1,3.,GOLD)
		for s in [-1,1]:
			brazier(X*s*4.1+Z*1.5)
			pillar(X*s*5.-Z*4.8,6.9)
			banner(X*s*5.-Z*4.18+U*6.3,3.45)
		stairs(Vector3(0,0,7.),6.4,4.,1.1)
		frame=base*at(Z*10.89+U*1.1,PI)
		portal(5.4)
		cube(U*2.95-Z*.39,5.43,5.94,.21,Color("2d1924"))
		for i in range(-6,7):
			var v=X*i*.39
			line(v,v+U*(3.28+sqrt(7.29-v.x*v.x)),.058,IRON)
		for y in [.26,1.75,3.46]:cube(U*y,5.54,.14,.15,GOLD)
		solid(U*2.9,5.5,5.8,.31)
		frame=base
	elif r.id==18:
		seal(Vector3.ZERO,radius*.69,Color("9fb9aa"))
		for j in 7:
			var v=Vector3(0,.14+j*.071,-11.+j*2.53)
			batch(6).quad(v-X*11.,v+X*11.,v+X*11.+Z*5.,v-X*11.+Z*5.,ICE)
		shaft(-Z*5.,11.,6.5,ICE)
		for j in 26:
			var q=radial(j*TAU/26.,radius*.63)
			var side=q.normalized().cross(U)
			line(q-side*.38+U*.03,q+side*.38+U*.03,.043,ICE,1)
		for s in [-1,1]:
			var q=Vector3(3.9*s,0,-13.)
			pillar(q,8.,1.35)
			banner(q+U*7.2+Z*.89,4.12)
		arch(Vector3(0,7.6,-13.),3.41,.92,1.6,21,TRIM)
		for j in 9:
			var q=Vector3((j-4)*2.,0,-15.)
			rubble(q,Vector3(2.2,rnd(2.,6.),1.87),ROCK)
			spikes(q+U*12.,4.,true)
		tomb(-Z*4.,false,true)
		for s in [-1,1]:
			for t in [-1,1]:brazier(Vector3(s*4.6,0,-4.+t*4.2),true)
		for i in range(1,14):
			var q=radial(PI+i*TAU/14,radius*.81)
			pillar(q,rnd(3.6,10.4),1.52)
			rubble(q+X,Vector3(1.2,1.9,1.3))
		motes(U*.26,ICE,2)
	elif r.id==30:
		frame=base*at(-Z*1.6,-PI*.5)
		temple(Vector3.ZERO)
		frame=base
	elif r.name in ["Segredo","Tesouro"]:chest(r.reward-r.pos)
	elif r.name=="Descanso":
		seal(Vector3.ZERO,2.,TRIM)
		brazier(Vector3.ZERO,natural)
	elif not natural:seal(Vector3.ZERO,radius*.41,TRIM)
	if r.name=="Miniboss":ring(U*.012,radius*.72,.1,GOLD)
	if r.id==24:
		var v=Vector3(radius*.66,-1.5-r.pos.y,0.)
		rubble(v-Z*1.65,Vector3(2.75,11.,2.15),ROCK)
		waterfall(v,9.,1.83)
		solid(v+U*4.,2.7,9.,2.61)
	if r.island:
		shaft(X*4.,14.,6.,Color("68deff"))
		motes(U*5.,Color("5abcff"),3)
	if r.id==0:shaft(-Z*2.,7.8,3.,Color("ffd48c"))
	if natural and not r.island:
		for i in 2:ball(radial(i*PI+.84,radius*.42),1.25,.017,.83,Color("075080"),4)
	for p in r.ports:
		var local=p.end-r.pos
		shine(local*.78+U*2.9,ICE if natural else FIRE,r.light*3.4,8.)
	shine(U*4.,Color("8eabff") if natural or r.id==18 else Color("ffbd87"),r.light*3.5,13.)
	motes(U*2.2,ICE if natural else Color("ffd477"))
	if not cfg.decorate:return
	decor=true
	rng.seed=r.sub.decor
	var slots=maxi(4,int(TAU*(radius-1.6)/3.65))
	var offset=rnd(0,TAU)
	for j in slots:
		var a=offset+TAU*j/slots
		var ok=true
		for p in r.ports:
			if absf(angle_difference(a,p.angle))<p.half+2.3/radius:ok=false
		if r.id==0 and absf(angle_difference(a,PI))<.51:ok=false
		if not ok or rng.randf()>cfg.density*r.density:continue
		frame=base*at(radial(a,radius-2.),-a)
		if natural or (wet>.28 and rng.randf()<wet):
			grotto(Vector3.ZERO,j,-1. if r.island else r.height)
		elif r.id!=18:
			relics(Vector3.ZERO,j)
			if j%3==0:
				banner(Vector3(0,5.9,-1.49),2.95)
				shine(Z*1.52+U*1.6,FIRE,3.,6.6)
			if detail and j%4==0:chain(U*r.height,3.1)
			if j%5==2:motes(U*4.,TRIM,4)
			if j%4==1:roots(U*(r.height-.77))
		for k in int(6*decay)+2:
			var h=rnd(.09,.43)
			rubble(Vector3(rnd(-1.48,1.48),0,rnd(.7,1.38)),Vector3(h,h*.8,h*.87),ROCK,6)
	frame=base

func stairs(p,width,length,rise):
	var n=ceili(rise/.165)
	for j in n:
		var h=rise*(j+1)/n
		block(p+Z*length*(j+.5)/n+U*h*.5,width,h,length/n,TRIM)
	var old=frame
	frame*=Transform3D(Basis(X,-atan2(rise,length)),p)
	solid(Vector3(0,-.12,Vector2(length,rise).length()*.5),width,.37,Vector2(length,rise).length())
	frame=old

func passage(e):
	var w=e.width
	var n=e.points.size()-1
	var wood=e.kind=="wood"
	var bridge=wood or e.kind=="stone"
	for i in n:
		var a=e.points[i]
		var b=e.points[i+1]
		var d=(b-a).normalized()
		var side=U.cross(d).normalized()
		var len=a.distance_to(b)
		frame=Transform3D(Basis(side,d.cross(side),d),(a+b)*.5)
		var old=frame
		var wetness=clampf(smoothstep(-45.,46.,frame.origin.x)+cfg.humidity,0.,1.)
		solid(-U*.24,w,.48,len+.19)
		if wood:
			var planks=ceili(len/.37)
			for k in planks:
				cube(Z*len*((k+.5)/planks-.5)-U*.083,w+rnd(-.08,.1),.16,len/planks-.022,tint(WOOD,.23))
			for s in [-1,1]:
				var q=X*s*(w*.5-.13)
				cube(q-U*.26,.21,.3,len+.18,DARK)
				for t in [-1,1]:
					var post=q+Z*t*len*.5
					line(post-U*.41,post+U*1.22,.118,WOOD)
					for k in 3:line(post+U*(.84+.052*k),post+U*(.885+.052*k),.14,TRIM)
				for y in [.53,1.04]:
					var p=q+U*y
					batch().curve([p-Z*len*.5,p-Z*.51-U*.34,p+Z*.51-U*.34,p+Z*len*.5],.042,.042,TRIM)
				solid(q+U*.42,.18,.84,len+.02)
			if i%3==1:shine(U*2.,ICE,2.,7.)
			continue
		cube(-U*.33,w+.12,.46,len+.14,DARK)
		var rows=ceili(len/(.59 if e.stairs else 1.28))
		var cols=ceili(w/1.45)
		for k in rows:
			for j in cols:
				var p=X*w*((j+.5)/cols-.5)+Z*len*((k+.5)/rows-.5)
				if e.stairs:frame=old*Transform3D(Basis(X,asin(d.y)),p)
				var center=Vector3.ZERO if e.stairs else p
				block(center-U*.113,w/cols-.014,.23,len/rows-.009,tint(STONE.lerp(ROCK,wetness*.73)),.032)
				frame=old
		if bridge:
			for s in [-1,1]:
				var q=X*s*(w*.5-.19)
				block(q+U*.34,.48,.68,len+.1,STONE)
				block(q+U*.73,.61,.16,len+.1,TRIM)
				solid(q+U*.4,.49,.8,len+.1)
				pillar(q-Z*len*.5,1.29,.69)
				frame=old*at(q-U*(len*.5+.22),PI*.5)
				arch(Vector3.ZERO,len*.43,.48,.67,11)
				frame=old
			if i%2==0:brazier(X*(w*.5-.76)*(-1 if i%4 else 1))
			continue
		if e.kind=="secret" and i==1:
			for s in [-1,1]:
				banner(Vector3(s*.75,3.67,0),3.54)
				for k in 3:line(X*s*(1.12+k*.2),X*s*(1.12+k*.2)+U*4.,.045,IRON)
		var cave=wetness>.58
		var height=3.53+w*.5
		solid(U*height,w+1.,.48,len+.34)
		for s in [-1,1]:
			var wall_pos=X*s*(w*.5+.21)
			solid(wall_pos+U*height*.5,.53,height,len+.58)
			cube(wall_pos+U*height*.5,.66,height+.31,len+.61,ROCK if cave else DARK)
			if cave:
				for j in 3:rubble(wall_pos+Z*(j-1)*len*.39,Vector3(1.13,rnd(4.,6.8),len*.47),ROCK)
				if i%2==0:spikes(wall_pos-X*s*.79+U*height,2.8,true)
			else:
				for j in 5:
					for k in 3:
						var p=wall_pos+U*(j+.5)*.73+Z*((k-1)*len*.34)
						block(p-X*s*.23,.49,.706,len*.34-.015,tint(STONE))
				if i%2==0 and len>2.:
					pillar(wall_pos-X*s*.36,3.35,.73)
					frame=old*at(wall_pos-X*s*.86,-s*PI*.5)
					banner(U*3.32,2.18)
					frame=old
			if cfg.decorate and len>2.:
				decor=true
				var saved=rng
				rng=RandomNumberGenerator.new()
				rng.seed=hash([e.seed,i,s,"decor"])
				frame=old*at(wall_pos-X*s*.93,-s*PI*.5)
				if rng.randf()<cfg.density:
					if cave:
						if i%2==0:mushrooms(Vector3.ZERO,4)
						else:crystals(Vector3.ZERO,1.32)
					elif i%2:
						candles(Z*.32+X*1.28,5)
						shine(Z*.63+U*.68+X*1.25,FIRE,2.9,4.5)
						if detail and i%4==1 and s==1:web(U*3.38-Z*.52)
						if len>3.1 and w>5.5 and (s==1 or i%4==3):
							frame*=at(Z*.26,PI*.5)
							tomb(Vector3.ZERO)
					if wetness>.28:growth(Vector3.ZERO)
					if decay>.31:roots(U*(height-.68))
				frame=old
				rng=saved
				decor=false
		if cave:
			cube(U*height,w+.8,.7,len+.9,ROCK)
			rubble(U*(height-.76),Vector3(w*.86,1.79,len*.88),ROCK)
		else:
			arch(U*3.35,w*.5-.14,.32,len+.54,15,tint(STONE))
			if i%2==0:
				arch(U*3.35,w*.5-.51,.49,.67,15,TRIM)
				for s in [-1,1]:
					var v=X*s*(w*.5-.46)+U*3.52
					block(v,.91,.2,1.24,TRIM)
					block(v-U*.18,.76,.21,1.14,STONE)
					if detail:chain(v-X*s*.49+U*1.48,1.7)
			if i%2==0:
				shine(U*2.48,FIRE,3.45,7.5)
				if detail:
					for s in [-1,1]:
						var base=X*s*(w*.5-.56)+Z*len*.31
						candles(base,3)
		if i%2==1:
			var q=X*(w*.5-.94)*(-1 if i%4==1 else 1)+U*1.95
			shine(q+U*.33,FIRE.lerp(ICE,wetness),7.5,9.)
			if not cave:
				line(q-U*.6+X*sign(q.x)*.83,q-U*.39,.072,IRON)
				line(q-U*.6,q,.083,WOOD)
				turned(q-U*.18,[[0,.09],[.07,.18],[.19,.21]],IRON,9)
				flame(q,.56)
				motes(q,FIRE,1)
			else:motes(q,ICE)
		if i==n/2:shine(U*3.,Color("ffbf89").lerp(Color("73caff"),wetness),2.6,10.)
