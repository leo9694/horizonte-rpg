extends Node3D
const PROJECTILE_SCALE=preload("res://skill_dna.gd").PROJECTILE_SCALE

const V=preload("res://vfx/visuals.gd")
const P=preload("res://attack_pattern.gd")
const BODY=preload("res://combat_body.gd")
const ELEMENT=preload("res://vfx/element.gdshader")
var g:Dictionary
var target_group:="magic_targets"
var effect_owner=0
var max_range:=24.0
var walls=false
var floor_y=0.
func stop_at_wall(a:Vector3,b:Vector3)->Vector3:
	if not walls:return b
	var ray=PhysicsRayQueryParameters3D.create(a,b,1)
	var hero=get_tree().get_first_node_in_group("hero_hitbox")
	if hero and hero.get_parent() is CollisionObject3D:ray.exclude=[hero.get_parent().get_rid()]
	var hit=get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position if hit else b

var origin_point:=Vector3.ZERO
var affected:Dictionary={}
var geometry:Mesh
var surface:ShaderMaterial

func material(flat:bool) -> ShaderMaterial:
	return V.material(ELEMENT,{"form":g.form,"tint":g.color,"phase":float(g.code%71),"ground":flat,"opacity":1.})

func make_piece(parent,at:Vector3,dimensions:Vector3):
	var obj=V.mesh(parent,geometry,surface,at)
	obj.scale=dimensions
	return obj

func fire(gene:Dictionary,origin:Vector3,start:Vector3,point:Vector3,power:int):
	g=gene
	origin_point=origin
	surface=material(false)
	var sphere:=SphereMesh.new()
	sphere.radial_segments=g.facets if g.form in [0,2,9,10,12,14] else 16
	sphere.rings=4 if g.form in [0,2,9,10,12,14] else 9
	geometry=sphere
	if g.form in [4,10,14]:
		var shard:=CylinderMesh.new()
		shard.top_radius=.01
		shard.bottom_radius=.4
		shard.height=1.
		shard.radial_segments=g.facets
		shard.rings=0
		geometry=shard
	var count:=1 if g.base==2 else power
	if g.has("pattern"):
		if g.pattern!=0:count=3 if g.base==2 else maxi(3,power)
		await volley(origin,start,point,power,count)
	else:
		for i in count:
			if i>0: await get_tree().create_timer([.074,.074,0.,.137,.18][g.base],false,true).timeout
			var last:=i==count-1
			var pos:=point
			var dir:=start.direction_to(point)
			match g.base:
				0,1:
					var offset:=Vector3.ZERO
					if i>0 and not last: offset=(dir.cross(Vector3.UP)*cos(i*2.4)+Vector3.UP*sin(i*2.4))*.38
					projectile(start+offset,point,last,power)
				2:
					beam(start,point,power)
				3:
					if not last: pos+=Vector3(cos(i*2.4),0,sin(i*2.4))*g.radius*.52
					fall(Vector3(pos.x,.06,pos.z),last)
				4:
					impact(Vector3(origin.x,.06,origin.z),last,g.radius)
	# Mantém o emissor vivo até o último projétil, a zona e a dissipação terminarem.
	var flight:float=max_range/(g.velocity*PROJECTILE_SCALE) if g.base<2 else .42
	await get_tree().create_timer(flight+g.interval*g.repeats+1.1).timeout
	queue_free()

func volley(origin:Vector3,start:Vector3,point:Vector3,power:int,count:int):
	var dir=start.direction_to(point)
	var forward=dir.slide(Vector3.UP).normalized()
	if forward.is_zero_approx():forward=Vector3.FORWARD
	var right=forward.cross(Vector3.UP)
	var total:int=g.damage*power*(3 if g.pattern!=0 else 1)
	for i in count:
		var wait=P.delay(g,i,count)
		if wait>0.:await get_tree().create_timer(wait,false,true).timeout
		var last=i==count-1
		var lane=P.lane_at(i,count) if g.pattern!=0 else 0.
		var amount=roundi(total*float(i+1)/count)-roundi(total*float(i)/count)
		var radius:float=g.radius*P.radius_scale(g,i,count)
		match g.base:
			0,1:
				var aim=point
				if g.pattern==1:aim=start+dir.rotated(Vector3.UP,lane*g.spread*.16)*start.distance_to(point)
				projectile(start,aim,last,power,amount,lane if g.pattern==2 else 0.)
			2:
				var from=start
				var aim=point
				if g.pattern==1:aim=start+dir.rotated(Vector3.UP,(i-1)*g.spread*.18)*start.distance_to(point)
				if g.pattern==2:from+=right*lane*g.spread*1.9
				beam(from,aim,power,amount,last,radius)
			3:fall(P.zone_center(g,origin,point,i,count),last,amount,radius)
			4:impact(P.zone_center(g,origin,point,i,count),last,radius,amount)

func projectile(start:Vector3,point:Vector3,last:bool,power:int,amount:=-1,lane:=0.):
	var dir:=start.direction_to(point)
	var ball:=Node3D.new()
	add_child(ball)
	ball.position=start
	preload("res://projectile_audio.gd").track(ball,g.base,target_group)
	var sizes=[Vector3(.58,.52,.61),Vector3(.26,.38,.26),Vector3(.52,.45,.55),Vector3(.35,.68,.35),Vector3(.38,1.25,.38),Vector3.ONE*.54]
	var piece=make_piece(ball,Vector3.ZERO,sizes[g.form]*g.area)
	piece.quaternion=Quaternion(Vector3.UP,dir)
	if g.form in [0,2,5]:
		piece.create_tween().tween_property(piece,"rotation:x",TAU*1.5,1.7)
	if g.form==1: V.glyph(ball,V.FIRE,Vector3.ZERO,.52,g.accent,false,3.,.11)
	if g.form in [2,5]: V.glyph(ball,V.SMOKE,Vector3.ZERO,.88,g.color,false,1.,.09,.65)
	if not V.reduced:
		match g.form:
			0,2:
				for k in 4:
					var offset:=Vector3(cos(k*1.57),sin(k*1.57),.25)*.34
					var chunk=make_piece(ball,offset,Vector3.ONE*.16)
					chunk.rotation.z=k*1.57
				if g.form==2: V.glyph(ball,V.SMOKE,-dir*.62,1.45,Color("674f48"),false,.84,.18,.76)
			1: V.glyph(ball,V.STAR,Vector3.ZERO,.86,g.accent,false,3.)
			3:
				for i in 4:
					var bubble=V.glyph(ball,V.RING,-dir*i*.28,.63-i*.1,g.accent,true,1.1,.12)
					bubble.quaternion=Quaternion(Vector3.BACK,dir)
			4:
				for i in [-1,1]:
					var side=make_piece(ball,dir.cross(Vector3.UP)*.18*i-dir*.2,Vector3(.18,.83,.18))
					side.quaternion=Quaternion(Vector3.UP,dir)
			5: V.motes(ball,Vector3.ZERO,g.color,2,30,1.3,.95)
	var trail=V.ribbon(ball,[[PackedVector3Array([Vector3.ZERO,-dir*(1.15+g.area)]),.21*g.area]],g.color,"fire" if g.base==0 else "ice")
	var limit:=clampf((start.y-.05)/-dir.y,.04,max_range) if dir.y<-.001 else max_range
	limit=start.distance_to(stop_at_wall(start,start+dir*limit))
	var traveled:=0.
	while traveled<limit-.001:
		await get_tree().physics_frame
		var prev:=ball.position
		traveled=minf(limit,traveled+get_physics_process_delta_time()*g.velocity*PROJECTILE_SCALE)
		ball.position=start+dir*traveled
		if g.has("pattern"):
			var length=clampf(start.distance_to(point),.01,limit)
			ball.position+=P.offset(g,dir,traveled/length,length,lane)
			var tangent=prev.direction_to(ball.position)
			if not tangent.is_zero_approx():trail.quaternion=Quaternion(dir,tangent)
		trail.scale=Vector3.ONE*clampf(traveled*.55,.02,1.)
		var collisions=targets(prev,ball.position,.49)
		if not collisions.is_empty():
			var target_pos:Vector3=collisions[0].global_position
			ball.position=Geometry3D.get_closest_point_to_segment(target_pos,prev,ball.position)
			break
	var p:=ball.position
	ball.queue_free()
	impact(p,last,g.radius*(sqrt(float(power)) if last else .74),amount)

func beam(start:Vector3,point:Vector3,power:int,amount:=-1,last:=true,radius:=-1.):
	var axis:=start.direction_to(point)
	var end:=stop_at_wall(start,start+axis*max_range)
	if end.y<0.: end=start+axis*((start.y-.03)/-axis.y)
	var width:float=(g.radius if radius<0. else radius)*sqrt(float(power))
	var right:=axis.cross(Vector3.UP).normalized()
	var up:=axis.cross(right)
	var paths:=[]
	for j in (3 if g.form==6 else g.facets):
		var path:=PackedVector3Array()
		for i in 33:
			var t:=i/32.
			var a:float=TAU*j/(3. if g.form==6 else float(g.facets))
			var r:=sin(t*PI)*width*.31
			if g.form==7:
				a+=t*TAU*3.
				r=width*.16
			elif g.form==8:
				r*=randf_range(-1.2,1.2)
			path.append(start.lerp(end,t)+(right*cos(a)+up*sin(a))*r)
		paths.append([path,width*(.12 if g.form==7 else .058)])
	V.fade(V.ribbon(self,paths,g.color,"bolt"),.44,1.)
	V.fade(V.ribbon(self,[[PackedVector3Array([start,end]),width*.31]],g.color,"beam"),.4,1.)
	if g.form==6:
		V.fade(V.glyph(self,V.STAR,point,2.,g.accent,false,1.8),.48,.22)
	elif g.form==7:
		for j in range(1,6):
			var hoop=V.glyph(self,V.RING,start.lerp(end,j/7.),width,g.accent,true,1.,.08)
			hoop.quaternion=Quaternion(Vector3.BACK,axis)
			hoop.create_tween().tween_property(hoop,"position",hoop.position+axis*2.,.35)
			V.fade(hoop,.37,1.65)
	else:
		V.fade(V.glyph(self,V.ARC,point,3.,g.color,false,1.4,.11),.46,1.3)
	V.motes(self,point,g.color,1,42,width,.45)
	var struck=deal(start,end,width,g.damage*power if amount<0 else amount)
	if last:special(start,end,struck)

func fall(at:Vector3,last:bool,amount:=-1,radius:=-1.):
	if g.form==11:
		var paths:=[]
		for i in 3:
			var path:=PackedVector3Array([at])
			for j in range(1,16):
				path.append(at+Vector3(randf_range(-.4,.4)+j*(i-1)*.17,j*.66,randf_range(-.37,.37)))
			paths.append([path,.115])
		V.fade(V.ribbon(self,paths,g.color,"bolt"),.31,1.)
	else:
		var swarm:=Node3D.new()
		add_child(swarm)
		swarm.position=at+Vector3.UP*8.
		preload("res://projectile_audio.gd").track(swarm,g.base,target_group)
		if g.form==9:
			make_piece(swarm,Vector3.ZERO,Vector3.ONE*1.15*g.area)
			V.glyph(swarm,V.FIRE,Vector3.UP*.43,1.8,Color.WHITE,false,1.6,.14,.74)
		else:
			for i in g.facets:
				var offset:Vector3=Vector3(cos(i*2.4),0,sin(i*2.4))*g.radius*.75*i/g.facets
				var tip=make_piece(swarm,offset,Vector3(.35,.82,.35))
				tip.rotation.z=PI
		V.fade(V.glyph(self,V.RING,at,2.25*g.radius,g.color,true),.45/PROJECTILE_SCALE,.92)
		var tw=swarm.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.tween_property(swarm,"position",at,.31/PROJECTILE_SCALE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
		swarm.queue_free()
	impact(at,last,g.radius if radius<0. else radius,amount)

func impact(at:Vector3,last:bool,radius:float,amount:=-1):
	var ground:=Vector3(at.x,floor_y+.06,at.z)
	var center:=ground+Vector3.UP if g.base>=3 else at
	var struck=deal(center,center,radius,g.damage if amount<0 else amount)
	V.motes(self,at,g.color,1,36 if last else 18,radius,.49)
	V.fade(V.glyph(self,V.WAVE,ground,.55,g.color,true,.45,.1),.49,4.2*radius)
	if g.base==4:
		if g.form==13:
			V.fade(V.glyph(self,V.SHIELD,ground,.92,Color.WHITE,true,1.,.1),.56,2.45*radius)
		if g.form==12:
			V.fade(V.glyph(self,V.SMOKE,ground,1.2,g.color,true,.2,.16,.72),.72,1.58*radius,.72)
		if g.form==14:
			var cracks:=[]
			for i in g.facets:
				var d:=Vector3(cos(i*2.4),0.,sin(i*2.4))
				cracks.append([PackedVector3Array([ground,ground+d*radius*.47+Vector3.RIGHT*.3,ground+d*radius]),.09])
			V.fade(V.ribbon(self,cracks,g.color,"bolt"),.44,1.)
		var pieces:=Node3D.new()
		add_child(pieces)
		for j in (g.facets*2 if not V.reduced else g.facets):
			var angle:float=TAU*j/(g.facets*2. if not V.reduced else float(g.facets))
			var d:=Vector3(cos(angle),0.,sin(angle))
			var rock=make_piece(pieces,ground+d*.35,Vector3(.64,1.1 if g.form==14 else .38,.64))
			var tw=rock.create_tween().set_parallel()
			tw.tween_property(rock,"position",ground+d*radius,.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(rock,"scale",Vector3.ONE*.01,.25).set_delay(.21)
		pieces.create_tween().tween_interval(.5).finished.connect(pieces.queue_free)
	if last:
		V.flash(self,center,g.color,3.,1.3,.24)
		special(center,center,struck)

func targets(a:Vector3,b:Vector3,radius:float,can_reward:=true) -> Array:
	var result:=[]
	for target in get_tree().get_nodes_in_group(target_group):
		if target is BODY and target.evading:
			if can_reward and target.shield<=0.:
				target.evaded_attack.emit(a,b,radius)
			continue
		var p:Vector3=target.global_position
		var near:=a if a==b else Geometry3D.get_closest_point_to_segment(p,a,b)
		if (target.distance_to_path(a,b) if target is BODY else p.distance_to(near))<=radius: result.append(target)
	return result

func hit_target(target,amount:int,direction:=Vector3.ZERO):
	if target is BODY:
		if g.get("hit_mode")==0 and target.hp<target.max_hp*.4:amount=roundi(amount*1.35)
		target.take_damage(amount,target_group=="magic_targets",direction,g.base)
	else:target.take_damage(amount)

func deal(a:Vector3,b:Vector3,radius:float,amount:int,can_reward:=true) -> Array:
	var list=targets(a,b,radius,can_reward)
	for target in list:
		var direction=target.incoming(a,origin_point,b-a) if target is BODY else Vector3.ZERO
		hit_target(target,amount,direction)
		apply_element(target,direction)
	return list

func aftershock(a:Vector3,b:Vector3):
	var radius=g.radius*1.25
	await get_tree().create_timer(.32,false,true).timeout
	deal(a,b,radius,maxi(1,roundi(g.damage*.24)),false)
	if a==b:V.fade(V.glyph(self,V.RING,Vector3(a.x,floor_y+.1,a.z),.72,g.color,true),.32,2.8*radius)
	else:V.fade(V.ribbon(self,[[PackedVector3Array([a,b]),radius*.24]],g.accent,"beam"),.33,1.)

func special(a:Vector3,b:Vector3,struck:Array):
	if g.get("hit_mode")==1:aftershock(a,b)
	var floor_pos:=Vector3(a.x,floor_y+.07,a.z)
	match g.trait_id:
		"pool":
			var pool=V.mesh(self,V.quad,material(true),floor_pos)
			pool.rotation.x=-PI/2
			pool.scale=Vector3.ONE*g.zone*2.
			for i in g.repeats:
				await get_tree().create_timer(g.interval,false,true).timeout
				deal(floor_pos,floor_pos+Vector3.UP*2.,g.zone,g.secondary,false)
				V.fade(V.glyph(self,V.RING,floor_pos,.5,g.accent,true),.36,4.*g.zone)
			V.fade(pool,.41,1.)
		"burn":
			var directions={}
			for target in struck:
				if target is BODY:directions[target]=target.incoming(a,origin_point,b-a)
			for i in g.repeats:
				await get_tree().create_timer(g.interval,false,true).timeout
				for target in struck:
					if is_instance_valid(target):
						hit_target(target,g.secondary,directions.get(target,Vector3.ZERO))
						V.fade(V.glyph(self,V.FLAME,target.global_position,.91,g.color,false,2.,.13),.37,1.5,1.,.5)
		"burst","echo":
			if g.trait_id=="echo": await get_tree().create_timer(g.interval,false,true).timeout
			deal(a,b,g.zone,g.secondary)
			V.motes(self,a,g.accent,1,42,g.zone,.42)
			if a==b: V.fade(V.glyph(self,V.WAVE,floor_pos,.6,g.accent,true),.41,g.zone*3.8)
			else: V.fade(V.ribbon(self,[[PackedVector3Array([a,b]),g.zone*.42]],g.accent,"beam"),.29,1.)
		"focus":
			deal(a,b,g.zone,g.secondary)
			if a==b: V.fade(V.glyph(self,V.STAR,a,g.zone*2.,g.accent,false,1.),.35,.4)
			else: V.fade(V.ribbon(self,[[PackedVector3Array([a,b]),.11]],g.accent,"bolt"),.44,1.)
		"chain":
			if struck.is_empty():return
			var source:Vector3=struck[0].global_position
			var best=null
			var limit:float=g.zone
			for target in get_tree().get_nodes_in_group(target_group):
				if target in struck: continue
				if target is BODY and target.evading:continue
				var d:=source.distance_to(target.global_position)
				if d<=limit:
					best=target
					limit=d
			if best:
				var direction=best.incoming(source,origin_point) if best is BODY else Vector3.ZERO
				hit_target(best,g.secondary,direction)
				apply_element(best,direction)
				V.fade(V.ribbon(self,[[PackedVector3Array([source,best.global_position]),.13]],g.accent,"bolt"),.43,1.)




func apply_element(target,direction:Vector3):
	if target.has_method("apply_status") and not affected.has(target):
		affected[target]=true
		if target is BODY:
			target.apply_status(g.status,origin_point,target_group=="magic_targets",direction)
			if effect_owner and target.active.has(g.status.element) and target.shield<=0.:
				target.active[g.status.element].owner_id=effect_owner
		else:target.apply_status(g.status,origin_point)
