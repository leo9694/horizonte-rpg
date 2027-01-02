extends "kit.gd"
func flame(p,s,c=FIRE):
	var b=batch(3)
	b.sweep([p,p+U*s*.26,p+U*s*.64+X*s*.09,p+U*s-X*s*.11],[s*.12,s*.23,s*.14,.004],c,8)
	b.sweep([p+Z*s*.12,p+U*s*.24+Z*s*.19,p+U*s*.64+Z*s*.07],[s*.08,s*.12,.001],c.lightened(.55),7)
func candles(p,n):
	for i in n:
		var v=p+X*(i-(n-1)*.5)*.19+Z*rnd(-.1,.1)
		var h=rnd(.14,.51)
		turned(v,[[0,.083],[.025,.093],[.06,.063],[h,.063],[h+.01,.003]],Color("ffdfaa"),7)
		if detail:
			line(v+Z*.06+U*h,v+Z*.06+U*h*.56,.017,Color("fff0cc"))
		flame(v+U*h,.17,Color("ffd477"))
func brazier(p,spectral=false):
	shade(p,1.4,1.4)
	var col=ICE if spectral else FIRE
	block(p+U*.19,1.16,.38,1.16,STONE)
	turned(p,[[.32,.55],[.49,.55],[.64,.36],[1.35,.31],[1.46,.44],[1.52,.56],[1.66,.64],[1.7,.02]],IRON,14)
	for y in [.5,1.45,1.65]:line(p+U*y,p+U*(y+.07),.62 if y>1 else .53,GOLD,0,14)
	for j in 6:flame(p+U*1.71+radial(j*TAU/6,.26),rnd(.53,1.18),col)
	shine(p+U*2.24,col,5.,8.)
	motes(p+U*2.,col,1)
	solid(p+U*.8,1.,1.6,1.)
func banner(p,h):
	line(p-X*.85,p+X*.85,.056,GOLD)
	for side in [-1,1]:
		ball(p+X*side*.85,.095,.095,.095,GOLD)
	var b=batch(2)
	for i in 14:
		var a=i/14.
		var x=a*1.42-.71
		var y=-h+.53*absf(x)+rnd(0,.16)
		var z=.078*sin(a*PI*5.)
		var col=Color("831d38").lightened(.06+.05*sin(a*PI*5.))
		if i in [0,13]:col=GOLD
		var v=p+X*x+Z*z
		b.quad(v,v+X*.104+Z*(.078*sin((a+1./14.)*PI*5.)-z),v+X*.104+U*y+Z*(.078*sin((a+1./14.)*PI*5.)-z),v+U*y,col)
	var center=p-U*h*.42+Z*.116
	for s in [-1,1]:
		for i in 7:
			var q=center+Vector3(s*.36*sin(i*.32),-.39*cos(i*.32),0)
			b.tri(q,q+Vector3(.11*s,.13,0),q+U*.12,GOLD)
	b.quad(center-U*.22,center-X*.082,center+U*.22,center+X*.082,GOLD)
func tomb(p,broken=false,large=false):
	var old=frame
	frame*=at(p)
	var k=1.46 if large else 1.
	shade(Vector3.ZERO,1.54*k,2.24*k)
	block(U*.14,1.62*k,.28,2.86*k,tint(DARK))
	block(U*.34,1.45*k,.19,2.67*k,TRIM)
	for side in [-1,1]:
		block(X*side*.58*k+U*.7,.22*k,.65,2.43*k,tint(STONE))
		block(Z*side*1.14*k+U*.7,1.14*k,.65,.19*k,tint(STONE))
		for z in [-.93,.93]:
			block(Vector3(side*.69*k,.69,z*k),.105,.62,.18,TRIM,.022)
	cube(U*.47,1.12*k,.06,2.2*k,DARK)
	var base=frame
	if broken:frame*=at(X*.45,.24)
	block(U*1.05,1.55*k,.18,2.7*k,TRIM)
	block(U*1.21,1.38*k,.22,2.55*k,STONE,.14)
	ring(U*1.325,.42,.039,GOLD)
	cube(U*1.34,.085,.035,1.92*k,GOLD)
	cube(U*1.34+Z*.45,.72,.045,.075,GOLD)
	frame=base
	solid(U*.65,1.55*k,1.34,2.8*k)
	if not large:candles(Vector3(.41,0,1.69),4)
	else:shine(U*2.,ICE,4.,7.)
	frame=old
func skull(p):
	var ivory=Color("dbc596")
	ball(p+U*.17,.145,.155,.137,ivory)
	block(p+U*.067+Z*.05,.17,.115,.16,ivory,.025)
	for s in [-1,1]:
		ball(p+Vector3(s*.062,.17,.118),.048,.053,.027,Color("211832"),0,6)
	for j in 5:line(p+X*(j-2)*.032+Z*.132,p+X*(j-2)*.032+Z*.132+U*.06,.012,TRIM)
func niche(p):
	block(p+U*1.,2.32,2.02,.34,DARK)
	for s in [-1,1]:block(p+X*s*1.12+U*.8+Z*.23,.31,1.63,.75,STONE)
	arch(p+U*1.56+Z*.24,.97,.32,.68,9)
	for j in 3:
		var q=p+Z*.33+U*(.32+j*.61)
		block(q,2.08,.16,.81,TRIM)
		if detail:
			for k in 4:skull(q+X*(k-1.5)*.42+U*.08+Z*.18)
			line(q+U*.13+Z*.31-X*.87,q+U*.18+Z*.29-X*.4,.038,TRIM)
func statue(p):
	var old=frame
	frame*=at(p)
	shade(Vector3.ZERO,2.86,2.86)
	var marble=Color("a89585")
	for j in 3:turned(U*j*.23,[[0,1.63-j*.19],[.2,1.63-j*.19],[.23,.01]],tint(STONE),18)
	turned(Vector3.ZERO,[[.68,1.],[1.,.94],[2.2,.69],[3.2,.68],[3.65,.82],[3.94,.57],[4.42,.38]],marble,22)
	for i in 21:
		var a=i*TAU/21
		batch().sweep([radial(a,1.)+U*.7,radial(a+.14,.77)+U*1.68,radial(a,.6)+U*2.85,radial(a+.22,.76)+U*3.62],[.17,.144,.105,.084],tint(marble,.09),7)
	turned(U*3.78,[[0,.56],[.41,.64],[.83,.5],[1.13,.18],[1.22,.005]],marble,18)
	ball(Vector3(0,4.28,.51),.37,.48,.21,Color("0b0712"),0,15)
	for k in 3:
		var path=[]
		var widths=[]
		for j in 23:
			var a=PI*j/22.
			path.append(Vector3((.39+k*.051)*cos(a),4.09+(.69+k*.04)*sin(a),.711-.032*k))
			widths.append(.04)
		batch().sweep(path,widths,TRIM,7)
	for s in [-1,1]:
		batch().curve([Vector3(.49*s,3.58,.36),Vector3(.72*s,4.42,.67),Vector3(.32*s,4.84,.66),Vector3(0,4.92,.27)],.14,.078,TRIM,12)
		batch().sweep([Vector3(.68*s,3.6,0),Vector3(.92*s,2.94,.37),Vector3(.44*s,3.39,1.03),Vector3(.09*s,3.37,1.33)],[.36,.42,.33,.14],marble,11)
		ball(Vector3(s*.13,3.35,1.35),.17,.12,.21,TRIM)
	var lamp=Vector3(0,2.47,1.37)
	line(lamp,lamp+U*.84,.044,IRON)
	turned(lamp,[[0,.34],[.07,.38],[.12,.29],[.57,.29],[.66,.39],[.81,.1]],GOLD,8)
	line(lamp+U*.12,lamp+U*.57,.308,Color("ffbd41"),1,8)
	for j in 4:
		line(lamp+U*(.046+j*.19),lamp+U*(.084+j*.19),.354,IRON,0,10)
	for i in 8:
		var q=lamp+radial(i*TAU/8,.32)
		line(q+U*.09,q+U*.61,.026,IRON)
	shine(lamp+Z*.61,FIRE,.62,4.)
	solid(U*2.45,2.1,4.9,2.)
	for s in [-1,1]:candles(Vector3(1.26*s,0,1.18),6)
	frame=old
func chest(p):
	shade(p,1.35,1.)
	block(p+U*.37,1.46,.74,.87,WOOD)
	for i in 3:block(p+U*(.78+i*.1),1.47,.12,.88-.125*i,GOLD if i==0 else WOOD)
	for s in [-1,1]:cube(p+U*.51+X*s*.51,.085,1.02,.91,GOLD)
	block(p+Z*.47+U*.63,.22,.31,.06,GOLD)
	line(p+U*.79-X*.69+Z*.46,p+U*.79+X*.69+Z*.46,.027,FIRE,1)
	shine(p+U*1.26,FIRE,2.,4.)
	solid(p+U*.5,1.5,1.,.9)
func relics(p,index):
	var old=frame
	frame*=at(p)
	shade(Vector3.ZERO,1.52,1.42)
	match index%5:
		0:tomb(Vector3.ZERO,rng.randf()<.4)
		1:niche(-Z*.93)
		2:
			block(U*.18,1.65,.36,.91,STONE)
			block(U*1.01,1.25,1.65,.48,tint(TRIM),.15)
			ball(U*1.74,.62,.47,.23,STONE)
			for j in 6:line(Vector3(-.36,.78+j*.13,.25),Vector3(rnd(.17,.39),.78+j*.13,.25),.015,DARK)
			candles(Z*.74,5)
		3:
			turned(Vector3.ZERO,[[0,.35],[.11,.43],[.42,.32],[.85,.54],[1.08,.45],[1.17,.21],[1.28,.31],[1.32,.01]],tint(WOOD),14)
			candles(Z*.76,4)
			skull(X*.58+Z*.4)
		4:
			block(U*.54,1.66,1.08,.88,STONE)
			block(U*1.17,1.98,.19,1.15,TRIM)
			candles(U*1.27,7)
			shine(U*1.99+Z*.41,FIRE,2.5,5.)
	if index%5!=0:solid(U*.69,1.57,1.38,1.)
	frame=old
