extends Node3D
const D=preload("definition.gd")
const Arm=preload("arm.gd")
const V=preload("res://vfx/visuals.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var motion=preload("motion.gd").new()
var smith=preload("smith.gd").new()
var torso
var pelvis
var skirt
var mantle
var spine
var head
var jaw
var crown
var eyes
var legs=[]
var arms=[]
var clock=0.
var gait=0.
var stepping=-1
var next_step=0
var reaction=Vector3.ZERO
var sag=0.
var fall_start
var crown_start
var joints=[]
var actor

func build(bot,genes):
	actor=bot
	bot.add_child(self)
	motion.build(self)
	scale=Vector3.ONE*D.height()/8.55
	pelvis=smith.piece(self,"belt")
	skirt=smith.piece(pelvis,"skirt")
	spine=smith.piece(pelvis,"spine",U*.31)
	torso=smith.piece(spine,"chest",U*.2)
	mantle=smith.piece(torso,"mantle")
	head=smith.piece(torso,"cranium",U*2.96+Z*.085)
	jaw=smith.piece(head,"jaw")
	crown=smith.piece(head,"crown",U*.327-Z*.048)
	eyes=smith.piece(head,"eyes")
	for i in D.SOCKETS.size():
		var arm=Arm.new()
		arm.build(smith,torso,D.SOCKETS[i],i,genes[i])
		arms.append(arm)
		joints.append([torso,arm.socket,arm.fore,arm.palm,arm.emitter])
	for s in [-1,1]:
		var hip=Node3D.new()
		pelvis.add_child(hip)
		hip.position=X*.609*s
		var thigh=smith.piece(self,"bone")
		var shin=smith.piece(self,"greave")
		var foot=smith.piece(self,"boot")
		legs.append({"hip":hip,"thigh":thigh,"shin":shin,"foot":foot,"plant":Vector3.INF,"from":Vector3.ZERO,"goal":Vector3.ZERO,"side":s,"yaw":0.})
		joints.append([hip,shin,foot])
	joints.append([pelvis,spine,torso,head])
	animate(1.,0.,0.,0.,0,false,0.)

func segment(piece,a,b):
	piece.position=a
	piece.quaternion=Quaternion(U,a.direction_to(b))
	piece.scale.y=a.distance_to(b)/1.46

func ground(p):
	var ray=PhysicsRayQueryParameters3D.create(p+U*1.4,p-U*2.,1,[actor.get_rid(),actor.hero.get_rid()])
	var result=get_world_3d().direct_space_state.intersect_ray(ray)
	if result:p.y=result.position.y
	return p

func stride(dt,sit,death,speed):
	var stride_time=clampf(2.62/maxf(1.,speed),.122,.435)*sqrt(D.height()/9.)
	for i in legs.size():
		var leg=legs[i]
		var s=leg.side
		var step=motion.leg(s)
		var rest=to_global(Vector3(s*1.21,.015,s*.16+sit*2.49-death*.94))
		if not leg.plant.is_finite() or leg.plant.distance_to(rest)>5.:
			leg.plant=ground(rest)
			leg.yaw=rotation.y
		if stepping<0 and (i==next_step or speed<.1) and (rest.distance_to(leg.plant)>.43 or absf(angle_difference(leg.yaw,rotation.y))>.36):
			stepping=i
			gait=0.
			leg.from=leg.plant
			leg.goal=ground(rest+actor.velocity.slide(U)*stride_time*.68)
		var lift=0.
		if stepping==i:
			gait=minf(1.,gait+dt/stride_time)
			leg.plant=leg.from.lerp(leg.goal,smoothstep(0.,1.,gait))
			lift=sin(PI*gait)**2*lerpf(.27+minf(speed,11.)*.065,.32+step[1]*.64,motion.walk_weight*.65)
			leg.yaw=lerp_angle(leg.yaw,rotation.y,1.-exp(-dt*13.))
			if gait>=1.:
				stepping=-1
				next_step=1-i
				if speed>1.:V.motes(actor.get_parent(),leg.plant+U*.09,Color("a59088"),1,11,.73,.32)
		var p=to_local(leg.plant)+U*(lift+.014)
		leg.foot.position=p
		leg.foot.rotation=Vector3(lift*.24*(1.-gait),angle_difference(rotation.y,leg.yaw)+s*.21,0.)
		var ankle=p+U*.54
		var hip=to_local(leg.hip.global_position)
		var axis=hip.direction_to(ankle)
		var bend=(Vector3(s*.44,0,1)+step[0]*.55*motion.walk_weight).slide(axis).normalized()
		var knee=(hip+ankle)*.5+bend*sqrt(maxf(.13,3.71-hip.distance_squared_to(ankle)*.25))
		segment(leg.thigh,hip,knee)
		segment(leg.shin,knee,ankle)

func animate(dt,intro,turn,pitch,phase,stunned,death):
	clock+=dt
	var t=clock
	var sit=1.-smoothstep(2.35,4.57,intro)
	var collapse=smoothstep(.28,1.72,death)
	var speed=actor.velocity.slide(U).length()
	var lean=clampf(speed/20.,0,1)
	# A primeira metade do ciclo UAL levanta o pé direito.
	var cycle=(stepping+gait)*.5 if stepping>=0 else next_step*.5
	var source=motion.locomotion(t,dt,actor.velocity.slide(U).rotated(U,-rotation.y),cycle)
	var gestures=[]
	var twist=Vector3.ZERO
	var total=0.
	for arm in arms:
		var gesture=motion.attack(arm)
		gestures.append(gesture)
		twist+=gesture.torso
		total+=gesture.weight
	motion.attack_lean=motion.attack_lean.lerp(twist/maxf(1.,total),1.-exp(-dt*13.))
	sag=lerpf(sag,1. if stunned else 0.,1.-exp(-6.*dt))
	reaction=reaction.lerp(Vector3.ZERO,1.-exp(-dt*7.))
	var sway=sin(t*1.6)*.055+.14*sin(cycle*TAU)
	pelvis.position=Vector3(sway,4.+.054*sin(t*2.)-.18*lean+.097*lean*sin(PI*gait)-.93*sit-.65*sag-2.89*collapse-.16*absf(sway),0)
	pelvis.rotation=Vector3(.08*lean,-sway*.65,sway*.21)
	spine.rotation=Vector3(.045*sin(t)+.41*sag+.76*collapse+.1*lean,clampf(turn*.36,-.42,.42)+sway,.053*sin(t*.93)-sway*.28)
	torso.rotation=Vector3(reaction.z,.046*sin(t),-reaction.x)
	skirt.rotation.x=.11*sin(t*2.4)+.12*lean
	mantle.rotation.x=.1*sin(t*1.8)+.24*lean
	head.rotation=Vector3(.27*sit+.041*sin(t*1.45)+pitch*.57,clampf(turn*.61,-.74,.74)+.063*sin(t),.053*cos(t*1.3))
	jaw.rotation.x=.052+.19*pow(maxf(0,sin(t*1.68)),5)+.26*collapse
	eyes.scale=Vector3.ONE*maxf(.001,smoothstep(0.,.69,intro)*(1.-smoothstep(0.,1.,death))*(1.+phase*.17))
	var influence=(1.-sit)*(1.-collapse)*(1.-sag)
	pelvis.quaternion*=Quaternion.IDENTITY.slerp(source[0],.56*influence)
	spine.quaternion*=Quaternion.IDENTITY.slerp(source[1],.62*influence)
	head.quaternion*=Quaternion.IDENTITY.slerp(source[2],.36*influence)
	torso.rotation+=motion.attack_lean*.43*influence
	stride(dt,sit,collapse,speed)
	for i in arms.size():
		var arm=arms[i]
		arm.pose(t,dt,smoothstep(.7+i*.51,1.26+i*.51,intro),maxf(sag,smoothstep(0.,.69,death)),phase,arms[0] if arm.low else null,gestures[i])
		arm.guard.rotation.x=reaction.length()*sin(t*74.)
	if death>.51:
		if crown.get_parent()==head:
			crown.reparent(self)
			crown_start=crown.position
		var f=death-.51
		crown.position=Vector3(crown_start.x+minf(f,1.3)*1.4,maxf(.06,crown_start.y+1.4*f-6.*f*f),crown_start.z+minf(f,1.3)*2.)
		crown.rotation=Vector3(.44*sin(minf(f,1.3)*TAU/1.3),f,.48*sin(minf(f,1.3)*TAU/1.3))
	if death>1.7:
		var dissolve=smoothstep(1.7,3.85,death)
		if not fall_start:
			fall_start=[]
			for part in find_children("*","MeshInstance3D",true,false):
				if part.material_override==smith.material():fall_start.append([part,part.global_position,part.global_basis])
		for item in fall_start:
			var part=item[0]
			var dest=Vector3(item[1].x+sin(part.get_index()*19.),actor.position.y+.22,item[1].z+cos(part.get_index()*7.))
			part.global_transform=Transform3D(item[2].rotated(X,dissolve*1.47).scaled(Vector3.ONE*maxf(.002,1.-dissolve*dissolve)),item[1].lerp(dest,smoothstep(0.,.73,dissolve)))
			part.transparency=dissolve*dissolve
