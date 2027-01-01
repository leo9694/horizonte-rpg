extends SceneTree
func _initialize():call_deferred("run")
func run():
 seed(32)
 change_scene_to_file("res://arena_match.tscn")
 await scene_changed
 var times=[]
 var draws=[]
 var last=Time.get_ticks_usec()
 var begin=last
 var worst=0.
 Input.action_press("forward")
 while last-begin<6500000:
  await process_frame
  var now=Time.get_ticks_usec()
  var dt=(now-last)*.001
  last=now
  if now-begin>2000000 and Input.is_action_pressed("forward"):Input.action_release("forward")
  times.append(dt)
  draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
  if dt>maxf(24.,worst):
   print("spike ",dt," at ",(now-begin)*.000001," draws ",draws.back()," nodes ",get_node_count()," process ",Performance.get_monitor(Performance.TIME_PROCESS)," phys ",Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
   worst=dt
 times.sort()
 draws.sort()
 var n=times.size()
 print("stats ",n," median ",times[n/2]," p95 ",times[int(n*.95)]," p99 ",times[int(n*.99)]," max ",times.back()," draws ",draws[n/2]," ",draws.back()," over33 ",times.filter(func(x):return x>33.).size())
 quit()
