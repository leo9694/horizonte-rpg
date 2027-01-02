extends "geometry.gd"
var fabric=preload("geometry.gd").new()
var trim=preload("geometry.gd").new()

func pillar(p,h,w):
	trim.frame=frame
	var profile=[[0.,1.54],[.07,1.54],[.09,1.26],[.14,1.26],[.17,1.],[.79,.88],[.81,1.2],[.88,1.3],[.92,1.58],[1.,1.58]]
	for j in range(1,profile.size()):
		var a=profile[j-1]
		var b=profile[j]
		rod(p+U*h*a[0],p+U*h*b[0],w*a[1],w*b[1],IVORY if j%2 else STONE,12+quality*6)
	for f in [.132,.8,.926]:
		trim.rod(p+U*h*f,p+U*(h*f+.09),w*1.36,w*1.36,GOLD,14+quality*6)
	ashlar(p+U*h,Vector3(w*3.42,.24,w*3.42),w*.32,IVORY)
	ashlar(p+U*.07,Vector3(w*3.32,.16,w*3.32),w*.31,STONE)
	if w>.38 or quality==2:
		for j in 8:
			var dir=polar(j*TAU/8,1.)
			var mid=p+dir*w*1.18+U*h*.854
			var t=dir.cross(U)*w*.19
			var top=p+dir*w*1.5+U*h*.932
			var foot=p+dir*w*.975+U*h*.73
			trim.tri(foot,mid-t,mid+dir*.12,GOLD)
			trim.tri(foot,mid+dir*.12,mid+t,LIGHT)
			trim.tri(mid-t,top,mid+dir*.12,LIGHT)
			trim.tri(mid+dir*.12,top,mid+t,GOLD)
	if w>.38:
		for j in 10:
			var v=polar(TAU*j/10,w)
			rod(p+U*h*.18+v,p+U*h*.78+v*.89,.044,.041,IVORY,6)

func sun(p,r,g):
	g.arc(p,.002,r*.46,0,TAU,.09,LIGHT,24)
	for j in 12:
		var a=j*TAU/12
		var d=Vector3(cos(a),sin(a),0)
		var tangent=d.cross(Z)
		var q=p+d*r*.53
		g.tri(q-tangent*r*.105,q+tangent*r*.105,p+d*r,GOLD)

func flag(p,w,h):
	fabric.frame=frame
	trim.frame=frame
	trim.rod(p-Z*.92,p,.072,.072,GOLD)
	trim.rod(p-X*w*.76,p+X*w*.76,.056,.056,GOLD)
	trim.rod(p-U*.5,p+U*.88,.051,.051,GOLD)
	trim.rod(p+U*.86,p+U*1.31,.13,.004,LIGHT)
	for j in 16:
		var prev=[]
		for k in 2:
			var x=(j+k)/16.
			var tip=absf(x-.5)*.91
			var top=p+X*w*(x-.5)+Z*.084*sin(x*16.)
			var low=top-U*(h+tip)+Z*.075
			prev.append([top,low])
		fabric.quad(prev[0][0],prev[1][0],prev[1][1],prev[0][1],GOLD if j in [0,15] else RED.lerp(Color("e8471a"),.45+.35*sin(j*.86)))
		fabric.quad(prev[0][1],prev[1][1],prev[1][1]-U*.08,prev[0][1]-U*.08,GOLD,1.,1.)
	sun(p-U*h*.49+Z*.25,w*.45,trim)

func gate(a,r,h):
	frame=Transform3D(Basis(U,-a),polar(a,25.35))
	trim.frame=frame
	var w=.61 if r>2 else .39
	var o=U*h
	for s in [-1,1]:
		var p=X*s*(r+w)
		for row in 7:
			ashlar(p+U*(row+.5)*h/7.,Vector3(w*2.23,h/7.-.012,1.57),.09,STONE.darkened(.024*(row%3)))
		pillar(p+Z*.5,h,w)
		if r>2:
			pillar(p+U*h,2.62,.54)
			flag(p+X*s*.42+U*(h+2.4)+Z*1.64,1.29,4.47)
	for j in 17:
		var extent=w*2.14+(.29 if j==8 else .0)
		var center=PI*(j+.5)/17.
		var radial=Vector3(-cos(center),sin(center),0)
		for side in [-1,1]:
			var pin=o+radial*(r+.4*w)+Z*.755*side
			trim.oval(pin,Vector3(.081,.081,.078),GOLD,0.,6)
		arc(o,r,r+extent,PI*j/17+.002,PI*(j+1)/17-.002,1.61 if j==8 else 1.48,IVORY if j%3==1 else STONE,3)
	trim.frame=frame
	trim.arc(o+Z*.78,r+.04,r+.14,0,PI,.14,GOLD,44)
	arc(o,r+w*2.16,r+w*2.52,0,PI,1.76,IVORY,44)
	trim.arc(o+Z*.91,r+w*2.18,r+w*2.34,0,PI,.07,GOLD,44)
	sun(o+U*(r+w)+Z*1.01,w*1.5,trim)
	sun(o+U*(r+w)-Z*1.01,w*1.5,trim)
	trim.arc(o-Z*.91,r+w*2.18,r+w*2.34,0,PI,.07,GOLD,44)
	var key=o+U*(r+.05)+Z*1.055
	trim.quad(key-X*w*.5,key+U*w*.47,key+X*w*.5,key-U*w*.75,GOLD)
	trim.quad(key-X*w*.3+Z*.025,key+U*w*.26+Z*.025,key+X*w*.3+Z*.025,key-U*w*.5+Z*.025,TEAL)
	for i in 9:
		var angle=(i-4)*.192
		var ray=Vector3(sin(angle),cos(angle),0.)
		var tangent=ray.cross(Z)
		var foot=o+Z*.99+ray*(r+.21)
		trim.tri(foot-tangent*.067,foot+tangent*.067,foot+ray*(w*1.69),GOLD)

func retaining_wall(a,b,r,rng):
	# As juntas das fiadas são deslocadas em meia peça.
	for row in 3:
		var start=a-(b-a)*.5*(row%2)
		var end=start+b-a
		var c=SHADE.lerp(STONE,rng.randf_range(.16,.68))
		sector(r-.24,r+.28,start+.0005,end-.0005,-2.23+row*.68,.675,c,2,.055)
	trim.frame=Transform3D.IDENTITY
	trim.sector(r+.18,r+.32,a,b,-.45,.102,GOLD,3)
	sector(r-.43,r+.43,a,b,-.27,.22,IVORY,3,.052)

func build(rng,span):
	var half=deg_to_rad(span*.5)
	for i in 96:
		var a=TAU*i/96.
		var b=TAU*(i+1)/96.
		if absf(wrapf((a+b)*.5,-PI,PI))<half:
			sector(22.85,29.4,a,b,-2,1.985,STONE,3)
			retaining_wall(a,b,29.24,rng)
			continue
		sector(22.85,24.22,a,b,-2,1.985,SHADE,3)
		retaining_wall(a,b,24.,rng)
		sector(23.85,24.3,a,b,-.32,.21,GOLD,3)
		sector(23.1,24.1,a,b,-.05,.97,STONE,3,.08)
		sector(22.99,24.22,a,b,.91,.18,IVORY,3,.04)
		if i%3==0:
			pillar(polar(a,23.62),1.68,.41)
			frame=Transform3D(Basis(U,-a),polar(a,23.62,1.32))
			trim.frame=frame
			sun(Z*.443,.32,trim)
			trim.rod(U*.46,U*.84,.21,.012,GOLD,8)
			frame=Transform3D.IDENTITY
	for s in [-1,1]:
		for gap in [[.182,1.04],[1.25,half]]:
			var count=ceili((gap[1]-gap[0])*12.)
			for i in count:
				var a=lerpf(gap[0],gap[1],float(i)/count)*s
				var b=lerpf(gap[0],gap[1],float(i+1)/count)*s
				for row in 8:
					var r=22.96+.74*row
					var h=.56*(row+1)
					sector(r,r+.74,minf(a,b)+.0004,maxf(a,b)-.0004,-.1,h+.1,STONE.darkened(rng.randf_range(.02,.17)),2)
					sector(r-.066,r+.745,minf(a,b)+.00042,maxf(a,b)-.00042,h-.14,.17,IVORY,3+quality,.044)
					if row%2==1:
						trim.frame=Transform3D.IDENTITY
						trim.sector(r-.023,r+.024,minf(a,b),maxf(a,b),h-.234,.039,GOLD,3)
					if row==7:
						for k in 5:
							sector(28.86,29.16,minf(a,b)+.0006,maxf(a,b)-.0006,k*.881,.87,STONE.darkened(rng.randf_range(.03,.19)),3,.04)
			var bays=roundi((gap[1]-gap[0])*28.4/3.45)
			var step=(gap[1]-gap[0])/bays
			var rad=step*14.2-.265
			for j in range(bays+1):
				var a=(gap[0]+j*step)*s
				var p=polar(a,28.43,4.48)
				pillar(p,2.08,.273)
				pillar(p+U*2.08,rad+.34,.235)
				if j==bays:
					if j%2==1:pillar(p+U*(2.42+rad),1.46,.23)
					break
				var b=a+step*s
				var mid=(a+b)*.5
				frame=Transform3D(Basis(U,-mid),polar(mid,28.43,6.56))
				arc(Vector3.ZERO,rad,rad+.37,0,PI,.76,STONE,9+quality*4)
				trim.frame=frame
				trim.arc(Z*.39,rad,rad+.073,0,PI,.044,GOLD,13)
				frame=Transform3D.IDENTITY
				var high=6.56+rad+.34
				trim.frame=Transform3D.IDENTITY
				trim.sector(27.89,28.95,minf(a,b),maxf(a,b),high+.24,.074,GOLD,3)
				sector(27.76,29.04,minf(a,b),maxf(a,b),high+.31,.14,STONE,3,.033)
				for block in 6:
					var u=lerpf(a,b,(block+.5)/6.)
					frame=Transform3D(Basis(U,-u),polar(u,28.026,high-.097))
					ashlar(Vector3.ZERO,Vector3(.26,.228,.32),.036,IVORY)
				frame=Transform3D.IDENTITY
				sector(27.92,28.93,minf(a,b),maxf(a,b),high,.25,IVORY,3,.055)
				if j%2==0:
					frame=Transform3D(Basis(U,-a),polar(a,27.76,high))
					pillar(Vector3.ZERO,1.02,.28)
					flag(Z*.83+U*.75,1.48,4.88)
					frame=Transform3D.IDENTITY
				fabric.frame=Transform3D.IDENTITY
				for k in 12:
					var points=[]
					for v in [k,k+1]:
						var f=v/12.
						var sag=sin((j+f)*PI*.5)
						var top=polar(lerpf(a,b,f),28.,high+1.61-1.07*absf(sag))
						points.append(top)
						points.append(top-U*.66+Z*.12)
					fabric.quad(points[0],points[1],points[3],points[2],Color("f24614"),absf(sin((j+k/12.)*PI*.5)),absf(sin((j+(k+1)/12.)*PI*.5)))
		gate(s*1.145,1.64,2.65)
		frame=Transform3D.IDENTITY
		var foot=Vector3(s*7.4,0,-23.5)
		for i in 3:
			var w=2.76-i*.24
			rod(foot+U*i*.92,foot+U*(i+1)*.92,w,w-.14,STONE,10)
		ashlar(foot+U*2.74,Vector3(4.9,.24,3.8),.22,IVORY)
		trim.frame=Transform3D.IDENTITY
		for i in 3:
			var w=2.76-i*.24
			trim.rod(foot+U*(i*.92+.74),foot+U*(i*.92+.83),w-.055,w-.055,GOLD,10)
		ashlar(foot+U*1.55+Z*2.33,Vector3(1.48,1.69,.34),.145,IVORY)
		trim.ashlar(foot+U*1.55+Z*2.514,Vector3(1.23,1.42,.072),.106,TEAL)
		sun(foot+U*1.55+Z*2.568,.56,trim)
	gate(0.,3.16,5.14)
