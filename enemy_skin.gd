extends RefCounted

const CHARACTER=preload("res://assets/Ch30.glb")
static var skin:Skin
static var mesh:Mesh

static func install(rig:Skeleton3D):
	if not skin:
		var source=CHARACTER.instantiate()
		var original:MeshInstance3D=source.get_node("Armature/Skeleton3D/Ch30")
		mesh=original.mesh
		skin=bind_character(original.skin,rig)
		source.free()
	for part in rig.find_children("*","MeshInstance3D",true,false):
		part.hide()
	var creature=MeshInstance3D.new()
	creature.name="Ch30"
	creature.mesh=mesh
	creature.skin=skin
	creature.skeleton=NodePath("..")
	rig.add_child(creature)

static func bind_character(original:Skin,rig:Skeleton3D)->Skin:
	var result=Skin.new()
	var names=preload("res://death_animation.gd").bone_map()
	var ual=rig.find_bone("pelvis")>=0
	for i in original.get_bind_count():
		var source_name=String(original.get_bind_name(i))
		var key=source_name.trim_prefix("mixamorig_")
		var bone=source_name
		if ual:
			if key=="HeadTop_End":key="Head"
			if key.ends_with("Toe_End"):key=key.replace("Toe_End","ToeBase")
			if key.ends_with("4"):key=key.left(-1)+"3"
			bone=names.get(key,"")
		var idx=rig.find_bone(bone)
		if idx<0:
			push_warning("Ch30: osso sem correspondência "+source_name)
			idx=0
		# O GLB guarda os vértices em metros. Preserva o pivô do Ch30 e usa os eixos do rig animado.
		var pivot=original.get_bind_pose(i).affine_inverse().origin
		var rest=rig.get_bone_global_rest(idx)
		var basis=rest.basis.inverse()
		result.add_named_bind(rig.get_bone_name(idx),Transform3D(basis,-(basis*pivot)))
	return result
