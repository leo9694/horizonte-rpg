extends Node3D
var speed:Vector3
var victim
var damage:int
var ttl=2.
func launch(origin,aim,heavy,hero):
	victim=hero
	global_position=origin
	damage=39 if heavy else 25
	speed=origin.direction_to(aim)*(18. if heavy else 14.)
	look_at(aim,Vector3.UP,true)
	var g=preload("kit.gd").new()
	g.line(Vector3.FORWARD*.57,Vector3.ZERO,.016,Color("e6b97f"))
	g.batch().rod(Vector3.FORWARD*.1,Vector3.BACK*.08,.053,.002,Color("ffe197"),6)
	g.line(Vector3.FORWARD*.57,Vector3.FORWARD*.42,.035,Color("ff5830"))
	var m=MeshInstance3D.new()
	m.mesh=g.batch().mesh()
	m.material_override=preload("bone_smith.gd").material()
	add_child(m)

func _physics_process(delta):
	ttl-=delta
	if ttl<0. or not is_instance_valid(victim) or victim.body.hp<=0:
		queue_free()
		return
	var a=global_position
	var b=a+speed*delta
	var ray=PhysicsRayQueryParameters3D.create(a,b,1,[victim.get_rid()])
	if get_world_3d().direct_space_state.intersect_ray(ray):
		queue_free()
		return
	var target=victim.body
	var p=Geometry3D.get_closest_point_to_segment(target.global_position,a,b)
	var d=p-target.global_position
	if Vector2(d.x,d.z).length()<.46 and absf(d.y)<.83:
		if target.evading:target.evaded_attack.emit(a,b,.46)
		else:target.take_damage(damage,false,speed.normalized())
		queue_free()
	global_position=b
