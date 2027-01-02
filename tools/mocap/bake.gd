extends SceneTree
func _initialize():call_deferred("run")
func run():
 var model=load("res://UAL.glb").instantiate()
 root.add_child(model)
 var sk=model.get_node("Armature/Skeleton3D")
 var ap=model.get_node("AnimationPlayer")
 var lib=AnimationLibrary.new()
 ap.add_animation_library("combat",lib)
 var clips={47:"RunBack",48:"RunForward",49:"RunLeft",50:"RunRight",51:"Sprint",80:"Running",54:"WalkBack",55:"WalkForward",56:"WalkLeft",57:"WalkRight",30:"Idle",11:"Fire",12:"Ice",10:"Lightning",15:"Pulse",44:"Hit",13:"Hex",14:"Bless",18:"Bestow",16:"Reap",19:"Surge",20:"Channel",21:"Ritual"}
 # Início, soltura, fim, soltura normalizada e duração final.
 var times={19:[.52,1.16,3.86,.55,1.06],20:[.43,1.02,3.13,.48,.98],21:[1.12,2.13,2.94,.65,1.14],13:[.43,.92,1.36,.4,.93],14:[.97,1.48,1.97,.37,.94],18:[1.05,1.6,2.16,.37,.94],16:[.44,1.49,2.05,.4,.93],11:[.55,1.14,1.62,.4,.93],12:[.14,.65,1.21,.4,.93],10:[.22,.8,1.46,.65,1.14],15:[.65,1.32,1.91,.37,.94],44:[0.,.2,.7,.095,.32]}
 for id in clips:
  var a=preload("res://convert.gd").retarget_clip(load("res://%s.fbx"%id),^"Armature/Skeleton3D",sk,true)
  if times.has(id):
   var params=times[id]
   var new=Animation.new()
   new.length=params[4]
   # Os clipes 03 e 04 sustentam a extensão por quase dois segundos.
   var sustain={19:3.20,20:2.57}.get(id,0.)
   for t in a.get_track_count():
    if a.track_get_type(t)!=Animation.TYPE_ROTATION_3D:continue
    var track=new.add_track(Animation.TYPE_ROTATION_3D)
    new.track_set_path(track,a.track_get_path(t))
    for k in range(ceili(new.length*60.)+1):
     var time=minf(k/60.,new.length)
     var src=remap(time,0.,params[3],params[0],params[1]) if time<=params[3] else remap(time,params[3],new.length,params[1],params[2])
     if sustain>0. and time>params[3]:
      var held=params[3]+.11
      src=remap(time,params[3],held,params[1],sustain) if time<held else remap(time,held,new.length,sustain,params[2])
     new.rotation_track_insert_key(track,time,a.rotation_track_interpolate(t,src))
   a=new
  else:
   a.loop_mode=Animation.LOOP_LINEAR
   for t in a.get_track_count():
    if a.track_get_type(t)!=Animation.TYPE_POSITION_3D:continue
    var last=a.track_get_key_count(t)-1
    var start=a.track_get_key_value(t,0)
    print(a.track_get_path(t)," ",start," ",sk.get_bone_rest(1).origin)
    var end=a.track_get_key_value(t,last)
    a.set_meta("stride",snappedf(start.distance_to(end),.001))
    for k in last+1:
     var p=a.track_get_key_value(t,k)
     var line=start.lerp(end,a.track_get_key_time(t,k)/a.length)
     p.x-=line.x
     p.y-=line.y
     p.z+={47:-.02,48:.005,49:-.008,50:.002,51:.04,80:.002}.get(id,-.011)
     a.track_set_key_value(t,k,p)
  lib.add_animation(clips[id],a)
  ap.play("combat/"+clips[id])
  var feet=[]
  for k in 12:
   ap.seek(a.length*k/12.,true)
   if k==0:print(sk.get_bone_global_pose(1).origin," root ",sk.get_bone_global_pose(0).origin)
   var ends=[]
   for side in ["l","r"]:
    var heel=sk.get_bone_global_pose(sk.find_bone("foot_"+side)).origin.y-.103
    var toe=sk.get_bone_global_pose(sk.find_bone("ball_"+side)).origin.y-.016
    ends.append(roundi(minf(heel,toe)*100))
   feet.append("%d/%d"%ends)
  print(id," ",a.get_track_count()," ",a.get_meta("stride",0)," ",feet)
 print(ResourceSaver.save(lib,"res://combat_mix.res",ResourceSaver.FLAG_COMPRESS))
 quit()
