extends SkeletonModifier3D

# Reorienta o rolamento do Mixamo mantendo a direção do alvo no modelo.
var pelvis:int
var contacts:Dictionary={}
var progress:=0.
var direction:=Vector3.BACK

func setup():
	active=false
	var sk=get_skeleton()
	pelvis=sk.find_bone("pelvis")
	if pelvis<0:pelvis=sk.find_bone("mixamorig_Hips")
	var radii={"head":.16,"foot":.10,"ball":.035,"toebase":.035,"calf":.09,"leg":.09,"hand":.07,"lowerarm":.08,"forearm":.08,"upperarm":.12,"arm":.12,"spine":.14}
	for i in sk.get_bone_count():
		var part=sk.get_bone_name(i).to_lower().trim_prefix("mixamorig_").trim_prefix("left").trim_prefix("right").get_slice("_",0)
		if radii.has(part):contacts[i]=radii[part]
	contacts[pelvis]=.14

func _process_modification():
	var sk=get_skeleton()
	var tuck=smoothstep(0.,.18,progress)*(1.-smoothstep(.73,1.,progress))
	var hips=sk.get_bone_global_pose(pelvis)
	var rest=sk.get_bone_global_rest(pelvis)
	var tilt=hips.basis*rest.basis.inverse()
	# Retira o giro frontal original antes de inclinar para o lado ou para trás.
	var pitch=atan2(tilt.y.z,tilt.y.y)
	var axis=Vector3.UP.cross(direction).normalized()
	# Conserva a curvatura do corpo e muda o eixo do giro, inclusive nas diagonais.
	var rotation=Basis(axis,pitch)
	var redirect=rotation*Basis(Vector3.RIGHT,-pitch)
	hips.basis=Basis(Quaternion.IDENTITY.slerp(redirect.get_rotation_quaternion(),tuck))*hips.basis
	sk.set_bone_global_pose(pelvis,hips)
	# Usa os apoios do corpo para manter o ombro, as costas e os pés no chão.
	var floor_y=INF
	for bone in contacts:
		floor_y=minf(floor_y,sk.get_bone_global_pose(bone).origin.y-contacts[bone])
	hips.origin.y+=(-floor_y+.015*sin(PI*progress))*smoothstep(0.,.09,progress)*(1.-smoothstep(.91,1.,progress))
	sk.set_bone_global_pose(pelvis,hips)
