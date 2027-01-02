extends "../cave.gd"
const PURPLE=Color("612599")
const BRONZE=Color("bd7b49")
const CURSES=[Color("ff6524"),Color("be54ff"),Color("51dcff")]

func mausoleum(r):
	var base=frame
	var radius=r.radius
	var h=r.height
	seal(Vector3.ZERO,radius*.56,BRONZE)
	for i in 3:
		var a=i*TAU/3
		var center=radial(a,radius*.36)
		seal(center,4.6,CURSES[i])
		sigil(center+U*.045,X,Z,3.,i)
		for j in 24:
			var t=a+(j-12)*PI/36.
			var p=radial(t,radius*.53)+U*.035
			var d=radial(t,.68)
			line(p,p+d,.051,BRONZE)
			line(p+d,p+d*.5+d.cross(U)*(.55 if j%2 else -.55),.05,BRONZE)
	for i in 24:
		var a=i*TAU/24.
		var skip=false
		for port in r.ports:
			if absf(angle_difference(port.angle,a))<.225:skip=true
		frame=base*at(radial(a,radius-3.3),-a)
		if not skip:
			pillar(Vector3.ZERO,h*.69,3.15,Color("655476"))
			if i%3!=1:arch(X*5.44+U*h*.68,4.92,1.17,2.2,17,Color("715b70"))
			rubble(U*15.-Z*2.4,Vector3(5.,16.,3.8))
			spikes(U*h,5.1,true)
			chain(U*(h-.5)+X*2.,rnd(8.,17.))
			if i%2:
				for j in 13:
					var p=Vector3((j-6)*.265,18.,1.58+.14*sin(j))
					var edge=p-U*rnd(6.,8.)
					batch(2).quad(p,p+X*.29,edge+X*.29,edge-U*rnd(.1,1.4),tint(PURPLE))
				line(Vector3(-2,18,1.6),Vector3(2,18,1.6),.09,GOLD)
			if i>1 and i<23:
				var post=frame
				frame*=at(X*4.65-Z*.53)
				for k in 3:
					block(U*(k*.24),6.-k*.54,.47,4.8-k*.6,STONE)
				solid(U*.49,4.89,.42,3.62)
				if i%4==1:
					frame*=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*1.7),U*.7)
					statue(Vector3.ZERO)
					for j in 9:
						var p=radial(j*TAU/9,.6)+U*4.81
						batch().rod(p,p+U*.56,.16,.01,GOLD)
				elif i%4==2:
					waterfall(-Z*.8,15.,2.4)
					mushrooms(Z*1.82,7)
				else:
					niche(U*.67)
					tomb(U*.7+Z*1.2,false,true)
					for j in 7:skull(Vector3(rnd(-2.,2.),.73,1.86+rnd(0.,.31)))
				frame=post
				if i%3:crystals(Z*1.5,3.25)
				else:roots(U*13.)
				brazier(Z*2.3,true)
				growth(Z*1.9)
		if i%4==0:
			if i!=0:shaft(Z*11.,h,5.6,Color("ab82ff"))
			motes(Z*9.+U*1.95,ICE,2)
			shine(Z*6.+U*6.,CURSES[i%3],5.,17.)
		var q=Z*7.+U*rnd(.08,.54)
		batch(6).quad(q-X*6.,q+X*6.,q+X*6.+Z*6.,q-X*6.+Z*6.,Color("8167cb"))
	frame=base*at(r.boss_spawn-r.pos)
	throne()
	frame=base
	shine(U*8.,Color("937fff"),7.,28.)
	motes(U*2.,GEM,3)

func sigil(p,x,y,size,i):
	var path=[]
	for j in 7:
		var a=j*TAU/6.
		path.append(p+(x*sin(a)+y*cos(a))*size)
	for j in 6:
		line(path[j],path[j+1],.073,CURSES[i],1)
		if i==2:line(p,path[j],.067,CURSES[i],1)
		elif i==1:line(path[j],path[(j+2)%6],.071,CURSES[i],1)
		elif j%2==0:
			line(path[j],p.lerp(path[j+1],.29),.09,CURSES[i],1)
			line(p.lerp(path[j+1],.29),path[j+2],.09,CURSES[i],1)

func throne():
	for j in 5:
		block(Vector3(0,j*.13,-.4),14.-j*.8,.22,9.-j*.97,Color("504357"))
		solid(Vector3(0,j*.13,-.4),14.-j*.8,.22,9.-j*.97)
	block(U*1.39-Z*.55,5.2,2.68,3.25,DARK,.22)
	solid(U*1.36-Z*1.47,5.2,2.72,1.44)
	block(U*6.8-Z*2.1,6.7,13.6,1.44,DARK,.37)
	solid(U*6.8-Z*2.1,6.7,13.6,1.44)
	for i in range(-6,7):
		var p=X*i*.51-Z*1.31
		var y=13.-absf(i)*.66
		turned(p,[[0,.33],[y-.55,.26],[y,.36],[y+1.46,.013]],TRIM)
		ball(p+U*y,.29,.29,.31,GOLD)
	for s in [-1,1]:
		var q=X*2.46*s
		block(q+U*2.,1.,3.84,3.5,IRON)
		var before=frame
		frame*=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*5.),q+U*3.36+Z*1.55)
		skull(Vector3.ZERO)
		frame=before
		pillar(X*5.65*s,12.,2.4)
		brazier(X*5.65*s+Z*2.,true)
	for i in 3:
		var q=Vector3((i-1)*5.4,15.4+(3. if i==1 else 0.),-.6)
		sigil(q,X,U,2.54,i)
		shine(q+Z*1.7,CURSES[i],6.,12.)
	shine(Z*4.+U*7.,Color("76cdff"),5.,14.)
