extends Node3D
const PROJECTILE_SCALE=preload("res://skill_dna.gd").PROJECTILE_SCALE
const BODY=preload("res://combat_body.gd")
const V = preload("res://vfx/visuals.gd")

var status:Dictionary={}
var caster_position:=Vector3.ZERO
var affected:Dictionary={}
var force:=1.
var area:=1.
var variant:=false
var school:=-1
func configure(kind:int,amount:int,scale_factor:float,hybrid:bool):
	force=float(amount)/preload("res://skill_dna.gd").DAMAGE[kind]
	area=scale_factor
	variant=hybrid

static func orb(parent,color,r,dark:=false) -> Node3D:
	var node:=Node3D.new()
	parent.add_child(node)
	node.scale=Vector3.ONE*r*2.
	if dark:
		V.black_flame(node,Vector3.ZERO,2.85,3.7,0.,1.)
		return node
	V.glyph(node,V.FLAME,Vector3.ZERO,2.3,color,false,3.,.13,.94,.75)
	V.glyph(node,V.STAR,Vector3.ZERO,1.45,color.lightened(.65),false,-1.8)
	return node

func damage(a: Vector3,b: Vector3,radius,amount):
	var hit := false
	for target in get_tree().get_nodes_in_group("magic_targets"):
		var p: Vector3 = target.global_position
		var nearest := a if a==b else Geometry3D.get_closest_point_to_segment(p,a,b)
		if (target.distance_to_path(a,b) if target.has_method("distance_to_path") else p.distance_to(nearest)) <= radius:
			var direction=Vector3.ZERO
			if target is BODY:
				direction=target.incoming(a,caster_position,b-a)
				target.take_damage(roundi(amount*force),true,direction,school)
			else:target.take_damage(roundi(amount*force))
			if not status.is_empty() and target.has_method("apply_status") and not affected.has(target):
				affected[target]=true
				if target is BODY:target.apply_status(status,caster_position,true,direction)
				else:target.apply_status(status,caster_position)
			hit = true
	return hit


# As rajadas mantêm o ponto escolhido no disparo mesmo se o jogador virar.
func fire(id:int,color:Color,origin:Vector3,start:Vector3,point:Vector3,power:int):
	var count := 1 if id==2 else power
	for i in count:
		if i>0:
			await get_tree().create_timer([0.067,0.067,0.0,0.12,0.16][id],false,true).timeout
		var part := get_script().new() as Node3D
		part.status=status
		part.school=id
		part.caster_position=origin
		part.affected=affected
		part.force=force
		part.area=area
		part.variant=variant
		add_child(part)
		match id:
			0,1:
				var offset := Vector3.ZERO
				if i>0:
					var side := start.direction_to(point).cross(Vector3.UP).normalized()
					offset = (side*cos(i*2.4)+Vector3.UP*sin(i*2.4))*0.42
				part.projectile(id,color,start+offset,point,power if i==count-1 else 0)
			2:
				part.beam(color,start,point,power)
			3:
				var spot := Vector3(point.x,0.08,point.z)
				if i>0:
					spot += Vector3(cos(i*2.4),0,sin(i*2.4))*sqrt(float(i)/power)*2.3*area
				part.lightning(color,spot,i%4==0)
			4:
				part.pulse(color,origin,i%4==0)
	while get_child_count()>0:
		await get_tree().physics_frame
	queue_free()

func reach(start:Vector3,dir:Vector3) -> float:
	return clampf((start.y-0.04)/-dir.y,0.05,24.0) if dir.y < -0.001 else 24.0

func projectile(id:int,color:Color,start:Vector3,point:Vector3,final_power:int):
	var dir := start.direction_to(point)
	var limit := reach(start,dir)

	var ball:=Node3D.new()
	add_child(ball)
	ball.position=start
	preload("res://projectile_audio.gd").track(ball,id,"magic_targets")
	var fireball:=id==0
	if fireball:
		V.glyph(ball,V.FLAME if variant else V.FIRE,Vector3.ZERO,.85,color if variant else Color.WHITE,false,3.,.09,1.,.45)
		V.glyph(ball,V.STAR,Vector3.ZERO,.42,Color("ffe578"),false,-2.2)
	else:
		V.crystal(ball,Vector3.ZERO,1.05,dir)
		V.glyph(ball,V.FLAME if variant else V.FROST,Vector3.ZERO,.68,color if variant else Color.WHITE,false,-3.,.08,.52,.45)
		if not V.reduced:
			var carrier:=Node3D.new()
			ball.add_child(carrier)
			carrier.quaternion=Quaternion(Vector3.BACK,dir)
			var rotator:=Node3D.new()
			carrier.add_child(rotator)
			for i in 3:
				var mini_ice=V.crystal(rotator,Vector3(cos(i*TAU/3.),sin(i*TAU/3.),0.)*.26,.26,Vector3.BACK)
				mini_ice.rotate_x(.4)
			rotator.create_tween().tween_property(rotator,"rotation:z",TAU*3,1.1)
	var tint:=Color("ff5514") if fireball else Color("46dcff")
	if variant:
		tint=color
		V.glyph(ball,V.RING,Vector3.ZERO,.98,tint,false,3.,.07)
	var tail:=V.ribbon(ball,[[PackedVector3Array([Vector3.ZERO,-dir*2.3]),.39]],tint,"fire" if fireball else "ice")
	var dust:=V.motes(ball,Vector3.ZERO,tint,2,26,2.)
	dust.quaternion=Quaternion(Vector3.BACK,-dir)
	var distance:=0.
	while distance<limit-.001:
		await get_tree().physics_frame
		var prev:=ball.position
		var step:=minf(limit-distance,get_physics_process_delta_time()*(22 if fireball else 30)*PROJECTILE_SCALE)
		distance+=step
		ball.position+=dir*step
		dust.material_override.set_shader_parameter("phase",distance*.12)
		tail.scale=Vector3.ONE*clampf(distance/2.,.05,1.)
		var contact:=false
		for target in get_tree().get_nodes_in_group("magic_targets"):
			if (target.distance_to_path(prev,ball.position) if target.has_method("distance_to_path") else target.global_position.distance_to(Geometry3D.get_closest_point_to_segment(target.global_position,prev,ball.position)))<=.72:
				contact=true
				break
		if contact: break
	var radius:=(1.3*sqrt(float(final_power)) if final_power>0 else .8)*area
	var at:=ball.position
	damage(at,at,radius,35 if fireball else 40)
	ball.queue_free()
	var ground:=Vector3(at.x,.045,at.z)
	var final:=final_power>0
	V.motes(self,at,tint,1,72 if final else 20,radius,.55)
	V.fade(V.glyph(self,V.FLAME if variant else (V.FIRE if fireball else V.FROST),at,.64,color if variant else Color.WHITE,false,2.8,.12,1.,.46),.43,1.+radius*.95)
	V.fade(V.glyph(self,V.WAVE,ground,.42,tint,true,0.,.17),.5,radius*5.)
	if final:
		V.flash(self,at,tint,3.+radius,3.,.44)
		V.distortion(self,at,1.5+radius,false,.45)
		if at.y<radius+1.2:
			V.fade(V.glyph(self,V.BURN if fireball else V.FROST,ground,1.65*radius,Color.WHITE,true),2.5,1.12)
		if fireball:
			for i in 3:
				var offset:=Vector3(randf_range(-.55,.55),.2,randf_range(-.55,.55))
				V.fade(V.glyph(self,V.SMOKE,at+offset,1.,Color("68534b"),false,.42,.12,.54),1.45,1.4+.46*radius,.54,1.45)
		else:
			for i in 9:
				var axis:=Vector3(cos(i*2.4),randf_range(.4,1.3),sin(i*2.4)).normalized()
				var spike=V.crystal(self,at,.48+radius*.2,axis)
				var tw=spike.create_tween().set_parallel()
				tw.tween_property(spike,"position",at+axis*radius*.77,.54).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(spike,"scale",Vector3.ONE*.01,.37).set_delay(.26)
			V.fade(V.glyph(self,V.SMOKE,at,1.3,color,false,.25,.06,.65),1.1,2.6,.65,.46)
	await get_tree().create_timer(2.55 if final else .6).timeout
	queue_free()

func beam(color:Color,start:Vector3,point:Vector3,power:int):
	var dir:=start.direction_to(point)
	var length:=reach(start,dir)
	var end:=start+dir*length
	var width:=sqrt(float(power))*area
	var paths:=[[PackedVector3Array([start,end]),.48*width]]
	var laser=V.ribbon(self,paths,color if variant else Color("aa57ff"),"beam")
	V.fade(laser,.55,1.)
	# Duas hélices volumétricas continuam visíveis quando a câmera olha pelo eixo do feixe.
	var across:=dir.cross(Vector3.UP).normalized()
	var up:=across.cross(dir)
	var coils:=[]
	for strand in 2:
		var curve:=PackedVector3Array()
		for i in 81:
			var t:=i/80.
			var a:=t*TAU*5.+PI*strand
			var r:=width*(.08+.15*sin(t*PI))*minf(1.,t*16.)
			curve.append(start+dir*length*t+(across*cos(a)+up*sin(a))*r)
		coils.append([curve,.032*width])
	var spline:=PackedVector3Array([start])
	for i in range(1,31):
		spline.append(start+dir*(length*i/30.)+across*randf_range(-.26,.26)*width+up*randf_range(-.22,.22)*width)
	coils.append([spline,.047*width])
	var spiral=V.ribbon(self,coils,color,"bolt")
	V.fade(spiral,.48,1.)
	damage(start,end,1.05*width,60*power)
	V.flash(self,start,color,4.,2.,.4)
	V.fade(V.glyph(self,V.STAR,start,.43+width*.073,color,false,2.,0.,1.,.45),.47,1.3)
	for i in range(1,mini(7,int(length/3.)+1)):
		var pos:=start+dir*i*3.
		var ring=V.glyph(self,V.RING,pos,.68*width,color,true,0.,.07)
		ring.quaternion=Quaternion(Vector3.BACK,dir)
		ring.create_tween().tween_property(ring,"position",pos+dir*3.,.42)
		V.fade(ring,.43,2.)
	V.motes(self,point,color,1,48,1.35*width,.47)
	V.distortion(self,point,width+1.,false,.46)
	await get_tree().create_timer(.64).timeout
	queue_free()

func lightning(color:Color,spot:Vector3,accent:bool):
	var paths:=[]
	var bolt:=PackedVector3Array([spot])
	var drift:=Vector3(randf_range(-1.,1.),0.,randf_range(-1.,1.))
	for i in range(1,23):
		var vertex:=spot+Vector3(randf_range(-.32,.32),i*.55,randf_range(-.32,.32))+drift*i*.09
		bolt.append(vertex)
		if i%3==0:
			var twig:=PackedVector3Array([vertex])
			var heading:=Vector3(randf_range(-1.,1.),-.85,randf_range(-1.,1.))
			for k in 5:
				twig.append(twig[-1]+heading*.39+Vector3(randf_range(-.25,.25),randf_range(-.15,.15),randf_range(-.2,.2)))
			paths.append([twig,.047])
	paths.append([bolt,.18])
	# Ramificações no chão persistem depois do clarão.
	if accent:
		var sparks:=[]
		for i in 7:
			var d:=Vector3(cos(i*TAU/7.),0.,sin(i*TAU/7.))
			var arc:=PackedVector3Array([spot])
			for j in range(1,8):
				arc.append(spot+d*j*.38+d.cross(Vector3.UP)*randf_range(-.22,.22))
			sparks.append([arc,.059])
		V.fade(V.ribbon(self,sparks,color,"bolt"),.5,1.)
	V.fade(V.ribbon(self,paths,color,"bolt"),.28,1.)
	V.fade(V.glyph(self,V.ARC,spot+Vector3.UP*2.7,5.6,Color.WHITE,false,0.,.06,.72),.34,1.,.72)
	V.fade(V.glyph(self,V.STAR,spot+Vector3.UP*.48,2.,color,false,2.,0.,1.,.62),.29,1.75)
	V.fade(V.glyph(self,V.WAVE,spot,.65,color,true,0.,.18),.38,8.*area)
	V.motes(self,spot,color,1,32,2.8*area,.45)
	if accent:
		V.flash(self,spot+Vector3.UP,color,6.,4.,.24)
	damage(spot,spot+Vector3.UP*10,2.8*area,75)
	await get_tree().create_timer(.53).timeout
	queue_free()

func pulse(color:Color,origin:Vector3,accent:bool):
	var at:=Vector3(origin.x,.09,origin.z)
	V.fade(V.glyph(self,V.WAVE,at,1.1,color,true,.62,.115),.56,12.*area)
	if accent:
		V.fade(V.glyph(self,V.RING,at+Vector3.UP*.22,1.,color,true,-.61,.14),.46,12.*area)
	V.motes(self,at,color,1,54,6.*area,.62)
	if accent:
		V.flash(self,origin+Vector3.UP,color,4.,1.6,.36)
		V.fade(V.glyph(self,V.SEAL,at,3.9,color,true,1.2),.68,1.6)
		V.fade(V.glyph(self,V.SHIELD,at,1.6,Color.WHITE,true,-.7,.08,.6),.59,7.*area,.6)
		V.distortion(self,at+Vector3.UP*.12,3.6,true,.36)
		for i in 7:
			var d:=Vector3(cos(i*TAU/7.),0.,sin(i*TAU/7.))
			var dust=V.glyph(self,V.SMOKE,at+d*1.8,.83,Color("e5d6ae"),false,.3,.04,.48)
			dust.create_tween().tween_property(dust,"position",at+d*5.9+Vector3.UP*.5,.62)
			V.fade(dust,.62,2.,.48)
	damage(at+Vector3.UP,at+Vector3.UP,6*area,50)
	await get_tree().create_timer(.72).timeout
	queue_free()
