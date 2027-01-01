extends Node3D
const DNA=preload("res://skill_dna.gd")
const V=preload("res://vfx/visuals.gd")
const MODEL=preload("res://assets/UAL.glb")
static var MOVE:AnimationLibrary=preload("res://assets/animations.gd").movement
static var CAST:AnimationLibrary=preload("res://assets/animations.gd").casts
const FX=preload("res://variant_fx.gd")
var caster
var gene:Dictionary
var role:int
var power:int
var index:int
var count_in_role:int
var element:String
var group:String
var aim:Vector3
var target:Node3D
var tint:Color
var age:=0.
var acted:=false
var life:=3.
var pose=preload("res://cast_pose.gd").new()
var anim:AnimationPlayer
var label:=Label3D.new()

static func invoke(actor,g:Dictionary,point:Vector3,multiplier:int,targets:String):
	var forward:Vector3=point-actor.global_position
	forward.y=0
	forward=forward.normalized() if forward.length()>.01 else Vector3.FORWARD
	var count:=DNA.summon_count(multiplier)
	var right:=forward.cross(Vector3.UP)
	var reach:=Vector2(point.x-actor.global_position.x,point.z-actor.global_position.z).length()
	for i in 3:
		if g.role!=-1 and i!=g.role:continue
		for k in count:
			var echo=new()
			actor.get_tree().current_scene.add_child(echo)
			echo.add_to_group("summons")
			if targets=="hero_hitbox":echo.add_to_group("hostile_spells")
			echo.caster=actor
			echo.gene=g
			echo.role=i
			echo.index=k
			echo.count_in_role=count
			echo.aim=point
			# Distribui a potência inteira, inclusive o resto de 16 / 5.
			echo.power=floori(float(multiplier)/count)+int(k<multiplier%count)
			echo.group=targets
			var lane:=float(k)-float(count-1)*.5
			var offset:=forward*(.85+absf(lane)*.48)+right*lane*1.22
			if g.role==-1:
				if i==1:offset+=forward*minf(1.15*(count-1),maxf(0.,reach-2.))
				else:offset=right*(i-1)*(1.25+.60*(k%2)+.52*k)+forward*(.85+.92*k)
			echo.global_position=(actor.global_position+offset).clamp(Vector3(-97,0,-97),Vector3(97,0,97))
			echo.setup()

func setup():
	element=gene.elements[role]
	tint=DNA.element_color(element)
	tint=Color.from_hsv(tint.h,clampf(tint.s*(1.-.045*index),0.,1.),tint.v)
	var model=MODEL.instantiate()
	add_child(model)
	model.scale=Vector3.ONE*.54
	anim=model.get_node("AnimationPlayer")
	anim.add_animation_library("move",MOVE)
	anim.play("move/Sprint" if role==1 else "move/Idle")
	model.get_node("Armature/Skeleton3D").add_child(pose)
	if role!=1:
		pose.begin(CAST.get_animation("Direct1H01_L" if role==0 else "Omni01"))
	add_child(label)
	label.position.y=1.39
	label.visible=index==0
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size=.0027
	label.font_size=42
	label.outline_size=10
	label.modulate=tint
	label.text=DNA.ROLES[role]
	preload("res://vfx/echo_style.gd").dress(self,model)
	V.motes(self,Vector3.UP*.4,tint,1,25,1.1,.45)
	if role!=2:target=find_target()

func find_target() -> Node3D:
	var best:Node3D
	var score:=INF
	for body in get_tree().get_nodes_in_group(group):
		var dist:=global_position.distance_to(body.global_position)
		if dist>25.:continue
		var miss:float=body.global_position.distance_to(aim)
		var cost:float=dist+miss*.35
		if not body.has_method("hurt"):cost+=50.
		if miss<1.:cost-=30.
		if cost<score:
			best=body
			score=cost
	return best

func _physics_process(delta):
	if not is_instance_valid(caster) or caster.body.hp<=0:
		queue_free()
		return
	age+=delta
	if pose.clip:
		pose.time+=delta*1.3
		if pose.time>=pose.clip.length:pose.clip=null
	if acted:
		life-=delta
		if life<=.00001:
			V.motes(get_parent(),global_position+Vector3.UP*.45,tint,1,20,1.,.35)
			queue_free()
		return
	if role!=2 and (not is_instance_valid(target) or not target.is_in_group(group)):
		target=find_target()
	var point:Vector3=caster.body.global_position if role==2 else (target.global_position if target else aim)
	var to_point:=point-global_position
	to_point.y=0.
	if to_point.length()>.01:rotation.y=atan2(to_point.x,to_point.z)
	if role==1:
		if to_point.length()>.68 and age<3.:
			global_position+=to_point.limit_length(gene.velocity*delta)
			return
		explode()
		queue_free()
		return
	if age<.32+index*.065:return
	acted=true
	var start:=global_position+Vector3.UP*.72
	if index==0:V.flash(self,Vector3.UP*.72,tint,1.6,1.,.22)
	if role==2:
		var body=caster.body
		var amount:=mini(body.max_hp-body.hp,gene.healing*power)
		body.hp+=amount
		if index>0:return
		label.text="Cura" if count_in_role>1 else "+%d PV"%amount
		var ring=V.glyph(caster,V.WAVE,Vector3.UP*.08,.6,tint,true,1.)
		V.fade(ring,.52,3.)
		V.motes(caster,Vector3.UP*.5,tint,1,35,1.3,.65)
	else:
		var attack=FX.new()
		get_parent().add_child(attack)
		attack.target_group=group
		if group=="hero_hitbox":attack.add_to_group("hostile_spells")
		attack.fire(gene.payload,global_position,start,point,power)

func explode():
	var center:=global_position+Vector3.UP*.8
	var wave=V.glyph(get_parent(),V.WAVE,global_position+Vector3.UP*.08,.45,tint,true,1.)
	V.fade(wave,.4,gene.radius*2./.45)
	if index==0:V.flash(get_parent(),center,tint,4.,gene.radius,.28)
	V.motes(get_parent(),center,tint,1,55,gene.radius,.45)
	for body in get_tree().get_nodes_in_group(group):
		if body.global_position.distance_to(center)<=gene.radius:
			body.take_damage(gene.damage*power)
