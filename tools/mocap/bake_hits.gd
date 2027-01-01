extends SceneTree
func _initialize():call_deferred("run")
func run():
 var model=load("res://UAL.glb").instantiate()
 root.add_child(model)
 var sk=model.get_node("Armature/Skeleton3D")
 var ap=model.get_node("AnimationPlayer")
 var lib=AnimationLibrary.new()
 var out=AnimationLibrary.new()
 ap.add_animation_library("hit",lib)
 var parts=["spine_01","spine_02","spine_03","neck_01","Head","clavicle_l","upperarm_l","lowerarm_l","hand_l","clavicle_r","upperarm_r","lowerarm_r","hand_r"]
 # Início útil, pico do impacto e retorno em segundos do clipe original.
 var cuts={39:[.37,.72,1.55],40:[.04,.27,.55],41:[.33,.51,1.1],42:[.00,.19,.56],43:[.0,.22,.97],44:[.13,.42,1.07],45:[.28,.52,1.1],46:[.0,.26,.84]}
 for id in range(39,47):
  var key=("Heavy" if id<43 else "Light")+["Back","Front","Left","Right"][(id-39)%4]
  var a=preload("res://convert.gd").retarget_clip(load("res://%s.fbx"%id),^"Armature/Skeleton3D",sk,true)
  lib.add_animation(key,a)
  ap.play("hit/"+key)
  ap.seek(0.,true)
  var delta_clip=Animation.new()
  delta_clip.length=.34 if id<43 else .22
  var poses=[]
  for part in parts:
   var b=sk.find_bone(part)
   var t=delta_clip.add_track(Animation.TYPE_ROTATION_3D)
   delta_clip.track_set_path(t,NodePath("Rig:"+part))
   poses.append(sk.get_bone_global_pose(b).basis.get_rotation_quaternion().inverse())
  var cuts_for=cuts[id]
  for i in 31:
   var u=i/30.
   var sample=remap(u,0.,.3,cuts_for[0],cuts_for[1]) if u<.3 else remap(u,.3,1.,cuts_for[1],cuts_for[2])
   ap.seek(sample,true)
   var blend=smoothstep(0.,.22,u)*(1.-smoothstep(.36,1.,u))
   for t in parts.size():
    var bone=sk.find_bone(parts[t])
    var q=(sk.get_bone_global_pose(bone).basis.get_rotation_quaternion()*poses[t]).normalized()
    var angle=2.*acos(clampf(absf(q.w),0.,1.))
    var cap=.83 if t<5 else 1.08
    q=Quaternion.IDENTITY.slerp(q,blend*minf(1.,cap/maxf(angle,.001)))
    delta_clip.rotation_track_insert_key(t,delta_clip.length*u,q)
  out.add_animation(key,delta_clip)
  print(key," ",delta_clip.length)
 print(ResourceSaver.save(out,"res://reactions.res",ResourceSaver.FLAG_COMPRESS))
 quit()
