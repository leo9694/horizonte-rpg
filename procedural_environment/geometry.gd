extends RefCounted
# Lote de geometria local. X à direita, Y acima, +Z em direção à plateia.
var pos:=PackedVector3Array()
var normals:=PackedVector3Array()
var colors:=PackedColorArray()
var uv:=PackedVector2Array()
var indices:=PackedInt32Array()
var frame:=Transform3D.IDENTITY
var quality:=1
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const GOLD=Color("e6a22f")
const LIGHT=Color("ffda74")
const STONE=Color("edcfac")
const IVORY=Color("ffe6c3")
const SHADE=Color("bc9282")
const TEAL=Color("128990")
const RED=Color("c5321e")

func vertex(p,n,c,t):
	pos.append(frame*p)
	normals.append((frame.basis*n).normalized())
	colors.append(c)
	uv.append(t)

func tri(a,b,c,col):
	var n=(c-a).cross(b-a)
	if n.length_squared()<1e-15:return
	var i=pos.size()
	n=n.normalized()
	vertex(a,n,col,Vector2.ZERO)
	vertex(b,n,col,Vector2.RIGHT)
	vertex(c,n,col,Vector2.ONE)
	indices.append_array(PackedInt32Array([i,i+1,i+2]))

func quad(a,b,c,d,col,v0=0.,v1=1.):
	var n=(c-a).cross(b-a)
	if n.length_squared()<1e-15:
		tri(a,c,d,col)
		return
	var i=pos.size()
	n=n.normalized()
	vertex(a,n,col,Vector2(0,v0))
	vertex(b,n,col,Vector2(1,v0))
	vertex(c,n,col,Vector2(1,v1))
	vertex(d,n,col,Vector2(0,v1))
	indices.append_array(PackedInt32Array([i,i+1,i+2]))
	if (d-a).cross(c-a).length_squared()>1e-15:indices.append_array(PackedInt32Array([i,i+2,i+3]))

func box(p,size,col):
	var x=X*size.x*.5
	var y=U*size.y*.5
	var z=Z*size.z*.5
	for s in [-1,1]:
		var o=p+s*y
		quad(o-x-z,o+x-z,o+x+z,o-x+z,col)
		o=p+s*x
		quad(o-y-z,o+y-z,o+y+z,o-y+z,col)
		o=p+s*z
		quad(o-x-y,o+x-y,o+x+y,o-x+y,col)

# Cantaria com quinas recortadas e duas bordas em bisel.
func ashlar(p,size,cut,col):
	var last=[]
	var bevel=minf(cut*.56,size.y*.24)
	for k in 4:
		var inset=bevel if k==0 or k==3 else 0.
		var x=size.x*.5-inset
		var z=size.z*.5-inset
		var h=size.y*.5
		var y=[-h,-h+bevel,h-bevel,h][k]
		var d=minf(cut,minf(x,z)*.65)
		var row=[]
		for pt in [Vector2(x-d,z),Vector2(x,z-d),Vector2(x,-z+d),Vector2(x-d,-z),Vector2(-x+d,-z),Vector2(-x,-z+d),Vector2(-x,z-d),Vector2(-x+d,z)]:
			row.append(p+Vector3(pt.x,y,pt.y))
		for j in 8:
			if k:quad(last[j-1],last[j],row[j],row[j-1],col.lightened(.17) if k==3 else col.darkened(.13 if k==1 else .0))
			if k==0 or k==3:tri(row[j-1],row[j],p+U*y,col)
		last=row

func polar(a,r,y=0.):
	return Vector3(sin(a)*r,y,-cos(a)*r)

# Extrusão de uma seção radial, também usada para as aduelas dos portais.
func sector(r,R,a,b,y,h,col,steps=1,bevel=0.):
	var e=minf(bevel,minf((R-r)*.3,h*.45))
	for j in steps:
		var l=lerpf(a,b,float(j)/steps)
		var t=lerpf(a,b,float(j+1)/steps)
		var A=polar(l,r,y)
		var B=polar(t,r,y)
		var C=polar(t,R,y)
		var D=polar(l,R,y)
		var H=U*(h-e)
		var p=polar(l,r+e,y+h)
		var q=polar(t,r+e,y+h)
		var m=polar(t,R-e,y+h)
		var n=polar(l,R-e,y+h)
		quad(p,q,m,n,col)
		quad(A,B,B+H,A+H,col.darkened(.09))
		quad(C,D,D+H,C+H,col)
		quad(A,B,C,D,col)
		if j==0:
			quad(A,D,D+H,A+H,col)
			if e>0:quad(A+H,D+H,n,p,col)
		if j==steps-1:
			quad(B,C,C+H,B+H,col)
			if e>0:quad(B+H,C+H,m,q,col)
		if e>0:
			quad(A+H,B+H,q,p,col.lightened(.2))
			quad(D+H,C+H,m,n,col)

func arc(p,r,R,a,b,depth,col,n=10):
	var old=frame
	frame=old*Transform3D(Basis(X,PI*.5),p)
	sector(r,R,a-PI*.5,b-PI*.5,-depth*.5,depth,col,n)
	frame=old

func bez(points,t):
	return points[0].bezier_interpolate(points[1],points[2],points[3],t)

# Anéis ligados por índices. O perfil pode ser circular ou elíptico.
func sweep(path,widths,col,sides=9,aspect=1.,axis=Vector3.BACK):
	var first=pos.size()
	var mirrored=frame.basis.determinant()<0
	var side=axis
	for j in path.size():
		var tangent=(path[mini(j+1,path.size()-1)]-path[maxi(j-1,0)]).normalized()
		if absf(side.dot(tangent))>.99:side=X if absf(tangent.x)<.9 else U
		var up=tangent.cross(side).normalized()
		side=up.cross(tangent)
		for i in sides:
			var a=TAU*i/sides
			var d=side*cos(a)+up*sin(a)*aspect
			var n=(side*cos(a)+up*sin(a)/aspect).normalized()
			vertex(path[j]+d*widths[j],n,col,Vector2(float(i)/sides,float(j)/(path.size()-1)))
			if j:
				var k=first+j*sides+i
				var l=first+j*sides+(i+1)%sides
				indices.append_array(PackedInt32Array([l,k,k-sides,l-sides,l,k-sides] if mirrored else [k,l,k-sides,l,l-sides,k-sides]))

func curve(points,r,R,col,steps=8,sides=8,aspect=1.,bulge=0.):
	var path=[]
	var widths=[]
	for i in range(steps+1):
		var t=float(i)/steps
		path.append(bez(points,t))
		widths.append(maxf(.001,lerpf(r,R,t)+sin(PI*t)*bulge))
	sweep(path,widths,col,sides,aspect)

func rod(a,b,r,R,col,n=8):
	sweep([a,b],[r,R],col,n)

func oval(p,size,col,tilt=0.,n=12):
	var path=[]
	var widths=[]
	for j in range(n+1):
		var a=PI*(.002+.996*j/n)
		path.append(p+Vector3(cos(a)*size.x,0,0).rotated(Z,tilt))
		widths.append(sin(a)*size.z)
	sweep(path,widths,col,n,size.y/size.z)

func mesh():
	var m=ArrayMesh.new()
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=pos
	arr[Mesh.ARRAY_NORMAL]=normals
	arr[Mesh.ARRAY_COLOR]=colors
	arr[Mesh.ARRAY_TEX_UV]=uv
	arr[Mesh.ARRAY_INDEX]=indices
	if pos.size():m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return m
