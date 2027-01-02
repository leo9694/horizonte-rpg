extends "relics.gd"
func crystals(p,h):
	var b=batch(1)
	for j in 6:
		var a=TAU*j/6.
		var root=p+radial(a,h*.15)
		var height=h*(1. if j==0 else rnd(.27,.76))
		var axis=(U+radial(a,rnd(.16,.67))).normalized()
		var tangent=axis.cross(X).normalized()
		var bitangent=axis.cross(tangent)
		var top=root+axis*height
		var tip=top+axis*height*.28+X*height*.06
		var n=rng.randi_range(4,7)
		var hue=tint(GEM,.19)
		for i in n:
			var ang=i*TAU/n
			var a1=(tangent*cos(ang)+bitangent*sin(ang))*height*.135
			var a2=a1.rotated(axis,TAU/n)
			b.quad(root+a1,root+a2,top+a2,top+a1,hue.darkened(.36 if i%2 else .18))
			b.tri(top+a1,top+a2,tip,hue.lightened(.27))
			if detail:line(top+a1,tip,.012,Color("f4aaff"),1,4)
	shine(p+U*h*.84,GEM,2.6,6.5)
func mushrooms(p,n):
	for i in n:
		var a=green.randf_range(0,TAU)
		var base=p+radial(a,green.randf_range(.05,.95))
		var h=green.randf_range(.24,1.12)
		var cap=base+U*h+radial(a,h*.2)
		var r=h*green.randf_range(.39,.63)
		batch().curve([base,base+U*h*.6,cap-U*h*.31,cap],h*.091,h*.053,Color("a2ded4"),5,7)
		turned(cap,[[0,r],[.13*r,r*.99],[r*.45,r*.74],[.61*r,r*.43],[.64*r,.001]],Color("11aea8"),12,1)
		if detail:
			for k in 13:
				line(cap-U*.04,cap+radial(k*TAU/13,r),.009,ICE,1,4)
			for k in 5:ball(cap+U*r*.55+radial(k*TAU/5,r*.45),.032,.025,.032,Color("afffe7"),1,5)
	shine(p+U*.72,ICE,2.1,4.8)
	motes(p+U*.65,ICE)
func growth(p,s=1.):
	for j in 15:
		var a=green.randf_range(0,TAU)
		var q=p+radial(a,green.randf_range(.05,.63)*s)
		var tip=q+U*green.randf_range(.16,.6)*s+radial(a,.32*s)
		var w=radial(a+PI*.5,.08*s)
		batch().quad(q,(q+tip)*.5+w+U*.09,tip,(q+tip)*.5-w,MOSS)
func roots(p):
	for i in 4:
		var base=p+X*green.randf_range(-.5,.5)
		var q=base-U*green.randf_range(1.,3.4)+Z*.37
		batch().curve([base,base+Z*.31-U*.96,q+X*.49+U*.7,q],.072,.009,Color("634132"),9,6)
		if wet>.38:
			for j in 6:
				var v=base.lerp(q,j/6.)
				batch().tri(v,v+X*.16,v-U*.18,MOSS)
func waterfall(p,h,w):
	# A queda nasce numa fenda com saliência e se abre em fios na base.
	for j in 5:
		var q=p-Z*2.72+U*j*h*.204
		rubble(q,Vector3(w*1.26,h*.31,2.59),ROCK,13)
	for side in [-1,1]:
		for j in 6:
			var q=p+X*side*(.59*w+rnd(.1,.71))+U*j*h*.181-Z*.77
			rubble(q,Vector3(w*.38,h*.35,1.58),tint(ROCK),11)
			if j in [1,4]:
				growth(q+U*h*.19+Z*1.19)
				crystals(q+Z*.84,.94)
		rubble(p+X*side*w*.53,Vector3(1.46,1.35,1.53),ROCK)
	for i in 23:
		var x=(i/22.-.5)*w*.71
		var a=p+X*x+U*(h+rnd(-.11,.16))-Z*.96
		var end=p+X*x*1.34+Z*rnd(.92,1.69)
		var width=w*rnd(.011,.029)
		var path=[a-Z*1.42,a,a+Z*.8-U*.11,a+Z*1.28-U*.59,a.lerp(end,.32)+Z*1.02,end]
		batch(5).sweep(path,[width,width,width,width*.76,width*.59,width*1.44],tint(Color("3885ba")) if i%3 else Color("c2fcff"),5)
		ball(end,.37,.21,.43,Color("86deff"),1)
		ball(end+Z*.37,.29,.08,.58,Color("9bcedf"),5)
	shine(p+U*1.45+Z,ICE,4.,9.)
	motes(p+Z,ICE,2)
func spikes(p,h,down=false):
	var axis=-U if down else U
	for i in 5:
		var q=p+radial(i*1.46,rnd(.1,.84))
		var s=rnd(.44,1.)*h
		var tip=q+axis*s+X*rnd(-.29,.29)
		batch().sweep([q-axis*.27,q+axis*s*.23,q.lerp(tip,.74),tip],[s*.27,s*.19,s*.067,.012],tint(ROCK),7)
func grotto(p,i,ceiling):
	var old=frame
	frame*=at(p)
	shade(Vector3.ZERO,2.,2.)
	var h=rnd(1.35,3.12)
	rubble(-Z*.45,Vector3(1.32,h*.52,1.19))
	solid(U*.59,1.65,1.32,1.55)
	if i%3==0:crystals(Vector3.ZERO,h)
	else:mushrooms(Z*1.13,6)
	growth(Z*1.49)
	if ceiling<0:return
	if i%2==0:spikes(U*ceiling,rnd(2.,4.),true)
	elif i%3==1:spikes(-Z*.86,2.)
	else:roots(U*ceiling)
	frame=old
func temple(p):
	var old=frame
	frame*=at(p)
	for j in 3:
		batch().sector(0.,4.35-j*.32,0,TAU,j*.15,.15,tint(STONE),28,.024)
	for i in range(1,8):
		pillar(radial(PI+i*TAU/8,3.18)+U*.44,4.7,.82)
	batch().sector(2.63,3.78,0,TAU,5.1,.66,STONE,32,.08)
	for y in [5.,5.68]:batch().sector(2.52,3.91,0,TAU,y,.16,TRIM,32)
	for j in 24:
		var a=j*TAU/24.
		block(radial(a,3.27)+U*5.46,.51,.52,.57,tint(TRIM),.085)
	ring(U*5.86,3.71,.15,GOLD)
	arch(-Z*2.7+U*3.24,1.91,.42,.65,13,TRIM)
	for s in [-1,1]:
		pillar(-Z*2.7+X*s*2.11+U*.4,2.9,.73)
		crystals(X*s*4.7,2.55)
	brazier(U*.45,true)
	disc(U*.19,3.86,.4)
	frame=old
func chain(p,h):
	for j in int(h/.19):
		var base=p-U*j*.19
		var axis=X if j%2 else Z
		for i in 8:
			var a=i*TAU/8
			var b=a+TAU/8
			line(base+axis*cos(a)*.064+U*sin(a)*.13,base+axis*cos(b)*.064+U*sin(b)*.13,.018,IRON,2,4)
func web(p):
	var prev=[]
	for j in 7:
		var a=j*PI/12
		var ray=(Z*cos(a)-U*sin(a))*1.87
		line(p,p+ray,.008,TRIM,0,4)
		if j:
			for t in [.28,.53,.87]:line(p+ray*t,p+prev*t,.006,TRIM,0,4)
		prev=ray
