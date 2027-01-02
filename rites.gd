extends Node3D
const DNA=preload("res://skill_dna.gd")
const BODY=preload("res://combat_body.gd")
const V=preload("res://vfx/visuals.gd")
const P=preload("res://attack_pattern.gd")
var lane:=0.
var path_length:=0.
var path_offset:=Vector3.ZERO
var initial_heading:=Vector3.ZERO
var echo_ready:=true
const ART=preload("res://rite_visuals.gd")
var skull_mesh
static var icons={}
static func emblem(id:int)->Texture2D:
	if not icons.has(id):
		var art=[
			'<path d="M50 4L57 33 89 18 67 44 98 50 67 56 89 82 57 67 50 96 43 67 11 82 33 56 2 50 33 44 11 18 43 33Z" fill="#e69d23"/><path d="M50 12L56 43 80 50 56 57 50 88 44 57 20 50 44 43Z" fill="#fffddd"/>',
			'<path d="M50 6Q65 20 87 20Q88 70 50 94Q12 70 13 20Q35 20 50 6Z" fill="#c78319" stroke="#fff4a9" stroke-width="4"/><path d="M50 19L56 40 75 45 56 50 50 79 44 50 25 45 44 40Z" fill="#ffffe3"/>',
			'<path d="M18 55C-1 -6 101 -6 82 55L86 67 69 73 65 89 35 89 31 73 14 67Z" fill="#eadcff" stroke="#ac62ff" stroke-width="4"/><path d="M23 39L45 49Q44 68 26 58ZM77 39L55 49Q56 68 74 58ZM50 56L44 68H56Z" fill="#230534"/><path d="M41 78V90M50 76V90M59 78V90" stroke="#371344" stroke-width="4"/>',
			'<path d="M79 7L28 95" stroke="#c69aff" stroke-width="6"/><path d="M91 30Q39 -6 5 75Q24 7 66 14L73 5Z" fill="#fff2ff" stroke="#a567ef" stroke-width="3"/><path d="M60 49Q88 31 92 40Q88 70 58 80L81 52Z" fill="#bf75ff"/>'
		]
		art.append('<path d="M35 96L34 73 15 52 9 34 15 31 30 47 22 16 29 12 40 40 39 5 47 3 52 37 59 7 67 9 64 42 80 20 87 25 73 57 61 72 60 96Z" fill="#e9cfff" stroke="#7835aa" stroke-width="3"/><path d="M44 94L45 73 34 51M51 72L58 50" fill="none" stroke="#672791" stroke-width="4"/>')
		art.append('<circle cx="50" cy="50" r="33" stroke="#fff5be" stroke-width="5" fill="#eeb144"/><circle cx="43" cy="39" r="14" fill="#fffce0"/>')
		art.append('<path d="M50 1L60 75 82 85 50 97 18 85 40 75Z" fill="#fff0b3"/><ellipse cx="50" cy="79" rx="43" ry="11" fill="none" stroke="#ffbe40" stroke-width="4"/>')
		art.append('<g fill="none" stroke="#ffe99c" stroke-width="4"><circle cx="50" cy="50" r="39"/><circle cx="50" cy="50" r="28"/><path d="M50 11L77 77H23Z M50 89L77 23H23Z"/></g>')
		art.append('<path d="M3 46Q15 9 52 34T97 18Q84 62 50 47T3 46M4 72Q23 42 57 61T98 45Q84 90 56 75T4 72" fill="#dfb5ff"/>')
		if id in [2,3,4,8]:
			for tone in ["#eadcff","#fff2ff","#e9cfff","#dfb5ff"]:art[id]=art[id].replace(tone,"#f1f1ee")
			for tone in ["#ac62ff","#c69aff","#a567ef","#bf75ff","#7835aa"]:art[id]=art[id].replace(tone,"#878e96")
			for tone in ["#230534","#371344","#672791"]:art[id]=art[id].replace(tone,"#090a0e")
		var img=Image.new()
		img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="100" height="100">'+art[id]+'</svg>',2.)
		icons[id]=ImageTexture.create_from_image(img)
	return icons[id]

var gene:Dictionary
var group:String
var origin:Vector3
var heading:Vector3
var victim
var scale_hit:float
var left:=24.

static func cast(actor,g:Dictionary,start:Vector3,point:Vector3,power:int,targets:String,locked):
	var fx=new()
	actor.get_tree().current_scene.add_child(fx)
	fx.gene=g
	fx.group=targets
	fx.scale_hit=DNA.rite_scale(power)
	fx.origin=actor.body.global_position
	if g.has("shape"):
		if g.get("shape")==DNA.Shape.SKULL and g.get("pattern",0)!=0:
			fx.set_physics_process(false)
			fx.skull_volley(actor,point,locked)
			return
		fx.begin_rite(actor,point,locked)
		return
	if g.rite==DNA.Rite.SKULL:
		fx.global_position=start
		preload("res://projectile_audio.gd").track(fx,g.base,targets)
		fx.heading=start.direction_to(point)
		fx.victim=locked
		fx.skull_mesh=ART.skull(fx,fx.heading,g.color)
		fx.skull_mesh.scale=Vector3.ONE*sqrt(fx.scale_hit)
		return
	fx.set_physics_process(false)
	fx.wave(actor)
	fx.queue_free()

func skull_volley(actor,point,locked):
	for i in 3:
		var delay=P.delay(gene,i,3)
		if delay>0.:await get_tree().create_timer(delay,false,true).timeout
		if not is_instance_valid(actor) or actor.body.hp<=0:break
		var part=new()
		get_tree().current_scene.add_child(part)
		part.gene=gene
		part.origin=origin
		part.group=group
		part.scale_hit=scale_hit
		part.echo_ready=i==2
		part.lane=P.lane_at(i,3)
		part.begin_rite(actor,point,locked if is_instance_valid(locked) else null)
	queue_free()

func wave(actor):
	var world=get_tree().current_scene
	var at=actor.global_position+Vector3.UP*.08
	var tint=gene.color
	V.fade(V.glyph(world,V.SEAL,at,gene.radius*2.,tint,true,.6),.85,1.)
	V.fade(V.glyph(world,V.WAVE,at,.8,tint,true),.38,gene.radius*2.5)
	V.motes(world,at,tint,1,46,gene.radius,.7)
	if gene.base==DNA.LIGHT:
		ART.radiance(world,at,gene,.7)
		for friend in get_tree().get_nodes_in_group(actor.body.team):
			if not friend is BODY or friend.hp<=0 or friend.global_position.distance_to(origin)>gene.radius:continue
			if gene.rite==DNA.Rite.MIRACLE:
				friend.hp=mini(friend.max_hp,friend.hp+roundi(gene.healing*scale_hit))
				V.fade(V.glyph(friend,V.STAR,Vector3.ZERO,1.4,tint),.65,.5,1.,.9)
			else:
				friend.shield=maxf(friend.shield,gene.duration*scale_hit)
				V.fade(V.glyph(friend,V.SHIELD,Vector3.ZERO,2.,tint),friend.shield,1.1)
			V.motes(friend,Vector3.ZERO,tint,1,20,.8,.6)
	else:
		V.ash_ring(world,at,gene.radius,.65)
		var damage=strike(origin,origin,gene.radius)
		actor.body.hp=mini(actor.body.max_hp,actor.body.hp+roundi(.4*damage))
		if damage>0:V.motes(actor.body,Vector3.ZERO,tint,1,22,.9,.5)

func strike(a:Vector3,b:Vector3,radius:float,weight:=1.)->int:
	var dealt=0
	for target in get_tree().get_nodes_in_group(group):
		if gene.get("shape")==DNA.Shape.SCYTHE and gene.get("pattern")!=2 and (target.global_position-origin).dot(heading)<0.:continue
		if target is BODY and target.evading:
			if target.shield<=0:target.evaded_attack.emit(a,b,radius)
			continue
		var p=target.global_position
		var near=a if a==b else Geometry3D.get_closest_point_to_segment(p,a,b)
		if p.distance_to(near)>radius:continue
		var amount=maxi(1,roundi(gene.damage*scale_hit*weight))
		if target is BODY:
			if gene.get("hit_mode")==0 and target.hp<target.max_hp*.4:amount=roundi(amount*1.35)
			var before=target.hp
			target.take_damage(amount,group=="magic_targets",target.incoming(a,origin,b-a),gene.base)
			dealt+=before-target.hp
			if before>target.hp and gene.get("aspect",0)>=4:
				var status={"element":"maldição" if gene.aspect==4 else "corrupção","intensity":gene.value,"duration":gene.duration}
				target.apply_status(status,origin,group=="magic_targets",target.incoming(a,origin,b-a))
		else:target.take_damage(amount)
	return dealt

func _physics_process(delta):
	var a=global_position
	if is_instance_valid(victim) and victim.is_in_group(group) and victim.hp>0:
		var to=a.direction_to(victim.global_position)
		if heading.dot(to)>.2:heading=heading.lerp(to,minf(1.,delta*8.)).normalized()
	if is_instance_valid(skull_mesh) and not heading.is_zero_approx():
		skull_mesh.quaternion=Quaternion(Vector3.BACK,heading)
	var step=minf(left,gene.velocity*DNA.PROJECTILE_SCALE*delta)
	left-=step
	var b=a+heading*step-path_offset
	if path_length>0.:
		path_offset=P.offset(gene,initial_heading,(gene.reach-left)/path_length,path_length,lane)
		b+=path_offset
	global_position=b
	var impact=false
	for target in get_tree().get_nodes_in_group(group):
		var p=target.global_position
		if p.distance_to(Geometry3D.get_closest_point_to_segment(p,a,b))<.64:
			impact=true
			break
	if impact or left<=0. or b.y<0.:
		var arena=get_tree().current_scene.get_node_or_null("Arena")
		if arena:arena.projectiles.finish(get_instance_id())
		var dealt=strike(a,b,gene.radius)
		if gene.has("shape"):drain(dealt)
		var world=get_tree().current_scene
		V.fade(V.glyph(world,V.WAVE,b,.45,gene.color),.32,4.)
		V.flash(world,b,gene.color,2.5,1.,.22)
		V.motes(world,b,gene.color,1,30,1.2,.45)
		V.black_flame(world,b,1.65,2.1,.52,.65)
		if not V.reduced:V.ash_ring(world,Vector3(b.x,.08,b.z),gene.radius,.46)
		set_physics_process(false)
		if is_instance_valid(skull_mesh):skull_mesh.hide()
		if gene.get("hit_mode")==1 and echo_ready:await aftershock(b)
		queue_free()

func aftershock(at:Vector3):
	var world=get_tree().current_scene
	var r=gene.radius*1.25
	V.fade(V.glyph(world,V.RING,Vector3(at.x,.08,at.z),.85,gene.color,true),.36,2.35*r)
	await get_tree().create_timer(.32,false,true).timeout
	drain(strike(at,at,r,.24))
	V.ash_ring(world,Vector3(at.x,.08,at.z),r,.44)
	V.motes(world,at,gene.color,1,20,r,.36)


var caster
var center:Vector3

func begin_rite(actor,point:Vector3,locked):
	caster=actor.body
	center=origin+(point-origin).limit_length(gene.reach)
	heading=origin.direction_to(point)
	if gene.shape==DNA.Shape.SKULL:
		global_position=origin
		preload("res://projectile_audio.gd").track(self,gene.base,group)
		if gene.has("pattern"):
			path_length=maxf(.1,origin.distance_to(center))
			if gene.pattern==1:
				heading=heading.rotated(Vector3.UP,lane*gene.spread*.15)
				lane=0.
			initial_heading=heading
		left=gene.reach
		victim=locked if gene.homing else null
		skull_mesh=ART.skull(self,heading,gene.color)
		return
	set_physics_process(false)
	if gene.shape in [DNA.Shape.AURA,DNA.Shape.CIRCLE,DNA.Shape.SCYTHE]:
		center=origin
		heading=heading.slide(Vector3.UP).normalized()
		if heading.is_zero_approx():heading=actor.model.global_basis.z
	elif gene.shape in [DNA.Shape.ORB,DNA.Shape.PILLAR]:
		var best=1.
		center=origin
		for friend in get_tree().get_nodes_in_group(caster.team):
			if not friend is BODY or friend.hp<=0 or origin.distance_to(friend.global_position)>gene.reach:continue
			var ratio=float(friend.hp)/friend.max_hp
			if ratio<best:
				best=ratio
				center=friend.global_position
		if gene.shape==DNA.Shape.ORB:
			var ball=V.glyph(self,V.STAR,origin,.95,gene.color,false,2.)
			V.glyph(ball,V.RING,Vector3.ZERO,.68,gene.accent,false,2.)
			var travel=maxf(.12,origin.distance_to(center)/gene.velocity)
			if origin.distance_to(center)>.1:preload("res://projectile_audio.gd").track(ball,gene.base,group)
			if gene.has("pattern"):
				await create_tween().tween_method(func(t:float):ball.position=P.flight(gene,origin,center,t,0.),0.,1.,travel).finished
			else:await create_tween().tween_property(ball,"position",center,travel).finished
			ball.queue_free()
	elif gene.shape in [DNA.Shape.HANDS,DNA.Shape.MIST]:
		center.y=1.1
	if gene.shape==DNA.Shape.HANDS:
		V.fade(V.glyph(self,V.RING,ground(),gene.radius*2.,gene.color,true),.36,1.)
		await get_tree().create_timer(.35,false,true).timeout
	var anchor=center
	var aim=heading.slide(Vector3.UP).normalized()
	if aim.is_zero_approx():aim=Vector3.FORWARD
	for i in gene.pulses:
		if i>0:await get_tree().create_timer(gene.interval,false,true).timeout
		if not is_instance_valid(caster) or caster.hp<=0:break
		if gene.shape==DNA.Shape.AURA:center=caster.global_position
		if gene.has("pattern") and gene.shape in [DNA.Shape.MIST,DNA.Shape.HANDS]:
			if gene.pattern==1:center=anchor+aim*gene.radius*.78*i
			elif gene.pattern==2:center=anchor+aim.cross(Vector3.UP)*gene.radius*(.62 if i%2 else -.62)
		pulse(i)
	if gene.base==DNA.DARK and gene.get("hit_mode")==1:await aftershock(center)
	queue_free()

func ground()->Vector3:
	return Vector3(center.x,.09,center.z)

func pulse(index:int):
	var world=get_tree().current_scene
	var tint=gene.color
	var r=gene.radius
	if gene.has("pattern") and gene.pattern==0 and gene.pulses>1:
		r*=lerpf(.72,1.22,float(index)/(gene.pulses-1))
	var at=ground()
	var span=minf(.7,gene.interval) if gene.pulses>1 else .73
	if gene.shape in [DNA.Shape.HANDS,DNA.Shape.MIST]:
		V.ash_pool(world,at,r,span)
	elif gene.shape!=DNA.Shape.SCYTHE:
		V.fade(V.glyph(world,V.SEAL,at,r*2.,tint,true,.7),span,1.)
		V.fade(V.glyph(world,V.RING,at,.8,tint,true),span,r*2.5)
	V.motes(world,at,tint,1,24,r,span)
	if gene.base==DNA.LIGHT:ART.radiance(world,at,gene,span)
	match gene.shape:
		DNA.Shape.PILLAR:
			var beam=V.glyph(world,V.STAR,at+Vector3.UP*2.,1.,gene.accent)
			beam.scale=Vector3(1.45,7.,1.)
			V.fade(beam,span,1.25)
		DNA.Shape.SCYTHE:
			var pivot=Node3D.new()
			world.add_child(pivot)
			pivot.global_position=center
			var side=1. if index==0 else -1.
			pivot.rotation.y=atan2(heading.x,heading.z)-side*PI*.5
			ART.blade(pivot,r,side,tint)
			var sweep=side*(TAU if gene.get("pattern")==2 else PI)
			ART.sweep_fire(world,at,pivot.rotation.y,sweep,r)
			var tw=pivot.create_tween()
			tw.tween_property(pivot,"rotation:y",pivot.rotation.y+sweep,.29)
			tw.tween_callback(pivot.queue_free)
		DNA.Shape.MIST,DNA.Shape.HANDS:
			var mist=gene.shape==DNA.Shape.MIST
			var count=gene.spokes
			if mist and not V.reduced:count=clampi(ceili(r*4.4),gene.spokes,22)
			for k in count:
				var spot=at+Vector3.BACK.rotated(Vector3.UP,k*TAU/count+index*.3)*r*(.74 if mist else .56)
				if gene.shape==DNA.Shape.MIST:
					var fire=V.black_flame(world,spot,2.05,2.08+.65*cos(k*2.4),span,.09,sin(k)*.36)
					var camera=world.get_viewport().get_camera_3d()
					if camera:
						var front=at.direction_to(camera.global_position).dot(at.direction_to(spot))
						fire.material_override.set_shader_parameter("visibility",1.-.55*smoothstep(.15,.86,front))
					if not V.reduced and k%3==0:V.fade(V.glyph(world,V.SMOKE,spot,1.7,Color("393c40"),false,1.,.15,.7),span,1.7,.7,1.)
				else:
					ART.hand(world,spot,k*TAU/gene.spokes+index*.3,tint,span)
	if gene.base==DNA.DARK:
		drain(strike(center,center,r))
		return
	var relay
	var closest=r+5.
	for friend in get_tree().get_nodes_in_group(caster.team):
		if not friend is BODY or friend.hp<=0:continue
		var distance=friend.global_position.distance_to(center)
		if distance<=r:
			bless(friend,span,1.)
		elif gene.get("hit_mode")==1 and distance<closest:
			relay=friend
			closest=distance
	if is_instance_valid(relay):
		var line=PackedVector3Array([center,relay.global_position])
		V.fade(V.ribbon(world,[[line,.08]],tint,"beam"),.38,1.)
		bless(relay,span,.5)

func bless(friend,span:float,weight:float):
	var factor=scale_hit*weight
	if gene.get("hit_mode")==0 and friend.hp<friend.max_hp*.5:factor*=1.35
	match gene.aspect:
		0:friend.hp=mini(friend.max_hp,friend.hp+roundi(gene.healing*factor))
		1:friend.shield=maxf(friend.shield,gene.duration*factor)
		2:friend.apply_status({"element":"vigor","intensity":gene.value,"duration":gene.duration*factor},origin,false)
	V.fade(V.glyph(friend,V.SHIELD if gene.aspect else V.STAR,Vector3.ZERO,1.6,gene.color),span,1.15)

func drain(dealt:int):
	if gene.aspect==3 and dealt>0 and is_instance_valid(caster) and caster.hp>0:
		caster.hp=mini(caster.max_hp,caster.hp+roundi(dealt*gene.value*.01))
		V.motes(caster,Vector3.ZERO,gene.color,1,20,.8,.4)
