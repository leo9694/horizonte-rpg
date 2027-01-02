extends "geometry.gd"

func build(rng):
	# Um leito contínuo aparece entre as placas, sem juntas físicas.
	sector(.01,23.04,0.,TAU,-.8,.79,SHADE,160)
	for ring in 12:
		var r=ring*1.91
		var count=maxi(5,roundi(TAU*(r+1)/2.85))
		var phase=rng.randf()
		var a=phase
		for i in count:
			var b=phase+TAU*(i+1+(rng.randf_range(-.17,.17) if i<count-1 else 0.))/count
			var c=STONE.lerp(Color("f5d8bc"),rng.randf()).darkened(rng.randf_range(.0,.075))
			sector(r+.018,r+1.892,a+.014/(r+1),b-.014/(r+1),-.04,.04,c,maxi(2,ceili((b-a)*16)),.015)
			if i%6==1:
				var p=polar(a,r+1,.001)
				for j in 4:
					var q=p+polar(a+1.5+rng.randf_range(-.65,.65),rng.randf_range(.08,.24))
					tri(p,q,p+polar(a,.012),SHADE)
					p=q
			a=b

func disk(p,r,col,n=48):
	for j in n:tri(p,p+polar(TAU*j/n,r),p+polar(TAU*(j+1)/n,r),col)

func stroke(points,w,col,h,outline=.0,taper=1.):
	var last=[]
	for j in 33:
		var t=j/32.
		var p=bez(points,t)+U*h
		var tangent=(bez(points,minf(1.,t+.002))-bez(points,maxf(0.,t-.002))).normalized()
		var n=tangent.cross(U)
		var width=w*pow(sin(t*PI),.72)*taper+w*(1.-taper)
		var row=[p-n*(width+outline),p-n*width,p+n*width,p+n*(width+outline)]
		if j:
			for k in 3:
				if k==1 or outline>0:quad(last[k],last[k+1],row[k+1],row[k],col if k==1 else GOLD)
		last=row

func bird():
	var root=Vector3(-2,0,-5.4)
	for j in 4:
		var s=float(j)
		stroke([root,Vector3(-5,0,-6+s*.35),Vector3(-9,0,-4+s*.44),Vector3(-9+s*.49,0,1-s*.55)],.3,TEAL,.006+j*.0006,.046)
	for j in 10:
		var t=j/9.
		var end=Vector3(-7.9+9.8*t,0,-4.55-4.3*sin(t*1.96))
		var start=root+Vector3(-1.45+3.35*t,0,.44)
		stroke([start,start+Vector3(-1.6,0,-.9),end+Vector3(.48,0,1.6),end],.48,TEAL.lerp(Color("39c3b0"),t),.009+j*.0006,.052)
	for j in 7:
		var p=root+Vector3(-1.7+j*.57,0,.38)
		stroke([p,p-X,p-X*1.1-Z*1.4,p-X*.46-Z*2.36],.35,Color("1aaba5"),.016+j*.00045,.038)
	stroke([root-X*3.+Z*.48,root-X*.8-Z*1.14,root+X*2.5-Z*.74,root+X*3.+Z*.38],.69,TEAL,.02,.065)
	stroke([Vector3(-3,0,-5.35),Vector3(3.8,0,-3.6),Vector3(-.7,0,-6.55),Vector3(2.5,0,-6.3)],.214,Color("169898"),.021,.065,0.)
	var head=Vector3(2.57,.022,-6.28)
	disk(head,.45,GOLD)
	disk(head+U*.0008,.384,TEAL)
	disk(head+U*.0016+X*.14,.096,LIGHT,16)
	tri(head+X*.31-Z*.19,head+X*3.15+Z*.94,head+X*.3+Z*.18,GOLD)
	for j in 3:
		stroke([head-U*.022,Vector3(2,0,-6.8),Vector3(2.2,0,-7.1),Vector3(1.25+j*.4,0,-7.45-j*.24)],.11,GOLD,.023+j*.0005)

func emblem(rng):
	for r in [20.55,21.04]:
		sector(r-.045,r+.19,0.,TAU,-.015,.018,Color("a46221"),192)
		sector(r,r+.15,0.,TAU,-.01,.015,GOLD,192)
	for j in 64:
		var a=TAU*j/64.
		var p=polar(a,20.88,.006)
		var n=p.normalized()
		var d=n.cross(U)
		quad(p-n*.17,p-d*.25,p+n*.17,p+d*.25,LIGHT)
	for j in 16:
		frame=Transform3D(Basis(U,j*TAU/16),Vector3.ZERO)
		var tip=3.77+rng.randf_range(-.16,.26)
		stroke([X*1.18,X*2.6-Z*.92,X*2.62+Z*.6,X*tip],.245,GOLD,.004,.043)
		stroke([X*1.26,X*2.52-Z*.95,X*2.65+Z*.52,X*tip],.079,LIGHT,.005)
	for s in [0,1]:
		frame=Transform3D(Basis(U,s*PI),Vector3.ZERO)
		bird()
	frame=Transform3D.IDENTITY
	disk(U*.007,1.68,Color("b97121"))
	disk(U*.008,1.6,LIGHT)
	disk(U*.009,1.44,GOLD)
	disk(U*.010,1.29,Color("f9b938"))
