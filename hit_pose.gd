extends SkeletonModifier3D

static var LIB:AnimationLibrary=preload("res://assets/animations.gd").hits
const HEAVY_DAMAGE:=60
var clip:Animation
var elapsed:=0.
var strength:=0.
var heavy:=false
var casting:=false
var aiming:=false
var bones:Array[int]=[]
var base:Array[Basis]=[]

func _ready():
	active=false
	var sk=get_skeleton()
	var sample=LIB.get_animation("LightFront")
	for track in sample.get_track_count():
		bones.append(sk.find_bone(sample.track_get_path(track).get_subname(0)))
	base.resize(bones.size())

func react(amount:int,direction:Vector3,model:Node3D):
	# Uma rajada não deve reiniciar o primeiro quadro a cada projétil.
	var strong=amount>=HEAVY_DAMAGE
	if active and not (strong and not heavy):
		if elapsed<.085 or (heavy and not strong and elapsed<.21):return
	var local=model.global_basis.inverse()*direction
	var side="Front"
	if absf(local.x)>absf(local.z):
		side="Left" if local.x<0. else "Right"
	elif local.z>0.:
		side="Back"
	heavy=strong
	clip=LIB.get_animation(("Heavy" if heavy else "Light")+side)
	strength=lerpf(.82,1.,smoothstep(60.,120.,amount)) if heavy else lerpf(.32,.63,smoothstep(1.,60.,amount))
	elapsed=0.
	active=true

func update_hit(delta:float,dodging:bool,casting_now:bool,aiming_now:bool):
	if not active:return
	elapsed+=delta
	casting=casting_now
	aiming=aiming_now
	if dodging or elapsed>=clip.length:active=false

func _process_modification():
	if not clip:return
	var sk=get_skeleton()
	# Soma a reação à pose corrente sem tocar no quadril, nas pernas ou na velocidade.
	for i in bones.size():
		if bones[i]>=0:base[i]=sk.get_bone_global_pose(bones[i]).basis
	for i in bones.size():
		var idx=bones[i]
		if idx<0:continue
		var weight=strength
		if casting:weight*=.27 if i<5 else .08
		if aiming and idx==sk.find_bone("Head"):weight=0.
		var change=clip.rotation_track_interpolate(i,elapsed)
		var pose=sk.get_bone_global_pose(idx)
		pose.basis=Basis(Quaternion.IDENTITY.slerp(change,weight))*base[i]
		sk.set_bone_global_pose(idx,pose)
