extends SkeletonModifier3D

static var LIB:AnimationLibrary=preload("res://assets/animations.gd").combat
var phase:=0.
var stride:=Vector3.ZERO
var legs:=[]
var weights:Dictionary={}
var tracks:Dictionary={}
var pelvis:int

static func movement(base:AnimationLibrary)->AnimationLibrary:
	var lib=base.duplicate()
	for key in ["Idle","Sprint"]:
		lib.remove_animation(key)
		lib.add_animation(key,LIB.get_animation(key))
	return lib

func _ready():
	var sk=get_skeleton()
	pelvis=sk.find_bone("pelvis")
	for suffix in ["_l","_r"]:
		legs.append([sk.find_bone("thigh"+suffix),sk.find_bone("calf"+suffix),sk.find_bone("foot"+suffix)])
	for name in LIB.get_animation_list():
		if not name.begins_with("Walk") and not name.begins_with("Run") and name!="Sprint":continue
		var clip=LIB.get_animation(name)
		var indices={}
		for t in clip.get_track_count():
			var bone=sk.find_bone(clip.track_get_path(t).get_subname(0))
			if bone>=0:
				indices[-1 if clip.track_get_type(t)==Animation.TYPE_POSITION_3D else bone]=t
		tracks[clip]=indices
	influence=0.
	active=false

func update_stride(local:Vector3,grounded:bool,delta:float):
	if not grounded or pelvis<0:
		active=false
		influence=0.
		weights.clear()
		return
	var speed=local.length()
	var moving=speed>.08
	influence=move_toward(influence,1. if moving else 0.,delta*10.)
	active=influence>0.
	if not active:
		weights.clear()
		return
	if not moving:return
	stride=local.normalized()
	var run=smoothstep(1.65,2.85,speed)
	var side=absf(stride.x)/(absf(stride.x)+absf(stride.z))
	var forward="Forward" if stride.z>=0 else "Back"
	var across="Left" if stride.x>=0 else "Right"
	var goal={}
	var sprint=smoothstep(4.9,6.7,speed) if stride.z>0 else 0.
	goal[LIB.get_animation("Walk"+forward)]=(1.-side)*(1.-run)
	goal[LIB.get_animation("Walk"+across)]=side*(1.-run)
	goal[LIB.get_animation("Run"+forward)]=(1.-side)*run*(1.-sprint)
	goal[LIB.get_animation("Run"+across)]=side*run
	goal[LIB.get_animation("Sprint")]=(1.-side)*sprint
	# Os ciclos usam a mesma fase de apoio. Mistura sem reiniciar a passada.
	var blend=1. if weights.is_empty() else 1.-exp(-26.*delta)
	for clip in goal:
		if not weights.has(clip):weights[clip]=0.
	var distance=0.
	for clip in weights.keys():
		var w=lerpf(weights[clip],goal.get(clip,0.),blend)
		if w<.002:
			weights.erase(clip)
			continue
		weights[clip]=w
		distance+=w*clip.get_meta("stride")
	phase=fposmod(phase+delta*minf(3.15,speed/maxf(.1,distance)),1.)

func _process_modification():
	var sk=get_skeleton()
	var total=0.
	for clip in weights:
		total+=weights[clip]
		var ratio:float=weights[clip]/total
		var time:float=phase*clip.length
		var map:Dictionary=tracks[clip]
		for bone in map:
			if bone==-1:
				var p=clip.position_track_interpolate(map[bone],time)
				sk.set_bone_pose_position(pelvis,sk.get_bone_pose_position(pelvis).lerp(p,ratio))
			else:
				var q=clip.rotation_track_interpolate(map[bone],time)
				sk.set_bone_pose_rotation(bone,sk.get_bone_pose_rotation(bone).slerp(q,ratio))

	# Ao misturar recuo e corrida lateral, separa os tornozelos se as trajetórias coincidirem.
	var gap=sk.get_bone_global_pose(legs[0][2]).origin-sk.get_bone_global_pose(legs[1][2]).origin
	if gap.length()<.17:
		var apart=gap.normalized() if gap.length()>.01 else Vector3.RIGHT
		for i in 2:
			var joint=sk.get_bone_global_pose(legs[i][0])
			var leg=sk.get_bone_global_pose(legs[i][2]).origin-joint.origin
			var offset=apart*(.17-gap.length())*(.5-i)
			joint.basis=Basis(Quaternion(leg.normalized(),(leg+offset).normalized()))*joint.basis
			sk.set_bone_global_pose(legs[i][0],joint)
