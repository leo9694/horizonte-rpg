extends SceneTree
func _initialize():call_deferred("run")
func run():
 seed(32)
 var herons=OS.get_cmdline_user_args().has("--garcas")
 if herons:
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(1280,720)
 change_scene_to_file("res://heron_match.tscn" if herons else "res://arena_match.tscn")
 await scene_changed
 if herons:
  var g=current_scene.get_node("Scenery")
  print(root.size," profile ",g.dna.quality," generation ",g.elapsed," ms")
 var load_start=Time.get_ticks_usec()
 for i in 4:await process_frame
 print("Primeiros quatro quadros (ms) ",(Time.get_ticks_usec()-load_start)*.001)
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
 print("FPS médio ",times.size()*1000000./(last-begin))
 times.sort()
 draws.sort()
 var n=times.size()
 print("stats ",n," median ",times[n/2]," p95 ",times[int(n*.95)]," p99 ",times[int(n*.99)]," max ",times.back()," draws ",draws[n/2]," ",draws.back()," over33 ",times.filter(func(x):return x>33.).size())
 unload_current_scene()
 for i in 4:await process_frame
 quit()
