extends "geometry.gd"

var plume=1.
func build(sign_x):
	var sign_dir=float(sign_x)
	frame=Transform3D(Basis.from_scale(Vector3(sign_dir,1,1)),Vector3(-sign_dir*7.4,0,-23.5))
	var bone=Color("ffebce")
	var feather=Color("f9ddbc")
	var n=12+quality*4
	for s in [-1,1]:
		var base=Vector3(s*.48,2.85,s*.53)
		var knee=base+Vector3(-.4,1.28,0)
		var hip=base+Vector3(.06,3,0)
		rod(base,knee,.125,.104,GOLD,10)
		oval(knee,Vector3(.165,.2,.16),GOLD)
		rod(knee,hip,.11,.21,GOLD,10)
		for j in [-1,0,1]:curve([base,base+X*.32,base+X*.42,base+X*.84+Z*j*.37-U*.07],.105,.012,GOLD,5)
	# Peito e pescoço em S
	oval(Vector3(-.22,6.18,0),Vector3(2.33,1.31,1.29),bone,.59,n)
	curve([Vector3(1,6.62,0),Vector3(2.77,8.32,0),Vector3(-.72,8.33,0),Vector3(.46,9.78,0)],.84,.405,bone,25,n,1.,-.15)
	curve([Vector3(.46,9.78,0),Vector3(.68,10.06,0),Vector3(1,10.2,0),Vector3(1.5,10.18,0)],.41,.355,bone,9,n)
	oval(Vector3(1.44,10.18,0),Vector3(.96,.54,.56),bone,-.16,n)
	curve([Vector3(2.01,10.12,0),Vector3(2.77,10.01,0),Vector3(3.4,9.72,0),Vector3(4.25,9.41,0)],.28,.006,GOLD,12,12)
	for j in 6:
		var p=Vector3(.75+j*.21,10.4,0)
		curve([p,p+U*.45,p-X*.87+U*.43,p-X*(2.15-j*.34)+U*(.32+j*.26)*plume],.19,.007,GOLD,8,8,.81,.06)
	for s in [-1,1]:
		var eye=Vector3(1.89,10.25,.49*s)
		oval(eye,Vector3(.19,.125,.055),GOLD,-.33)
		oval(eye+Z*s*.038,Vector3(.098,.079,.048),Color("453342"))
		curve([eye-X*.05,eye-X*.5+U*.28,eye-X*.97+U*.16,eye-X*1.67+U*.35-Z*.25*s],.075,.012,GOLD)
		oval(Vector3(-.5,6.2,s*1.01),Vector3(2.05,1.18,.54),feather,.56,n)
		for row in 3:
			for j in 7:
				var t=j/6.
				var p=Vector3(-1.44+2.58*t,6.52+.28*sin(t*PI)+row*.31,s*(1.03+.32*sin(t*PI)+row*.058))
				var q=p+Vector3(-2.5+1.55*t+.39*row,-3.13+1.52*t+.55*row,-.38*s)
				var col=feather.lerp(IVORY,.15*row+.06*j)
				var a=p+Vector3(-.13,-.65,.31*s)
				var b=q+Vector3(.72,.6,.32*s)
				curve([p,a,b,q],.08,.006,GOLD,9,7,2.35,.136)
				curve([p,a,b,q+U*.14+X*.15+Z*.04*s],.084,.006,col,10,8,2.05,.155)
	for i in 5:
		var p=Vector3(-1.48,5.62,i*.27-.54)
		curve([p,p-X,p-X*1.75-U,p-X*(2.62-.16*i)-U*2.33],.32,.006,bone,12,8,1.27,.17)
	frame=Transform3D.IDENTITY
