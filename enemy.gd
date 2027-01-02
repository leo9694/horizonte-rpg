extends CharacterBody3D

const DNA=preload("res://skill_dna.gd")
const V=preload("res://vfx/visuals.gd")
const RELEASE=preload("res://spells.gd").RELEASE
var hit_pose=preload("res://hit_pose.gd").new()
var steps=preload("res://lock_steps.gd").new()
const BODY=preload("res://combat_body.gd")
const CAST=preload("res://variant_fx.gd")
var arena
var undead=false
var allied:=false
var opponent
var target_group:="hero_hitbox"
var rethink:=0.
var cast_serial:=0
var seen_source:=0
var home:Vector3
var number:int
var skills:Array[Dictionary]=[]
var body=BODY.new()
const MAX_STAMINA:=100.
const STAMINA_REGEN:=30.
var stamina:=MAX_STAMINA
var flight=preload("res://combat_flight.gd").new()
var pose=preload("res://cast_pose.gd").new()
var next_slot:=0
var ready_in:=[0.,0.]
var delay:=1.1
var chasing:=false
var cast_index:=-1
var released:=false
var charge:=0.
var planned_tier:=0
var power:=1
var last_power:=1
var aura:Node3D
var dodge_left:=0.
var dodge_cooldown:=0.
var dodge_dir:=Vector3.ZERO
var reaction:=0.
var seen_cast:=-1
var dodges:=0
var side:=1.
var strafe_time:=0.
var selected_range:=Vector2.ZERO
var shots_since_heavy:=0
var mark:=Vector3.ZERO
const PATTERN=preload("res://attack_pattern.gd")
var warning:Node3D
var second_orb:BoneAttachment3D
var orb:Node3D
var casts:=[0,0]
var text:=Label3D.new()
var title:=Label3D.new()
var team_ring:Node3D
var anger:=0.
@onready var model:Node3D=$YBot
@onready var anim:AnimationPlayer=$YBot/AnimationPlayer
@onready var rig:Skeleton3D=$YBot/Armature/Skeleton3D
@onready var movement_audio=preload("res://movement_audio.gd").new()
@onready var charge_audio=AudioStreamPlayer3D.new()
var airborne:=0.

func _ready():
	add_child(movement_audio)
	movement_audio.spatialize(arena.hero.get_node("Orbit/Listener"),allied)
	charge_audio.position.y=1.3
	charge_audio.unit_size=10.
	charge_audio.max_distance=38.
	charge_audio.panning_strength=1.18
	charge_audio.attenuation_filter_db=-6.
	add_child(charge_audio)
	home=position
	side=1. if number%2==0 else -1.
	body.setup(self,"hero_hitbox" if allied else "magic_targets",240)
	if allied:
		target_group="enemy_hitbox"
		var blue=StandardMaterial3D.new()
		blue.albedo_color=Color("279dde")
		blue.metallic=.28
		blue.roughness=.4
		for mesh in model.find_children("*","MeshInstance3D",true,false):
			mesh.material_override=blue
		model.rotation.y=PI
	else:
		if undead:_dress()
		elif ResourceLoader.exists("res://assets/Ch30.glb"):
			preload("res://enemy_skin.gd").install(rig)
		else:
			var red=StandardMaterial3D.new()
			red.albedo_color=Color("c43242")
			for mesh in model.find_children("*","MeshInstance3D",true,false):mesh.material_override=red
			model.rotation.y=PI
		body.add_to_group("enemy_hitbox")
	body.damaged.connect(_hit)
	body.defeated.connect(_die)
	anim.add_animation_library("move",steps.movement(preload("res://assets/animations.gd").movement))
	rig.add_child(steps)
	flight.setup(self,rig)
	body.struck.connect(hit_pose.react.bind(model))
	anim.play("move/Idle")
	preload("res://death_animation.gd").install(anim,rig)
	rig.add_child(pose)
	rig.add_child(hit_pose)
	for label in [text,title]:
		add_child(label)
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size=.0036
		label.font_size=40
		label.outline_size=11
		label.visibility_range_end=26.
	title.position.y=2.11
	text.position.y=2.42
	title.modulate=Color("ff997e")
	team_ring=V.glyph(self,V.RING,Vector3.UP*.035,1.48,Color("50cfff" if allied else "fb433f"),true)
	team_ring.visibility_range_end=25.
	collision_layer=2
	collision_mask=3

func _dress():pass

func _hit(_amount):
	chasing=true
	anger=6.
	title.modulate=Color.WHITE

func _die():
	flight.reset()
	movement_audio.silence()
	hit_pose.active=false
	steps.active=false
	_cancel()
	if not allied:body.remove_from_group("enemy_hitbox")
	arena.defeat(self)
	collision_layer=0
	collision_mask=0
	set_physics_process(false)
	title.hide()
	text.hide()
	team_ring.hide()
	if not undead:position.y=0.
	preload("res://death_animation.gd").play(anim,model,body.fatal_direction)
	anim.animation_finished.connect(func(_clip):queue_free(),CONNECT_ONE_SHOT)

func _cancel():
	charge_audio.stop()
	pose.clip=null
	cast_index=-1
	if is_instance_valid(aura):aura.queue_free()
	if is_instance_valid(second_orb):second_orb.queue_free()
	if is_instance_valid(orb):orb.queue_free()
	if is_instance_valid(warning):warning.queue_free()

func retreat():
	flight.reset()
	stamina=MAX_STAMINA
	movement_audio.silence()
	airborne=0.
	_cancel()
	chasing=false
	anger=0.
	position=home
	velocity=Vector3.ZERO
	delay=3.
	dodge_left=0.
	reaction=0.
	shots_since_heavy=0
	body.clear_effects()
	body.hp=body.max_hp

func _physics_process(delta):
	if delta<=0.:return
	body.tick(delta)
	if body.hp<=0:return
	rethink-=delta
	if not is_instance_valid(opponent) or opponent.body.hp<=0 or opponent.body.shield>0:
		opponent=null
		if cast_index>=0:_cancel()
		rethink=0.
	if arena.started and rethink<=0. and cast_index<0:
		opponent=arena.choose_target(self)
		rethink=.45
	chasing=arena.started and is_instance_valid(opponent)
	var destination:Vector3=opponent.global_position if chasing else home
	var distance:=global_position.distance_to(destination)
	var direction:Vector3=global_position.direction_to(destination)
	direction.y=0.
	direction=direction.normalized()
	anger=maxf(0.,anger-delta)
	var frozen:bool=body.speed_factor<=0.
	if (not chasing or frozen) and cast_index>=0:
		_cancel()
		delay=.7
	for i in 2: ready_in[i]=maxf(0.,ready_in[i]-delta)
	delay=maxf(0.,delay-delta)
	dodge_cooldown=maxf(0.,dodge_cooldown-delta)
	dodge_left=maxf(0.,dodge_left-delta)
	var desired:=Vector3.ZERO
	if chasing and not frozen:
		model.rotation.y=lerp_angle(model.rotation.y,atan2(direction.x,direction.z),1.-exp(-12.*delta))
		_consider_dodge(delta,distance)
		if dodge_left>0:
			desired=dodge_dir*7.6
		else:
			desired=_position_for_cast(direction,distance,delta)
	elif frozen:
		dodge_left=0.
	elif not frozen and position.distance_to(home)>1.:
		desired=position.direction_to(home)*2.5
		model.rotation.y=lerp_angle(model.rotation.y,atan2(desired.x,desired.z),1.-exp(-10.*delta))
	velocity=desired*body.speed_factor+body.push
	# Acompanhar o alvo em voo sem reagir a saltos comuns.
	var pursuit=chasing and not frozen and destination.y>1.5
	if pursuit and not undead:flight.flying=true
	if flight.flying and not frozen:
		var altitude=destination.y if pursuit else -.5
		var climb=clampf((altitude-position.y)*2.,-8.,8.)
		var fast=pursuit and distance>18. and cast_index<0 and dodge_left<=0.
		var course=desired/flight.CRUISE+Vector3.UP*climb/flight.CRUISE
		velocity=flight.steer(course.normalized() if fast else course,fast,delta,self)
	else:
		flight.stop()
		velocity.y=-1. if is_on_floor() else minf(-1.,get_real_velocity().y-16.*delta)
	var previous_position=global_position
	move_and_slide()
	if flight.flying and is_on_floor() and not pursuit:flight.stop()
	flight.after_move(self,delta)
	if arena.circular:position=arena.confine(position)
	elif not undead:
		position.x=clampf(position.x,-97,97)
		position.z=clampf(position.z,-97,97)
	hit_pose.update_hit(delta,dodge_left>0.,cast_index>=0,chasing)
	var actual=(get_real_velocity()-body.push).slide(Vector3.UP).limit_length(desired.length()*body.speed_factor)
	steps.update_stride(actual.rotated(Vector3.UP,-model.rotation.y),is_on_floor(),delta)
	var clip:="move/Idle"
	if flight.flying:clip="move/Idle"
	elif actual.length()>2.: clip="move/Sprint"
	elif actual.length()>.1: clip="move/Walk"
	if anim.current_animation!=clip:anim.play(clip,.14)
	var speed=(global_position-previous_position).slide(Vector3.UP).length()/maxf(.00001,delta)
	if not is_on_floor():
		if airborne==0. and velocity.y>1.:movement_audio.action("pulo")
		airborne+=delta
	else:
		if airborne>.1:movement_audio.action("pouso")
		airborne=0.
	var moving=is_on_floor() and dodge_left<=0. and not frozen
	movement_audio.stride(delta,clip.trim_prefix("move/"),anim,true,steps.phase,minf(speed,actual.length()) if moving else 0.)
	anim.speed_scale=body.speed_factor*(1.32 if dodge_left>0 else (.76 if clip=="move/Sprint" else 1.))
	var pixels:=clampf((global_position.distance_to(arena.hero.global_position)+4.)*.00036,.0038,.0078)
	text.pixel_size=pixels
	title.pixel_size=pixels
	text.position.y=2.14+pixels*73.
	title.text=("Aliado %02d   •   %d / %d" if allied else "Mago %02d   •   %d / %d")%[number,body.hp,body.max_hp]
	title.modulate=Color.WHITE if body.impact>0 else Color("76daff" if allied else "ff9a86")
	if dodge_left>0:
		text.text="Esquiva"
		text.modulate=Color("c4faff")
	elif cast_index>=0 and not released:
		var gene:Dictionary=skills[cast_index]
		text.text="%s  ×%s  %s"%[gene.short,("%.2f"%DNA.rite_scale(power)) if gene.has("rite") else str(power),"◆".repeat(mini(4,floori(4.*charge/gene.channel)))]
		text.modulate=gene.color
	else:
		text.text=body.effect_text
		text.modulate=Color("ccfaff")

# Intervalo desejado e margem para iniciar o ataque, em metros.
func preferred(gene:Dictionary) -> Vector2:
	if gene.get("shape") in [DNA.Shape.HANDS,DNA.Shape.MIST]:return Vector2(6.,minf(15.,gene.reach))
	if gene.get("rite")==DNA.Rite.HARVEST:return Vector2(1.5,gene.radius*.78)
	match gene.base:
		DNA.LIGHT:return Vector2(0.,15.)
		5: return Vector2(8.,14.)
		4: return Vector2(maxf(1.35,gene.radius*.39),gene.radius*.8)
		3: return Vector2(9.5,15.)
		2: return Vector2(10.5,16.)
		_: return Vector2(5.5,clampf(gene.velocity*.48,8.,14.))

func _useful(gene:Dictionary)->bool:
	if gene.get("rite")==DNA.Rite.MIRACLE:
		for friend in get_tree().get_nodes_in_group(body.team):
			if friend is BODY and friend.hp>0 and friend.hp<friend.max_hp and body.global_position.distance_to(friend.global_position)<=gene.get("reach",gene.radius):return true
		return false
	return gene.get("role")!=2 or body.hp<body.max_hp

func _position_for_cast(direction:Vector3,distance:float,delta:float) -> Vector3:
	if cast_index<0:
		var other:=1-next_slot
		if not _useful(skills[next_slot]):
			next_slot=other
			other=1-next_slot
		var reach:=preferred(skills[next_slot])
		var alt:=preferred(skills[other])
		# Se a alternativa já alcança o alvo, evita atravessar o mapa com um pulso.
		if _useful(skills[other]) and ready_in[other]<=0. and (ready_in[next_slot]>.65 or distance>reach.y or distance<reach.x*.55):
			if distance<=alt.y and distance>=alt.x*.7: next_slot=other
	var gene:Dictionary=skills[cast_index if cast_index>=0 else next_slot]
	selected_range=preferred(gene)
	var near:=selected_range.x
	var far:=selected_range.y
	if cast_index>=0:
		_animate_cast(delta,distance)
	elif delay<=0. and ready_in[next_slot]<=0. and distance<=far and (distance>=near*.65 or gene.base==4):
		_begin_cast()
	if distance>far:
		return direction*(2.3 if cast_index>=0 else 4.2)
	if distance<near:
		var retreat_dir:Vector3=-direction
		if arena.outside(position-direction*3.):
			retreat_dir=direction.cross(Vector3.UP)*side
		return retreat_dir*(2.1 if cast_index>=0 else 3.65)
	if cast_index>=0: return Vector3.ZERO
	strafe_time-=delta
	if strafe_time<=0.:
		side=-side
		strafe_time=arena.rng.randf_range(1.2,2.3)
	return direction.cross(Vector3.UP)*side*1.4

func _escape_vector(gene:Dictionary,source:Vector3,point:Vector3) -> Vector3:
	if gene.base in [5,DNA.LIGHT]: return Vector3.ZERO
	var radius:float=gene.get("radius",DNA.RADIUS[gene.base]*gene.area)
	var away:Vector3=body.global_position-source
	away.y=0.
	if gene.base==4 or gene.get("rite")==DNA.Rite.HARVEST:
		return away.normalized() if away.length()<radius+.7 else Vector3.ZERO
	if gene.base==3 or gene.get("shape") in [DNA.Shape.HANDS,DNA.Shape.MIST]:
		var radial:Vector3=body.global_position-point
		radial.y=0.
		if radial.length()>radius+.55: return Vector3.ZERO
		return radial.normalized() if radial.length()>.25 else away.normalized().cross(Vector3.UP)*side
	var axis:=source.direction_to(point)
	var along:=axis.dot(body.global_position-source)
	if along<0. or along>24.: return Vector3.ZERO
	var offset:Vector3=body.global_position-(source+axis*along)
	if offset.length()>radius+.45: return Vector3.ZERO
	var normal:=axis.cross(Vector3.UP).normalized()
	if absf(offset.dot(normal))<.15: return normal*side
	return normal*signf(offset.dot(normal))

func _consider_dodge(delta:float,distance:float):
	if dodge_cooldown>0. or distance>24.:return
	var manual=opponent==arena.hero
	var s=opponent.spells if manual else opponent
	if manual:
		if not (s.casting and not s.released) and s.danger_time<=0.:return
	elif s.cast_index<0 or s.released:return
	if seen_source!=opponent.get_instance_id() or seen_cast!=s.cast_serial:
		seen_source=opponent.get_instance_id()
		seen_cast=s.cast_serial
		reaction=arena.rng.randf_range(.16,.32) if arena.rng.randf()<.7 else -1.
	if reaction<0.:return
	var threat=s.current if manual else s.skills[s.cast_index]
	var source=s.aim_origin if manual else s.body.global_position
	var point=s.aim_mark if manual else s.mark
	var escape:=_escape_vector(threat,source,point)
	if escape.is_zero_approx() and threat.has("partner"):
		escape=_escape_vector(threat.partner,source,point)
	if escape.is_zero_approx():return
	reaction=maxf(0.,reaction-delta)
	if reaction>0.:return
	if cast_index>=0 and not released:
		if charge>=skills[cast_index].channel*.5: return
		_cancel()
		delay=.5
	elif cast_index>=0: _cancel()
	if arena.outside(position+escape*3.): escape=-escape
	dodge_dir=escape
	dodge_left=.37
	movement_audio.action("rolamento")
	dodge_cooldown=arena.rng.randf_range(2.6,4.)
	dodges+=1
	reaction=-1.
	V.motes(self,Vector3.UP*.17,Color("c4faff"),1,16,1.3,.28)

func _choose_tier(distance:float) -> int:
	var gene:Dictionary=skills[next_slot]
	if distance<preferred(gene).x*.85 or body.hp<50: return 0
	if opponent.body.speed_factor<.65 or distance>11.:
		if shots_since_heavy>=2: return arena.rng.randi_range(2,4)
		return 1
	if shots_since_heavy>=3 and distance>=6.: return arena.rng.randi_range(2,4)
	return 1 if (casts[0]+casts[1])%2==0 else 0

func _start_gesture(gene:Dictionary):
	pose.begin_skill(gene,anim)

func _begin_cast():
	cast_serial+=1
	planned_tier=_choose_tier(global_position.distance_to(opponent.global_position))
	cast_index=next_slot
	released=false
	charge=0.
	power=1
	var gene:Dictionary=skills[cast_index]
	arena.sounds.spatial_charge(self,gene.base,0.,_hold_time(gene))
	_start_gesture(gene)
	mark=opponent.body.global_position
	warning=Node3D.new()
	add_child(warning)
	var rings=3 if gene.base in [3,4] and gene.get("pattern",0)!=0 else 1
	for i in rings:
		V.glyph(warning,V.RING,Vector3.ZERO,1.,Color("50cfff" if allied else "ff5143"),true,1.,.08,.64 if rings>1 else 1.)
	warning.top_level=true
	warning.visible=gene.base!=DNA.LIGHT
	_update_warning(gene)
	orb=BoneAttachment3D.new()
	rig.add_child(orb)
	var hands=pose.hands
	orb.bone_name="hand_"+hands[0]
	preload("res://magic_fx.gd").orb(orb,gene.color,.12,gene.base==DNA.DARK)
	if hands.size()==2:
		second_orb=BoneAttachment3D.new()
		rig.add_child(second_orb)
		second_orb.bone_name="hand_"+hands[1]
		preload("res://magic_fx.gd").orb(second_orb,gene.color,.12,gene.base==DNA.DARK)
	aura=preload("res://aura.gd").new()
	add_child(aura)
	aura.setup(gene.color,false)
	if gene.base==DNA.DARK:aura.add_black_fire()

func _update_warning(gene:Dictionary):
	pose.aim=mark
	if warning.get_child_count()==3:
		var count=maxi(3,power)
		for i in 3:
			var idx=i
			if gene.base==4 and gene.pattern==1:idx=roundi(i*.5*(count-1))
			elif i==2 and not (gene.base==3 and gene.pattern==2):idx=count-1
			var ring=warning.get_child(i)
			ring.global_position=PATTERN.zone_center(gene,global_position,mark,idx,count)
			ring.scale=Vector3.ONE*gene.radius*2.25*PATTERN.radius_scale(gene,idx,count)
		return
	warning.global_position=Vector3(mark.x,global_position.y+.05 if undead else .05,mark.z) if gene.base not in [4,5,DNA.LIGHT] and gene.get("rite")!=DNA.Rite.HARVEST else global_position+Vector3.UP*.05
	var width:float=sqrt(float(power)) if gene.base<3 else 1.
	warning.scale=Vector3.ONE*gene.radius*2.25*width

func _hold_time(gene:Dictionary)->float:
	return maxf(.58,planned_tier*gene.channel/4.)

func _animate_cast(delta:float,distance:float):
	var gene:Dictionary=skills[cast_index]
	var frame:float=RELEASE[gene.base]
	pose.time+=delta*gene.speed
	if not released:
		charge+=delta
		pose.set_charge(charge,gene.channel)
		var fraction:=minf(1.,charge/gene.channel)
		var tier:=mini(planned_tier,floori(fraction*4.+.00001))
		power=1<<tier
		aura.update_charge(4.*fraction)
		orb.get_child(0).scale=Vector3.ONE*(.22+fraction*.48)
		if pose.two_hands:second_orb.get_child(0).scale=orb.get_child(0).scale
		if distance<selected_range.x*.62 or distance>selected_range.y+2.:
			planned_tier=tier
		var hold:=_hold_time(gene)
		arena.sounds.spatial_charge(self,gene.base,charge,hold)
		if charge<hold:
			pose.time=minf(pose.time,frame-.13)
			if charge<hold-.29:mark=opponent.body.global_position
		_update_warning(gene)
	if not released and pose.time>=frame:
		released=true
		charge_audio.stop()
		arena.sounds.cast(gene,global_position,power,false,allied)
		casts[cast_index]+=1
		last_power=power
		shots_since_heavy=0 if power>=4 else shots_since_heavy+1
		ready_in[cast_index]=gene.cooldown
		var start=orb.global_position
		if pose.two_hands:
			start=start.lerp(second_orb.global_position,.5)
			second_orb.queue_free()
		orb.queue_free()
		warning.queue_free()
		aura.queue_free()
		_launch(gene,start,power)
		if cast_index<0: return
		if gene.has("partner"):
			_launch(gene.partner,start,floori(sqrt(power)))
			if cast_index<0: return
		next_slot=1-cast_index
	if released and pose.time>=pose.end_at:
		_cancel()
		delay=1.35

func _launch(gene:Dictionary,start:Vector3,multiplier:int):
	if gene.has("rite"):
		preload("res://rites.gd").cast(self,gene,start,mark,multiplier,target_group,opponent.body)
		return
	if gene.base==5:
		preload("res://summon.gd").invoke(self,gene,mark,multiplier,target_group)
		return
	var attack=CAST.new()
	attack.target_group=target_group
	if not allied:attack.add_to_group("hostile_spells")
	get_tree().current_scene.add_child(attack)
	attack.fire(gene,global_position,start,mark,multiplier)
