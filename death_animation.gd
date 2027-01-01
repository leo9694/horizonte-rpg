extends RefCounted

static var FALLS:AnimationLibrary=preload("res://assets/animations.gd").falls

static var libraries := {}

static func install(ap:AnimationPlayer,dst:Skeleton3D):
	var path=ap.get_node(ap.root_node).get_path_to(dst)
	var key=str(path,":",dst.get_bone_global_rest(0),":",dst.get_bone_global_rest(1))
	if not libraries.has(key):
		var lib=AnimationLibrary.new()
		lib.add_animation("Dying",FALLS.get_animation("Forward"))
		lib.add_animation("Magic2H",preload("res://assets/animations.gd").casts.get_animation("Direct2H01"))
		for name in FALLS.get_animation_list():lib.add_animation(name,FALLS.get_animation(name))
		libraries[key]=lib
	ap.add_animation_library("death",libraries[key])

static func choose(model:Node3D,direction:Vector3)->StringName:
	var local=model.global_basis.inverse()*direction
	# Neste rig +Z aponta para frente e +X é a esquerda do personagem.
	if maxf(absf(local.x),absf(local.z))<.001:return &"death/Dying"
	if absf(local.z)>=absf(local.x):
		return &"death/Forward" if local.z>0 else &"death/Backward"
	return &"death/Left" if local.x>0 else &"death/Right"

static func play(ap:AnimationPlayer,model:Node3D,direction:Vector3):
	ap.speed_scale=1.
	ap.play(choose(model,direction),.1)
