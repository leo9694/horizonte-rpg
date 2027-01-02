extends Node3D

# O jogador da batalha continua no quadro em que a exploração começou.
var avatar:Node3D
var animator:AnimationPlayer
var rig:Skeleton3D
var phase:=0.
var weight:=0.
var lean:=0.
var roll:=0.
var heading:=0.
var landing:=0.
var airborne:=false
var joints={}
var glide:=0.
var trails=preload("res://assets/speed_trails.gd").new()
var glide_rate:=0.
var blend_pose:=0.
var turn_speed:=0.

func _ready():
	add_child(trails)
	trails.position=Vector3.UP*.98
	if rig:
		for i in rig.get_bone_count():joints[rig.get_bone_name(i)]=i
		return
	avatar=preload("res://assets/UAL.glb").instantiate()
	add_child(avatar)
	animator=avatar.get_node("AnimationPlayer")
	animator.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	rig=avatar.get_node("Armature/Skeleton3D")
	for i in rig.get_bone_count():joints[rig.get_bone_name(i)]=i
	animator.play("Idle")
	animator.advance(0.)

func point_bone(name_from,name_to,desired,amount):
	var idx=joints[name_from]
	var t=rig.get_bone_global_pose(idx)
	var axis=rig.get_bone_global_pose(joints[name_to]).origin-t.origin
	var q=Quaternion(axis.normalized(),desired.normalized())
	t.basis=Basis(Quaternion.IDENTITY.slerp(q,amount))*t.basis
	rig.set_bone_global_pose(idx,t)

# A base Idle tem um pé aberto. Reconstruir o eixo completo da perna
# a partir do repouso impede que essa torção passe do quadril à canela.
func leg_segment(parent:String,child:String,direction:Vector3):
	var idx=joints[parent]
	var rest=rig.get_bone_global_rest(idx)
	var axis=rig.get_bone_global_rest(joints[child]).origin-rest.origin
	var rotation=Quaternion(axis.normalized(),direction.normalized())
	var target=rotation*rest.basis.get_rotation_quaternion()
	var current=rig.get_bone_global_pose(idx)
	current.basis=Basis(current.basis.get_rotation_quaternion().slerp(target,weight))
	rig.set_bone_global_pose(idx,current)

func relax_foot(side:String,pitch:float):
	# A flexão é relativa à canela. Não forçar a ponta do pé em um eixo do mundo.
	var foot=joints["foot"+side]
	var calf=joints["calf"+side]
	var rest=rig.get_bone_rest(foot).basis
	var axis=rig.get_bone_global_rest(calf).basis.inverse()*Vector3.RIGHT
	var target=(Basis(axis.normalized(),pitch)*rest).get_rotation_quaternion()
	var current=rig.get_bone_pose_rotation(foot)
	rig.set_bone_pose_rotation(foot,current.slerp(target,weight))
	var toe=joints["ball"+side]
	var neutral=rig.get_bone_rest(toe).basis.get_rotation_quaternion()
	rig.set_bone_pose_rotation(toe,rig.get_bone_pose_rotation(toe).slerp(neutral,weight))

func animate(dt:float,v:Vector3,grounded:bool,thrust:bool,fast:bool=false):
	var horizontal=Vector2(v.x,v.z).length()
	if airborne and grounded:landing=.26
	airborne=not grounded
	landing=maxf(landing-dt,0.)
	# Manter a respiração contínua no ar evita saltos entre clipes de durações diferentes.
	var clip="Idle"
	if grounded:
		if landing>0. and horizontal<1.:clip="Jump_Land"
		elif horizontal>5.:clip="Sprint"
		elif horizontal>.25:clip="Walk"
	if animator.assigned_animation!=clip:animator.play(clip,.22)
	animator.advance(dt*(.78 if airborne else 1.))
	update_pose(dt,v,fast and thrust)
	var pivot=Vector3.UP*.92
	avatar.basis=Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,lean)
	avatar.position=pivot-avatar.basis*pivot+Vector3.UP*(.044*sin(phase)+.045)*weight
	apply_limbs()

func update_pose(dt:float,v:Vector3,fast:bool):
	var horizontal=Vector2(v.x,v.z).length()
	blend_pose=move_toward(blend_pose,1. if airborne else 0.,dt/(.38 if airborne else .24))
	weight=smoothstep(0.,1.,blend_pose)
	# Amortecimento crítico para não transferir trancos da colisão ao esqueleto.
	var speed=v.length()
	var target=smoothstep(8.,18.,speed) if fast and airborne else 0.
	var error=glide-target
	var damping=exp(-12.*dt)
	var change=glide_rate+12.*error
	glide=target+(error+change*dt)*damping
	glide_rate=(glide_rate-12.*change*dt)*damping
	phase=fposmod(phase+dt*(2.28+glide*.78),TAU)
	var yaw_error=0.
	if horizontal>.38:yaw_error=wrapf(atan2(v.x,v.z)-heading,-PI,PI)
	var turn_limit=7.3 if airborne else 11.
	turn_speed=lerpf(turn_speed,clampf(yaw_error*8.,-turn_limit,turn_limit),1.-exp(-14.*dt))
	heading=wrapf(heading+turn_speed*dt,-PI,PI)
	var bank=-turn_speed*.035*glide
	var pitch=.94*target*horizontal/maxf(speed,.01)
	lean=lerpf(lean,pitch*weight,1.-exp(-12.*dt))
	roll=lerpf(roll,bank*weight,1.-exp(-6.*dt))
	rotation.y=heading
	trails.advance(dt,global_basis.inverse()*v,minf(target,glide))

func apply_limbs():
	var wave=sin(phase)
	if weight<.001:return
	for s in [1.,-1.]:
		var side="_l" if s>0 else "_r"
		var follow=sin(phase-.62+s*.31)
		var bend=(.5+.5*s)*(1.-glide)
		# Cotovelos soltos e mãos próximas aos quadris, um pouco atrás ao acelerar.
		point_bone("upperarm"+side,"lowerarm"+side,Vector3(s*(.22+.045*wave+.035*glide),-1.,-.2-.19*glide+.045*follow),weight)
		point_bone("lowerarm"+side,"hand"+side,Vector3(s*(.032+.028*follow),-1.,.28-.36*glide+.05*wave),weight)
		leg_segment("thigh"+side,"calf"+side,Vector3(.08*s,-1.,.055+.38*bend+.054*follow))
		leg_segment("calf"+side,"foot"+side,Vector3(.022*s,-1.,-.21-.29*bend+.075*glide+.055*wave*s))
		relax_foot(side,.16+.085*glide+.027*follow)
	var neck=rig.get_bone_global_pose(joints["neck_01"])
	neck.basis=Basis(Vector3.RIGHT,-lean*.67)*neck.basis
	rig.set_bone_global_pose(joints["neck_01"],neck)
