extends SkeletonModifier3D
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
var gear={}
var phase=0.
var kind:int
var fallen=false
var lead=-1
var ammo:MeshInstance3D
var cords=[]
var aim_pitch=0.

func _process_modification():
	var rig=get_skeleton()
	var draw=smoothstep(0.,.72,phase)
	var strike=smoothstep(.65,1.,phase)
	var return_to_idle=smoothstep(1.18,2.,phase)
	var weight=draw*(1.-return_to_idle)
	var recoil=smoothstep(1.,1.09,phase)*(1.-smoothstep(1.09,1.42,phase))
	var pitch=.19
	var yaw=0.
	var loaded=phase<1. or phase>1.84
	if ammo:
		ammo.visible=loaded and not fallen
		var tension=draw*(1.-smoothstep(.99,1.055,phase)) if kind==2 else (1.-smoothstep(.99,1.05,phase)+smoothstep(1.52,1.87,phase))
		string_pose(tension)
	for s in [-1,1]:
		var suffix="_l" if s==1 else "_r"
		var hand=rig.find_bone("hand"+suffix)
		var lower=rig.find_bone("lowerarm"+suffix)
		var upper=rig.find_bone("upperarm"+suffix)
		var guard=Vector3(.32*s,1.04,.31)
		var wind=guard
		var hit=guard
		var pole=Vector3(s,-1.,-.45)
		pitch=.32
		yaw=0.
		match kind:
			0: # Recolhe a lança e empurra a haste com as duas mãos.
				guard=Vector3(-.29,1.02,.11) if s<0 else Vector3(.08,1.34,.44)
				wind=Vector3(-.32,1.18,-.19) if s<0 else Vector3(-.06,1.21,.31)
				hit=Vector3(-.15,1.22,.37) if s<0 else Vector3(.05,1.20,.51)
				yaw=lerpf(.43,.12,strike)
				pitch=lerpf(.85,lerpf(1.49,1.64,strike),weight)
			2: # Mão esquerda fixa o arco, a direita traz a corda ao rosto.
				guard=Vector3(.32*s,1.03,.27)
				wind=Vector3(.16,1.38,.535) if s>0 else Vector3(.11,1.45,-.025)
				hit=wind
				if s<0:
					pole=Vector3(-1.,.42,-.55)
					hit+=Vector3(-.13,.04,-.1)*recoil
				else:hit.z+=.045*recoil
				pitch=lerpf(.17,aim_pitch-.13*recoil,weight)
				yaw=lerpf(-.87,0.,weight)
			3: # O machado de guarda troca de lado a cada golpe.
				var forward=s==lead
				wind=Vector3(s*.42,1.78,.04) if forward else Vector3(s*.36,1.13,.24)
				hit=Vector3(-s*.12,1.15,.48) if forward else Vector3(s*.49,1.28,.07)
				pitch=lerpf(.42,lerpf(-.81,1.83,strike) if forward else .1,weight)
				yaw=s*lerpf(.28,lerpf(.42,1.09,strike),weight)
			5: # Coronha no ombro, recuo curto e mão de apoio na recarga.
				guard=Vector3(-.17,1.16,.33) if s<0 else Vector3(.08,1.15,.42)
				wind=Vector3(-.16,1.27,.39) if s<0 else Vector3(-.04,1.245,.53)
				hit=wind-Z*.089*recoil
				var reload=smoothstep(1.15,1.42,phase)*(1.-smoothstep(1.72,1.99,phase))
				if s>0:hit=hit.lerp(Vector3(-.055,1.29,.12),reload)
				pitch=lerpf(.23,aim_pitch-.14*recoil,weight)+.41*reload
				yaw=lerpf(-.22,0.,weight)
			6: # A espada cruza na diagonal enquanto o escudo protege o flanco.
				guard=Vector3(.29,1.19,.36) if s>0 else guard
				wind=Vector3(.12,1.36,.45) if s>0 else Vector3(-.54,1.55,-.04)
				hit=Vector3(.47,1.19,.22) if s>0 else Vector3(-.06,1.22,.53)
				pitch=0. if s>0 else lerpf(.33,lerpf(-.42,1.39,strike),weight)
				yaw=.45*strike*weight if s>0 else lerpf(-1.1,.12,strike)*weight
			_: # Conjuração do Mixamo, com a ponta do cajado seguindo a soltura.
				var lift={1:.96,4:1.23,7:1.42,8:.74,9:.26}[kind]
				pitch=lerpf(.16,lerpf(-.29,lift,strike),weight)
				yaw=.24*weight
		if not fallen and kind in [0,2,3,5,6]:
			var goal=guard.lerp(wind.lerp(hit,strike),weight)
			if s>0 and kind==0:
				var shaft=gear[-1].transform
				goal=shaft.origin+shaft.basis.y*lerpf(.44,.21,strike*weight)
			elif s>0 and kind==5:
				var stock=gear[-1].transform
				goal=goal.lerp(stock.origin+stock.basis.z*.17-U*.05,1.-smoothstep(1.14,1.42,phase))
			reach_hand(rig,upper,lower,hand,goal,pole)
		if not gear.has(s):continue
		var wrist=rig.get_bone_global_pose(hand).origin
		var elbow=rig.get_bone_global_pose(lower).origin
		var grip=wrist+elbow.direction_to(wrist)*.066
		if fallen:
			pitch=1.54
			yaw=0.
		gear[s].transform=Transform3D(Basis(U,yaw)*Basis(X,pitch),grip)

func string_pose(tension):
	var bow=kind==2
	var axis=U if bow else X*.67
	var notch=Vector3(0.,.072,-.22-(.35 if bow else .15)*tension)
	ammo.position=notch+Z*.39
	for i in 2:
		var end=axis*(.73 if i else -.73)-Z*.21
		var delta=end-notch
		var basis=Basis(Quaternion(Z,delta.normalized()))
		basis.z*=delta.length()
		cords[i].transform=Transform3D(basis,(end+notch)*.5)

# Cinemática inversa de dois segmentos, sem esticar os ossos.
func reach_hand(rig,upper,lower,hand,goal,pole):
	var shoulder=rig.get_bone_global_pose(upper).origin
	var elbow=rig.get_bone_global_pose(lower).origin
	var a=shoulder.distance_to(elbow)
	var b=elbow.distance_to(rig.get_bone_global_pose(hand).origin)
	var axis=shoulder.direction_to(goal)
	var d=clampf(shoulder.distance_to(goal),absf(a-b)+.005,a+b-.002)
	var x=(a*a-b*b+d*d)/(2.*d)
	var bend=pole.slide(axis).normalized()*sqrt(maxf(0.,a*a-x*x))
	orient(rig,upper,lower,axis*x+bend)
	orient(rig,lower,hand,axis*(d-x)-bend)

func orient(rig,idx,end,axis):
	var t=rig.get_bone_global_pose(idx)
	var from=t.origin.direction_to(rig.get_bone_global_pose(end).origin)
	t.basis=Basis(Quaternion(from,axis.normalized()))*t.basis
	rig.set_bone_global_pose(idx,t)
