extends SceneTree
var src={}
var lib=AnimationLibrary.new()
func _initialize():call_deferred("run")
func run():
 var model=load("res://UAL.glb").instantiate()
 root.add_child(model)
 var sk=model.get_node("Armature/Skeleton3D")
 for id in [31,32,33,71,76]:
  src[id]=preload("res://convert.gd").retarget_clip(load("res://%s.fbx"%id),^"Armature/Skeleton3D",sk,true)
 # tempo relativo, clipe, tempo original, altura do quadril em metros
 make("Jump",.71,[[0.,33,.5,.76],[.12,33,.64,.92],[.5,33,.935,.88],[.9,33,1.14,.92],[1.,33,1.2,.91]])
 make("JumpRun",.71,[[0.,32,.68,.82],[.13,32,.81,.96],[.45,32,1.06,.91],[.55,31,.035,.9],[.9,31,.25,.95],[1.,31,.3,.92]])
 make("Land",.18,[[0.,33,1.2,.91],[.42,33,1.36,.68],[1.,33,1.96,.85]])
 make("LandRun",.14,[[0.,31,.30,.92],[.42,31,.47,.74],[1.,31,.83,.84]])
 make("Roll",.42,[[0.,71,0.,0.],[.26,71,.41,0.],[.49,71,.74,0.],[.71,71,.99,0.],[1.,71,1.4,0.]])
 make("RollRun",.42,[[0.,76,.19,0.],[.22,76,.5,0.],[.48,76,.8,0.],[.69,76,1.14,0.],[.84,76,1.68,0.],[1.,76,2.34,0.]])
 var ap=model.get_node("AnimationPlayer")
 ap.add_animation_library("air",lib)
 for key in ["Roll","RollRun"]:
  var anim=lib.get_animation(key)
  var t=anim.find_track(^"Armature/Skeleton3D:pelvis",Animation.TYPE_POSITION_3D)
  ap.play("air/"+key)
  var values=[]
  for k in anim.track_get_key_count(t):
   ap.seek(anim.track_get_key_time(t,k),true)
   var floor_y=99.
   for i in sk.get_bone_count():
    var name=sk.get_bone_name(i).get_slice("_",0)
    var radius={"Head":.15,"pelvis":.13,"spine":.13,"upperarm":.1,"hand":.065,"calf":.09,"foot":.10,"ball":.018,"lowerarm":.08}.get(name,0.)
    if radius>0.:floor_y=minf(floor_y,sk.get_bone_global_pose(i).origin.y-radius)
   values.append(anim.track_get_key_value(t,k)+Vector3(0,0,-floor_y+.009))
  for k in values.size():anim.track_set_key_value(t,k,values[k])
 # Recuo: percorre a queda pelo ombro no sentido oposto.
 var roll=lib.get_animation("Roll")
 var back=Animation.new()
 back.length=roll.length
 for t in roll.get_track_count():
  var track=back.add_track(roll.track_get_type(t))
  back.track_set_path(track,roll.track_get_path(t))
  for k in range(roll.track_get_key_count(t)-1,-1,-1):
   back.track_insert_key(track,maxf(0.,roll.length-roll.track_get_key_time(t,k)),roll.track_get_key_value(t,k))
 lib.add_animation("RollBack",back)
 print(ResourceSaver.save(lib,"res://acrobatics.res",ResourceSaver.FLAG_COMPRESS))
 quit()
func make(key,duration,keys):
 var anim=Animation.new()
 anim.length=duration
 var sample=src[keys[0][1]]
 var count=roundi(duration*90)
 for t in sample.get_track_count():
  var typ=sample.track_get_type(t)
  var path=sample.track_get_path(t)
  var dst=anim.add_track(typ)
  anim.track_set_path(dst,path)
  for i in count+1:
   var u=float(i)/count
   var j=1
   while keys[j][0]<u:j+=1
   var left=keys[j-1]
   var right=keys[j]
   var f=inverse_lerp(left[0],right[0],u)
   var a=src[left[1]]
   var b=src[right[1]]
   var ta=a.find_track(path,typ)
   var tb=b.find_track(path,typ)
   var time=lerpf(left[2],right[2],f)
   if typ==Animation.TYPE_POSITION_3D:
    var height=lerpf(left[3],right[3],f)
    if height==0.:height=a.position_track_interpolate(ta,time).z
    anim.position_track_insert_key(dst,u*duration,Vector3(0,.03,height))
   else:
    var q=a.rotation_track_interpolate(ta,time) if a==b else a.rotation_track_interpolate(ta,left[2]).slerp(b.rotation_track_interpolate(tb,right[2]),f)
    anim.rotation_track_insert_key(dst,u*duration,q)
 lib.add_animation(key,anim)
