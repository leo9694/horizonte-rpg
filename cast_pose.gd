extends SkeletonModifier3D

# Sobrepõe o gesto ao tronco sem interromper o ciclo das pernas.
var clip: Animation
var time := 0.0
var tracks := {}
var hips := -1
var pelvis := 0
var lock_point:=Vector3.INF
var aim:=Vector3.INF
var spine:=-1
var head:=-1

const DNA=preload("res://skill_dna.gd")
static var LIB:AnimationLibrary=preload("res://assets/animations.gd").combat
const CLASSIC=preload("res://assets/animations.gd").CLIPS
var hands:Array=[]
# Quadro da extensão das mãos em cada clipe, em segundos.
const CONTACT={"Fire":.4,"Ice":.4,"Hex":.4,"Lightning":.65,"Magic2H":.84,"Direct2H01":.84,
	"Bless":.37,"Bestow":.37,"Pulse":.37,"Reap":.4,"Surge":.55,"Channel":.48,"Ritual":.65}
const END=[.93,.93,1.2,1.14,.94,1.14,.94,.93]
var gesture:="Fire"
var release_at:=.4
var end_at:=.93
var two_hands:=false
var charge_seconds:=0.
var charge_level:=0.
var force:=0.

static func select_gesture(g:Dictionary)->String:
	var mode:int=g.get("pattern",0)
	var arc:int=g.get("path_id",0)
	var heavy=g.damage>=45 or g.get("hit_mode")==2 or DNA.PREP[g.base]/g.speed>=.38
	if g.has("shape"):
		match g.shape:
			DNA.Shape.AURA:return "Bless" if g.aspect==0 else "Ritual"
			DNA.Shape.ORB:return "Channel" if mode==1 else "Bestow"
			DNA.Shape.PILLAR:return "Lightning" if mode==0 else "Bless"
			DNA.Shape.CIRCLE:return "Pulse" if mode==0 else "Ritual"
			DNA.Shape.SKULL:return ["Hex","Reap","Surge"][mode]
			DNA.Shape.SCYTHE:return "Ritual" if mode==2 else "Reap"
			DNA.Shape.HANDS:return "Bless" if mode==0 else "Ritual"
			DNA.Shape.MIST:return "Pulse" if mode==0 else "Reap"
	if not g.has("form"):return CLASSIC[g.base]
	match g.base:
		0,1:
			if mode==2:return "Channel"
			if mode==1:return "Surge" if heavy else "Reap"
			if arc==1:return "Hex"
			if heavy:return "Surge"
			if arc==3:return "Ice" if g.base==0 else "Fire"
			return CLASSIC[g.base]
		2:return ["Direct2H01" if g.form==6 else "Magic2H","Surge","Channel"][mode]
		3:
			if g.form==9:return "Ritual"
			if g.form==10:return "Bless" if mode!=1 else "Lightning"
			return "Lightning" if mode==0 else "Ritual"
		4:
			if g.form==14:return "Pulse"
			return ["Pulse","Surge","Reap"][mode]
	return CLASSIC[g.base]

func begin_skill(g:Dictionary,player:AnimationPlayer,override_gesture:=""):
	gesture=select_gesture(g) if override_gesture.is_empty() else override_gesture
	clip=player.get_animation("death/Magic2H") if gesture=="Magic2H" else LIB.get_animation(gesture)
	release_at=DNA.PREP[g.base]
	end_at=END[g.base]
	var index=CLASSIC.find(gesture)
	hands=preload("res://assets/animations.gd").HANDS[index] if index>=0 else ["l","r"]
	two_hands=hands.size()==2
	charge_seconds=0.
	charge_level=0.
	force=clampf(g.damage/85.,.12,1.)
	aim=Vector3.INF
	_bind_tracks()

func begin(animation:Animation):
	clip=animation
	gesture=""
	end_at=clip.length
	_bind_tracks()

func _bind_tracks():
	time = 0
	tracks.clear()
	hips=-1
	var sk := get_skeleton()
	pelvis=maxi(0,sk.find_bone("pelvis"))
	spine=sk.find_bone("spine_01")
	head=sk.find_bone("Head")
	for t in clip.get_track_count():
		if clip.track_get_type(t)!=Animation.TYPE_ROTATION_3D: continue
		var bone := sk.find_bone(clip.track_get_path(t).get_subname(0))
		if bone == pelvis:
			hips = t
		else:
			var parent := bone
			while parent>0:
				if parent==sk.find_bone("spine_01"):
					tracks[bone] = t
					break
				parent = sk.get_bone_parent(parent)

func _process_modification():
	_apply_cast()
	if not lock_point.is_finite():return
	var sk=get_skeleton()
	if head<0:head=sk.find_bone("Head")
	if head<0:return
	var face=sk.get_bone_global_pose(head)
	var look=sk.to_local(lock_point)-face.origin
	if look.length_squared()<.001:return
	var correction=Quaternion(face.basis.z.normalized(),look.normalized())
	var weight=minf(1.,.65/maxf(.001,correction.get_angle()))
	face.basis=Basis(Quaternion.IDENTITY.slerp(correction,weight))*face.basis
	sk.set_bone_global_pose(head,face)

func set_charge(seconds:float,total:float):
	charge_seconds=seconds
	charge_level=clampf(seconds/total,0.,1.)

# Relógios separados para a animação e o dano. A carga respira sem atrasar a soltura.
func sample_time()->float:
	if gesture.is_empty():return time
	var contact:float=CONTACT[gesture]
	if time>=release_at:
		return remap(minf(time,end_at),release_at,end_at,contact,clip.length)
	var hold=smoothstep(.28,.62,charge_seconds)*smoothstep(.0,.13,release_at-time)
	var sway=(.5-.5*cos(charge_seconds*5.4))*.031*hold
	return maxf(0.,time*contact/release_at-sway)

func _apply_cast():
	if not clip: return
	var sk := get_skeleton()
	var sample=sample_time()
	var blend := smoothstep(0,0.11,time)*smoothstep(0,0.19,end_at-time)
	for bone in tracks:
		var rot := clip.rotation_track_interpolate(tracks[bone],sample)
		if sk.get_bone_parent(bone)==pelvis and hips>=0:
			rot = sk.get_bone_pose_rotation(pelvis).inverse()*clip.rotation_track_interpolate(hips,sample)*rot
		sk.set_bone_pose_rotation(bone,sk.get_bone_pose_rotation(bone).slerp(rot,blend))
	# No UAL o quadril da locomoção gira sob o gesto. Compensa a torção no tronco.
	if spine<0 or head<0 or not aim.is_finite() or blend<=0.:return
	var face=sk.get_bone_global_pose(head)
	var desired=sk.to_local(aim)-face.origin
	if desired.length_squared()<.001:return
	var forward=face.basis.z.normalized()
	var yaw=wrapf(atan2(desired.x,desired.z)-atan2(forward.x,forward.z),-PI,PI)
	var torso=sk.get_bone_global_pose(spine)
	# Inclinação da coluna, sem deslocar a cápsula ou as pernas.
	var elapsed=time-release_at
	var breath=sin(charge_seconds*5.4)*.036*smoothstep(.25,.65,charge_seconds)*(1.-smoothstep(-.13,0.,elapsed))
	var kick=smoothstep(0.,.065,elapsed)*(1.-smoothstep(.065,.26,elapsed))
	var lean=breath+kick*(.035+.065*force+.08*charge_level)
	torso.basis=Basis(Vector3.RIGHT,lean*blend)*torso.basis
	torso.basis=Basis(Vector3.UP,clampf(yaw,-1.15,1.15)*blend)*torso.basis
	sk.set_bone_global_pose(spine,torso)
	if lock_point.is_finite():return
	face=sk.get_bone_global_pose(head)
	var look=sk.to_local(aim)-face.origin
	if look.length_squared()<.001:return
	var correction=Quaternion(face.basis.z.normalized(),look.normalized())
	var weight=blend*minf(1.,.65/maxf(.001,correction.get_angle()))
	face.basis=Basis(Quaternion.IDENTITY.slerp(correction,weight))*face.basis
	sk.set_bone_global_pose(head,face)
