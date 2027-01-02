extends "channel.gd"
const V=preload("res://vfx/visuals.gd")
const U=Vector3.UP
const Z=Vector3.BACK
var socket
var upper
var guard
var fore
var palm
var fingers=[]
var emitter=Node3D.new()
var magic=Node3D.new()
var side
var low
var index
var reach=1.46

func build(smith,parent,anchor,id,g):
	index=id
	side=signf(anchor.x)
	low=anchor.y<1.
	socket=Node3D.new()
	parent.add_child(socket)
	socket.position=anchor
	guard=smith.piece(socket,"pauldron")
	if low:guard.scale=Vector3.ONE*.68
	upper=smith.piece(socket,"bone")
	fore=smith.piece(upper,"cuff",U*reach)
	palm=smith.piece(fore,"palm",U*reach)
	for i in 5:
		var n=i-2.
		fingers.append(smith.piece(palm,"finger",Vector3(n*.101,0,.337-absf(n)*.037)))
	palm.add_child(emitter)
	emitter.position=Vector3(0,.58,.4)
	emitter.add_child(magic)
	equip(g)

func equip(g):
	spell=g
	for node in magic.get_children():node.queue_free()
	V.glyph(magic,V.STAR,Vector3.ZERO,1.21,g.color,false,2.,.11,.79,.39)
	match g.base:
		0:
			V.glyph(magic,V.FIRE,Vector3.ZERO,1.65,g.color,false,2.8,.17)
			V.glyph(magic,V.FLAME,Vector3.UP*.21,1.15,Color("ffbe40"),false,1.5,.14,.91)
			V.motes(magic,Vector3.ZERO,g.color,1,32,.74)
		1:
			for i in range(-1,2):
				V.crystal(magic,Vector3(.23*i,.15,0),.86-absf(i)*.28,Vector3(i*.46,1,0))
		2:
			var paths=[]
			for j in 8:
				var path=PackedVector3Array([Vector3.ZERO])
				for k in range(1,7):
					path.append(Vector3(cos(j*PI/4.),sin(j*PI/4.),sin(j))*k*.109+Vector3(.07*sin(k*3.+j),.082*cos(k*2.),0))
				paths.append([path,.059])
			V.ribbon(magic,paths,g.color,"bolt")
	enter(State.Idle)
	cooldown=0.

# A mão descreve um arco e o cotovelo dobra para fora sem esticar os ossos.
var hand_goal=Vector3.ZERO
var last_aim=Vector3.BACK
var energy=0.
func pose(t,dt,awake,weak,phase,other,gesture):
	var a=progress()
	var load=0.
	var thrust=0.
	var recoil=0.
	match state:
		State.Anticipation:load=a*.38
		State.Charging:
			load=.38+.62*a
			thrust=.18*smoothstep(.65,1.,a)
		State.Casting:
			load=1.
			thrust=.18+.82*a
		State.FollowThrough:
			load=1.-a
			thrust=1.-a
			recoil=sin(a*PI)
	var breath=.095*sin(t*1.75+index*2.)
	var rest=Vector3(side*1.94,.16+breath,1.05)
	if low:rest=Vector3(side*1.58,-1.52+breath,1.09)
	elif side>0:rest.y-=.61
	rest+=(gesture.swing+gesture.swing_fore)*.63*(1.-gesture.weight)
	if busy() and state!=State.FollowThrough:last_aim=socket.to_local(mark).normalized()
	var arc=[Vector3(1.52,1.82,-.48),Vector3(1.97,.86,.92),Vector3(1.34,.22,1.53)][spell.base]
	arc.x*=side
	var goal=rest.lerp(arc,load)
	goal.y+=sin(load*PI)*.37
	goal=goal.lerp((gesture.arm+gesture.fore)*reach,.39*gesture.weight)
	var aim=(last_aim+Vector3(side*.18,0,0)).normalized()
	goal=goal.lerp(aim*reach*1.97,thrust)
	goal.z-=recoil*.41
	goal.x=side*maxf(.33,goal.x*side)
	if low:
		goal.y=minf(-.47,goal.y-.88*load)
		goal.x=side*maxf(.92,goal.x*side)
	elif side<0:goal.y=maxf(-.49,goal.y)
	goal=goal.lerp(Vector3(side*1.16,-2.41,.66),weak)
	goal=goal.lerp(Vector3(side*.97,-1.43 if low else -.46,2.23),1.-awake)
	if other!=null:
		var end=socket.to_global(goal)
		var near=Geometry3D.get_closest_point_to_segment(end,other.fore.global_position,other.palm.global_position)
		goal.y-=maxf(0.,1.12-end.distance_to(near))
	var blend=1.-exp(-dt*(15.+25.*thrust))
	hand_goal=hand_goal.lerp(goal.limit_length(reach*1.97),blend)
	var axis=hand_goal.normalized()
	var pole=Vector3(side*.81,-1.,-.35).slide(axis).normalized()
	var elbow=hand_goal*.5+pole*sqrt(maxf(.001,reach*reach-hand_goal.length_squared()*.25))
	var hand_rotation=upper.quaternion*fore.quaternion*palm.quaternion
	upper.quaternion=Quaternion(U,elbow.normalized())
	var fore_rotation=Quaternion(U,(hand_goal-elbow).normalized())
	fore.quaternion=upper.quaternion.inverse()*fore_rotation
	var open=Quaternion(U,side*(.67+.16*load))*Quaternion(Vector3.RIGHT,-.21*load+weak)
	var cast=Quaternion(Z,aim)*Quaternion(Vector3.RIGHT,.56)
	palm.quaternion=fore_rotation.inverse()*hand_rotation.slerp(open.slerp(cast,thrust),blend)
	guard.rotation.z=lerp_angle(guard.rotation.z,side*(.22+.2*load+elbow.y*.16),blend)
	for i in fingers.size():
		var n=i-2.
		var curl=Vector3(-.33-.12*sin(t*2.+n)*awake+.43*load-.57*maxf(weak,1.-awake),n*(.16+.13*load),0)
		fingers[i].rotation=fingers[i].rotation.lerp(curl,blend)
	magic.visible=awake>.01 and weak<.995
	energy=lerpf(energy,awake*(1.-weak)*(.49+phase*.11+load*.89+breath)*(1.-thrust*.95),blend)
	magic.scale=Vector3.ONE*maxf(.001,energy)
	magic.rotation.y=t*(1.8 if spell.base==2 else .9)
	magic.position.y=breath
