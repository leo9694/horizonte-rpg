extends CharacterBody3D

const DNA=preload("res://skill_dna.gd")
const V=preload("res://vfx/visuals.gd")
const CLIPS=preload("res://spells.gd").CLIPS
const RELEASE=preload("res://spells.gd").RELEASE
const LIB=preload("res://assets/y_cast.res")
const BODY=preload("res://combat_body.gd")
const CAST=preload("res://variant_fx.gd")
var arena
var hero
var home:Vector3
var number:int
var skills:Array[Dictionary]=[]
var body=BODY.new()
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
var warning:Node3D
var orb:Node3D
var casts:=[0,0]
var text:=Label3D.new()
var title:=Label3D.new()
var anger:=0.
@onready var model:Node3D=$YBot
@onready var anim:AnimationPlayer=$YBot/AnimationPlayer
@onready var rig:Skeleton3D=$YBot/Skeleton3D

func _ready():
	home=position
	side=1. if number%2==0 else -1.
	hero=arena.hero
	body.setup(self,"magic_targets",240)
	body.damaged.connect(_hit)
	body.defeated.connect(_die)
	anim.add_animation_library("move",preload("res://assets/y_move.res"))
	anim.play("move/Idle")
	rig.add_child(pose)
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
	var circle=V.glyph(self,V.RING,Vector3.UP*.035,1.48,Color("fb433f"),true)
	circle.visibility_range_end=25.
	collision_layer=2
	collision_mask=3

func _hit(_amount):
	chasing=true
	anger=6.
	title.modulate=Color.WHITE

func _die():
	_cancel()
	arena.defeat(self)
	collision_layer=0
	collision_mask=0
	set_physics_process(false)
	visible=false
	queue_free()

func _cancel():
	pose.clip=null
	cast_index=-1
	if is_instance_valid(aura):aura.queue_free()
	if is_instance_valid(orb):orb.queue_free()
	if is_instance_valid(warning):warning.queue_free()

func retreat():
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
	body.tick(delta)
	if body.hp<=0:return
	var distance:=global_position.distance_to(hero.global_position)
	var direction:Vector3=global_position.direction_to(hero.global_position)
	direction.y=0.
	direction=direction.normalized()
	anger=maxf(0.,anger-delta)
	if distance<14. and arena.started and hero.body.shield<=0: chasing=true
	if (distance>29. and anger<=0) or hero.body.hp<=0: chasing=false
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
	velocity.y=-1.
	move_and_slide()
	position.x=clampf(position.x,-97,97)
	position.z=clampf(position.z,-97,97)
	var clip:="move/Idle"
	if desired.length()>2.: clip="move/Sprint"
	elif desired.length()>.1: clip="move/Walk"
	if anim.current_animation!=clip:anim.play(clip,.14)
	anim.speed_scale=body.speed_factor*(1.32 if dodge_left>0 else (.76 if clip=="move/Sprint" else 1.))
	var pixels:=clampf((distance+4.)*.00036,.0038,.0078)
	text.pixel_size=pixels
	title.pixel_size=pixels
	text.position.y=2.14+pixels*73.
	title.text="Mago %02d   •   %d / %d"%[number,body.hp,body.max_hp]
	title.modulate=Color.WHITE if body.impact>0 else Color("ff9a86")
	if dodge_left>0:
		text.text="Esquiva"
		text.modulate=Color("c4faff")
	elif cast_index>=0 and not released:
		var gene:Dictionary=skills[cast_index]
		text.text="%s  ×%d  %s"%[gene.short,power,"◆".repeat(mini(4,floori(4.*charge/gene.channel)))]
		text.modulate=gene.color
	else:
		text.text=body.effect_text
		text.modulate=Color("ccfaff")

# Intervalo desejado e margem para iniciar o ataque, em metros.
func preferred(gene:Dictionary) -> Vector2:
	match gene.base:
		5: return Vector2(8.,14.)
		4: return Vector2(maxf(1.35,gene.radius*.39),gene.radius*.8)
		3: return Vector2(9.5,15.)
		2: return Vector2(10.5,16.)
		_: return Vector2(5.5,clampf(gene.velocity*.48,8.,14.))

func _position_for_cast(direction:Vector3,distance:float,delta:float) -> Vector3:
	if cast_index<0:
		var other:=1-next_slot
		if skills[next_slot].get("role")==2 and body.hp==body.max_hp:
			next_slot=other
			other=1-next_slot
		var reach:=preferred(skills[next_slot])
		var alt:=preferred(skills[other])
		# Se a alternativa já alcança o jogador, evita atravessar o mapa com um pulso.
		if (skills[other].get("role")!=2 or body.hp<body.max_hp) and ready_in[other]<=0. and (ready_in[next_slot]>.65 or distance>reach.y+5. or distance<reach.x*.55):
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
		if absf(position.x-direction.x*3.)>96. or absf(position.z-direction.z*3.)>96.:
			retreat_dir=direction.cross(Vector3.UP)*side
		return retreat_dir*(2.1 if cast_index>=0 else 3.65)
	if cast_index>=0: return Vector3.ZERO
	strafe_time-=delta
	if strafe_time<=0.:
		side=-side
		strafe_time=arena.rng.randf_range(1.2,2.3)
	return direction.cross(Vector3.UP)*side*1.4

func _escape_vector(gene:Dictionary,source:Vector3,point:Vector3) -> Vector3:
	if gene.base==5: return Vector3.ZERO
	var radius:float=gene.get("radius",DNA.RADIUS[gene.base]*gene.area)
	var away:Vector3=body.global_position-source
	away.y=0.
	if gene.base==4:
		return away.normalized() if away.length()<radius+.7 else Vector3.ZERO
	if gene.base==3:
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
	var s=hero.spells
	if dodge_cooldown>0. or distance>24. or (not (s.casting and not s.released) and s.danger_time<=0.): return
	if seen_cast!=s.cast_serial:
		seen_cast=s.cast_serial
		reaction=arena.rng.randf_range(.16,.32) if arena.rng.randf()<.7 else -1.
	if reaction<0.:return
	var escape:=_escape_vector(s.current,s.aim_origin,s.aim_mark)
	if escape.is_zero_approx() and s.current.has("partner"):
		escape=_escape_vector(s.current.partner,s.aim_origin,s.aim_mark)
	if escape.is_zero_approx():return
	reaction=maxf(0.,reaction-delta)
	if reaction>0.:return
	if cast_index>=0 and not released:
		if charge>=skills[cast_index].channel*.5: return
		_cancel()
		delay=.5
	elif cast_index>=0: _cancel()
	if absf(position.x+escape.x*3.)>96. or absf(position.z+escape.z*3.)>96.: escape=-escape
	dodge_dir=escape
	dodge_left=.37
	dodge_cooldown=arena.rng.randf_range(2.6,4.)
	dodges+=1
	reaction=-1.
	V.motes(self,Vector3.UP*.17,Color("c4faff"),1,16,1.3,.28)

func _choose_tier(distance:float) -> int:
	var gene:Dictionary=skills[next_slot]
	if distance<preferred(gene).x*.85 or body.hp<50: return 0
	if hero.body.speed_factor<.65 or distance>11.:
		if shots_since_heavy>=2: return arena.rng.randi_range(2,4)
		return 1
	if shots_since_heavy>=3 and distance>=6.: return arena.rng.randi_range(2,4)
	return 1 if (casts[0]+casts[1])%2==0 else 0

func _begin_cast():
	planned_tier=_choose_tier(global_position.distance_to(hero.global_position))
	cast_index=next_slot
	released=false
	charge=0.
	power=1
	var gene:Dictionary=skills[cast_index]
	pose.begin(LIB.get_animation(CLIPS[gene.base]))
	mark=hero.body.global_position
	warning=V.glyph(self,V.RING,Vector3.UP*.05,1.,Color("ff5143"),true,1.,.08)
	warning.top_level=true
	_update_warning(gene)
	orb=BoneAttachment3D.new()
	rig.add_child(orb)
	orb.bone_name="mixamorig_RightHand" if gene.base==1 else "mixamorig_LeftHand"
	preload("res://magic_fx.gd").orb(orb,gene.color,.12)
	aura=preload("res://aura.gd").new()
	add_child(aura)
	aura.setup(gene.color,false)

func _update_warning(gene:Dictionary):
	warning.global_position=Vector3(mark.x,.05,mark.z) if gene.base not in [4,5] else global_position+Vector3.UP*.05
	var width:float=sqrt(float(power)) if gene.base<3 else 1.
	warning.scale=Vector3.ONE*gene.radius*2.25*width

func _animate_cast(delta:float,distance:float):
	var gene:Dictionary=skills[cast_index]
	var frame:float=RELEASE[gene.base]
	pose.time+=delta*gene.speed
	if not released:
		charge+=delta
		var fraction:=minf(1.,charge/gene.channel)
		var tier:=mini(planned_tier,floori(fraction*4.+.00001))
		power=1<<tier
		aura.update_charge(4.*fraction)
		orb.get_child(0).scale=Vector3.ONE*(.22+fraction*.48)
		if distance<selected_range.x*.62 or distance>selected_range.y+2.:
			planned_tier=tier
		var hold:=maxf(.58,planned_tier*gene.channel/4.)
		if charge<hold:
			pose.time=minf(pose.time,frame-.13)
			if charge<hold-.29:mark=hero.body.global_position
		_update_warning(gene)
	if not released and pose.time>=frame:
		released=true
		casts[cast_index]+=1
		last_power=power
		shots_since_heavy=0 if power>=4 else shots_since_heavy+1
		ready_in[cast_index]=gene.cooldown
		var start=orb.global_position
		orb.queue_free()
		warning.queue_free()
		aura.queue_free()
		_launch(gene,start,power)
		if cast_index<0: return
		if gene.has("partner"):
			_launch(gene.partner,start,floori(sqrt(power)))
			if cast_index<0: return
		next_slot=1-cast_index
	if pose.time>=pose.clip.length:
		_cancel()
		delay=1.35

func _launch(gene:Dictionary,start:Vector3,multiplier:int):
	if gene.base==5:
		preload("res://summon.gd").invoke(self,gene,mark,multiplier,"hero_hitbox")
		return
	var attack=CAST.new()
	attack.target_group="hero_hitbox"
	attack.add_to_group("hostile_spells")
	get_tree().current_scene.add_child(attack)
	attack.fire(gene,global_position,start,mark,multiplier)

