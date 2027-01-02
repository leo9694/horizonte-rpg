extends SceneTree

var visual=false
var pose
var cam
var max_hand=0.
var max_ankle=0.
var toe_yaw=0.
var worst_step=0.
var prev={}
var worst_turn=0.
var label=""
func _initialize():call_deferred("run")

func snap(name):
	if not visual:return
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../.engine/"+name+".png")

func sample(v,ground,hover,count,fast=false):
	for i in count:
		pose.animate(1./120.,v,ground,hover,fast)
		var rig=pose.rig
		for side in ["_l","_r"]:
			var foot=rig.get_bone_global_pose(pose.joints["foot"+side])
			var hand=rig.get_bone_global_pose(pose.joints["hand"+side])
			var hip=rig.get_bone_global_pose(pose.joints.pelvis)
			if pose.weight>.98 and hover:
				var toes=rig.get_bone_global_pose(pose.joints["ball"+side]).origin-foot.origin
				toe_yaw=maxf(toe_yaw,absf(rad_to_deg(atan2(toes.x,toes.z))))
				max_hand=maxf(max_hand,absf(hand.origin.x-hip.origin.x))
				var ankle=pose.joints["foot"+side]
				var angle=rig.get_bone_rest(ankle).basis.get_rotation_quaternion().angle_to(rig.get_bone_pose_rotation(ankle))
				max_ankle=maxf(max_ankle,rad_to_deg(angle))
			if prev.has(side):
				worst_step=maxf(worst_step,foot.origin.distance_to(prev[side].origin))
				var turn=rad_to_deg(foot.basis.get_rotation_quaternion().angle_to(prev[side].basis.get_rotation_quaternion()))
				if turn>worst_turn:
					worst_turn=turn
					label=str(pose.animator.assigned_animation," ",i)
			prev[side]=foot

func run():
	visual=DisplayServer.get_name()!="headless"
	if visual:
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(720,630)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../.engine"))
	pose=preload("res://assets/flight_pose.gd").new()
	root.add_child(pose)
	cam=Camera3D.new()
	cam.fov=37
	root.add_child(cam)
	var sun=DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees=Vector3(-28,38,0)
	var fill=DirectionalLight3D.new()
	root.add_child(fill)
	fill.rotation_degrees=Vector3(-36,-83,0)
	fill.light_energy=.55
	sample(Vector3.ZERO,true,false,60)
	sample(Vector3.UP*5.,false,true,90)
	sample(Vector3.ZERO,false,true,240)
	cam.look_at_from_position(Vector3(1.6,1.22,2.93),Vector3(0,.95,0))
	await snap("pose-front")
	cam.look_at_from_position(Vector3(3.2,1.,.1),Vector3(0,.95,0))
	await snap("pose-side")
	sample(Vector3.ZERO,false,true,240)
	sample(Vector3.BACK*8.,false,true,130)
	var upright=absf(pose.lean)<.001 and not pose.trails.visible
	sample(Vector3.BACK*22.,false,true,130,true)
	var boosted=pose.lean>.8 and pose.trails.visible
	await snap("pose-fast")
	sample(Vector3.ZERO,false,true,180)
	sample(Vector3.DOWN*6.,false,false,60)
	sample(Vector3.ZERO,true,false,110)
	print("abertura dos pés ",toe_yaw," graus")
	print("mão lateral ",max_hand," m, tornozelo ",max_ankle," graus, variação máxima em 1/120 s ",worst_step," m, ",worst_turn," graus em ",label)
	var valid=upright and boosted and max_ankle<22. and toe_yaw<8. and max_hand<.34 and worst_step<.04 and worst_turn<5.
	quit(0 if valid else 1)
