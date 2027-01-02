extends "cave.gd"
func create():
	rng.seed=7318
	# Leito, curso central e a garganta aberta sob as pontes.
	for tile in [Vector3(60,-1.54,-4),Vector3(0,-3.85,0)]:
		var river=tile.x==0
		frame=at(tile)
		var w=11 if river else 34
		var h=41 if river else 32
		for x in range(-w,w):
			for z in range(-h,h):
				var p=Vector3(x*2,0,z*2)
				batch(4).quad(p,p+X*2,p+X*2+Z*2,p+Z*2,Color("075080"))
	frame=Transform3D.IDENTITY
	# Casca fechada atrás dos setores que ainda não entraram no raio de streaming.
	for i in 72:
		var a=i*TAU/72.
		var b=(i+1)*TAU/72.
		var q=Vector3(62,-4,0)
		var l=q+radial(a,1.)*Vector3(80.,0,107.)
		var r=q+radial(b,1.)*Vector3(80.,0,107.)
		batch().quad(l,r,r+U*30.,l+U*30.,Color("281e40"))
	for i in 54:
		var a=i*TAU/54.
		var q=Vector3(61,0,0)+radial(a,1.)*Vector3(68,0,78)
		rubble(q+U*9.,Vector3(12,rnd(10.,19.),10),ROCK)
		if i%2:spikes(q+U*16.,5.6,true)
	for i in 40:
		var p=Vector3(rnd(8.,118.),rnd(14.,18.),rnd(-72.,69.))
		rubble(p,Vector3(22,7,22),ROCK)
		spikes(p,5.3,true)
	cube(Vector3(60,22,0),148,1.,164,ROCK)
	for p in [Vector3(54,-3.,-35),Vector3(93,-3.,-2),Vector3(57,-3.,39),Vector3(18,-3.,27)]:
		rubble(p,Vector3(4.,7.,4.))
		crystals(p+U*4.8,2.6)
	for s in [-1,1]:
		for i in range(2,17):
			if absf(i*8.-72+18)<11.:continue
			rubble(Vector3(12*s,-5.,i*8.-72),Vector3(5.,rnd(7.,16.),5.4),ROCK)
	rubble(Vector3(0,-5.,-56),Vector3(12.,17.,9.))
	waterfall(Vector3(0,-4.,-49),13.,8.)
	for p in [Vector3(17,-2.,10.),Vector3(91,-2.,37.),Vector3(83,-2.,-35.)]:
		rubble(p,Vector3(6.7,17.,6.),ROCK,14)
		rubble(p+X*4.,Vector3(3.,10.,3.),ROCK)
		var old=frame
		frame=at(p,PI if p.z>0 else 0.)
		waterfall(Z*6.65,12.,3.93)
		rubble(X*3.65+Z*4.,Vector3(2.9,13.3,3.4),ROCK)
		rubble(-X*3.65+Z*4.,Vector3(2.9,13.3,3.4),ROCK)
		frame=old
		crystals(p+X*3.8+Z*3.8,4.2)
	for i in 16:
		var p=Vector3(90.+sin(i*.71)*1.7,-3.,-42.+i*5.3)
		if absf(p.z+18.)<6. or absf(p.z-18.)<6.:continue
		rubble(p,Vector3(4.37,rnd(10.,19.),5.66),ROCK,14)
		if i%3==0:
			crystals(p-X*3.,rnd(3.,5.))
			mushrooms(p-X*4.+U*1.55,9)
	frame=at(Vector3(85.,-1.53,4.),-PI*.5)
	waterfall(Vector3.ZERO,12.,5.3)
	return batches
