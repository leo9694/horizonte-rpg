extends RefCounted
const Batch=preload("res://procedural_environment/geometry.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const STONE=Color("937665")
const TRIM=Color("b69b80")
const DARK=Color("403344")
const ROCK=Color("514263")
const MOSS=Color("526337")
const GOLD=Color("db9743")
const IRON=Color("493242")
const WOOD=Color("895136")
const FIRE=Color("ff9238")
const ICE=Color("21ffda")
const GEM=Color("bd58ff")
var batches={}
var frame=Transform3D.IDENTITY
var rng=RandomNumberGenerator.new()
var green=RandomNumberGenerator.new()
var cfg
var detail
var lights=[]
var shapes=[]
var effects=[]
var decor=false
var wet
var decay
var count=0
func batch(mode=0):
	var key=mode+(10 if decor else 0)
	if not batches.has(key):batches[key]=Batch.new()
	var b=batches[key]
	b.frame=frame
	return b
func rnd(a,b):return rng.randf_range(a,b)
func tint(c,v=.13):return c.lerp(Color.WHITE if rng.randf()>.54 else Color.BLACK,rnd(0,v))
func radial(a,r):return Vector3(sin(a),0,-cos(a))*r
func at(pos,angle=0.):return Transform3D(Basis(U,angle),pos)
func cube(p,x,y,z,c,mode=0):
	batch(mode).box(p,Vector3(x,y,z),c)
	count+=1
func block(p,x,y,z,c,bevel=.07):
	if detail>0:batch().ashlar(p,Vector3(x,y,z),bevel,c)
	else:cube(p,x,y,z,c)
	count+=1
func shade(p,w,d):
	var b=batch(7)
	var x=X*w
	var z=Z*d
	var q=p+U*.024
	b.quad(q-x-z,q+x-z,q+x+z,q-x+z,Color.WHITE)
func solid(p,x,y,z):
	shapes.append([frame*at(p),Vector3(x,y,z),decor])
func disc(p,r,h):
	shapes.append([frame*at(p),Vector2(r,h),decor])
func line(a,b,r,c,mode=0,n=6):
	batch(mode).rod(a,b,r,r,c,n)
func ball(p,x,y,z,c,mode=0,n=8):
	batch(mode).oval(p,Vector3(x,y,z),c,0,n)
func turned(p,profile,c,n=12,mode=0):
	var path=[]
	var widths=[]
	for pair in profile:
		path.append(p+U*pair[0])
		widths.append(pair[1])
	batch(mode).sweep(path,widths,c,n)
	count+=1
func shine(p,c,power,reach):
	lights.append([frame*p,c,power,reach,decor])
func motes(p,c,kind=0):effects.append([frame*p,c,kind,decor])
func shaft(p,h,w,c):
	var b=batch(6)
	var t=p+Vector3(w*.74,h,0.)
	for i in 3:
		var d=radial(i*PI/3,w*.5)
		b.quad(p-d,p+d,t+d*.51,t-d*.51,c)
func ring(p,r,thick,c,mode=0):
	var old=frame
	frame=frame*at(p)
	batch(mode).sector(r-thick,r,0,TAU,0,.018,c,48)
	frame=old
func pillar(p,h,scale=1.,c=STONE):
	var old=frame
	frame=frame*at(p)
	shade(Vector3.ZERO,1.37*scale,1.37*scale)
	block(U*.17,1.2*scale,.34,1.2*scale,tint(c))
	turned(Vector3.ZERO,[[.3,.57*scale],[.43,.57*scale],[.55,.45*scale],[.65,.4*scale],[h-.7,.33*scale],[h-.55,.43*scale],[h-.4,.48*scale],[h-.26,.58*scale]],tint(c),12)
	for y in [.64,h-.63]:
		turned(U*y,[[0,.43*scale],[.06,.46*scale],[.14,.43*scale]],TRIM)
	block(U*(h-.14),1.25*scale,.3,1.25*scale,tint(TRIM))
	solid(U*h*.5,.88*scale,h,.88*scale)
	frame=old

func arch(p,r,thickness,depth,n=15,c=STONE):
	var old=frame
	frame=frame*Transform3D(Basis(X,PI*.5),p)
	for i in n:
		var offset=.1 if i==n/2 else 0.
		batch().sector(r-offset,r+thickness+offset,PI*(i/float(n)-.5)+.003,PI*((i+1.)/n-.5)-.003,-depth*.5,depth+offset,tint(c),2,.028)
	frame=old
func portal(w,h=3.25):
	for s in [-1,1]:pillar(X*s*(w*.5+.31),h,.83)
	arch(U*h,w*.5,.63,.85,15,TRIM)

func rubble(p,size,c=ROCK,n=9):
	var last=[]
	var phase=rnd(0,TAU)
	var skew=Vector3(rnd(-.22,.22),0,rnd(-.22,.22))
	var b=batch()
	for j in 5:
		var row=[]
		for i in n:
			var v=radial(phase+TAU*i/n+rnd(-.09,.09),[.77,1.,.9,.62,.04][j]*rnd(.85,1.13))
			v.y=[-.14,.18,.56,.85,1.][j]+rnd(-.09,.08)
			row.append(p+(v+skew*v.y)*size)
		if j:
			for i in n:b.quad(last[i-1],last[i],row[i],row[i-1],tint(c,.085))
		last=row
	count+=1
func seal(p,r,c):
	ring(p,r,.08,c)
	ring(p+U*.006,r*.91,.03,c)
	for i in 12:
		var a=TAU*i/12
		var q=p+U*.015
		var d=radial(a,r)
		var side=d.cross(U)*.096
		batch().quad(q+d*.14,q+d*.5+side,q+d*.89,q+d*.5-side,c)
	ring(p+U*.02,r*.23,.08,c)
