extends SceneTree
func _initialize():call_deferred("run")
func run():
 var model=load("res://UAL.glb").instantiate()
 root.add_child(model)
 var sk=model.get_node("Armature/Skeleton3D")
 var ap=model.get_node("AnimationPlayer")
 var lib=AnimationLibrary.new()
 ap.add_animation_library("fall",lib)
 for id in [35,36,37,38]:
  var key=["Backward","Forward","Left","Right"][id-35]
  var a=preload("res://convert.gd").retarget_clip(load("res://%s.fbx"%id),^"Armature/Skeleton3D",sk,true)
  lib.add_animation(key,a)
  ap.play("fall/"+key)
  var t=a.find_track(^"Armature/Skeleton3D:pelvis",Animation.TYPE_POSITION_3D)
  var joints={"spine_01":.135,"spine_02":.135,"spine_03":.14,"neck_01":.13,"Head":.115,"calf_l":.087,"calf_r":.087,"foot_l":.084,"foot_r":.084,"lowerarm_l":.082,"lowerarm_r":.082,"hand_l":.065,"hand_r":.065}
  var result=a.duplicate(true)
  var keys={}
  for i in result.get_track_count():
   var bone=sk.find_bone(result.track_get_path(i).get_subname(0))
   if i!=t:keys[bone]=i
   for j in range(result.track_get_key_count(i)-1,-1,-1):result.track_remove_key(i,j)
  for k in roundi(a.length*30)+1:
   var at=minf(a.length,k/30.)
   ap.seek(at,true)
   var hips=sk.get_bone_global_pose(1)
   var blend=1.-smoothstep(.18,.43,hips.origin.y)
   hips.origin.y=lerpf(hips.origin.y,.132,blend)
   sk.set_bone_global_pose(1,hips)
   for name in joints:
    var child=sk.find_bone(name)
    var parent=sk.get_bone_parent(child)
    var joint=sk.get_bone_global_pose(parent)
    var end=sk.get_bone_global_pose(child).origin
    var v=end-joint.origin
    var flat=v.slide(Vector3.UP)
    if flat.length()<.02:continue
    var y=clampf((joints[name]-joint.origin.y)/v.length(),-.98,.98)
    var desired=flat.normalized()*sqrt(1.-y*y)+Vector3.UP*y
    var adjust=Quaternion(v.normalized(),desired.normalized())
    joint.basis=Basis(Quaternion.IDENTITY.slerp(adjust,blend))*joint.basis
    sk.set_bone_global_pose(parent,joint)
   result.position_track_insert_key(t,at,sk.get_bone_pose_position(1))
   for bone in keys:result.rotation_track_insert_key(keys[bone],at,sk.get_bone_pose_rotation(bone))
  ap.stop()
  lib.remove_animation(key)
  lib.add_animation(key,result)
  print(key," ",result.length)
 print(ResourceSaver.save(lib,"res://falls.res",ResourceSaver.FLAG_COMPRESS))
 quit()
