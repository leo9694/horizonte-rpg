extends CanvasLayer

const Pose=preload("res://assets/flight_pose.gd")
const WALL_LAYER=1<<18
const STEP=1./90.
@onready var hero=get_node("../Hero")
var active:=false
var free_camera:=false
var flying:=false
var grounded:=false
var motion:=Vector3.ZERO
var saved:Dictionary={}
var hidden_labels:Array[Label3D]=[]
var last_tick:int
var hint:Label
var switch:Button
var pose
var drone:Camera3D
var collider_key=[]
var walls:StaticBody3D
var arm_length:=4.4

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	layer=110
	set_process(false)
	hide()
	var hud=HBoxContainer.new()
	hud.add_theme_constant_override("separation",10)
	add_child(hud)
	hud.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hud.offset_top=-65
	hud.offset_bottom=-22
	hud.alignment=BoxContainer.ALIGNMENT_CENTER
	hint=Label.new()
	hint.add_theme_color_override("font_color",Color("ffedc8"))
	hint.add_theme_font_size_override("font_size",15)
	var bg=StyleBoxFlat.new()
	bg.bg_color=Color("101a2ce8")
	bg.set_content_margin_all(12)
	bg.set_corner_radius_all(7)
	hint.add_theme_stylebox_override("normal",bg)
	hud.add_child(hint)
	switch=Button.new()
	switch.focus_mode=Control.FOCUS_NONE
	var button_bg=bg.duplicate()
	button_bg.bg_color=Color("134b56f5")
	button_bg.set_border_width_all(1)
	button_bg.border_color=Color("dfb665")
	switch.add_theme_stylebox_override("normal",button_bg)
	switch.add_theme_color_override("font_color",Color("fff2ce"))
	switch.custom_minimum_size.x=188
	switch.pressed.connect(toggle_camera)
	hud.add_child(switch)
	drone=Camera3D.new()
	drone.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	drone.fov=hero.camera.fov
	drone.near=.04
	add_child(drone)
	hero.camera.make_current()

func update_hint():
	switch.text="C   Voltar ao herÃ³i" if free_camera else "C   CÃ¢mera livre"
	var state="CÃ‚MERA LIVRE" if free_camera else ("VOO" if flying else "GRAVIDADE")
	hint.text=state+"    Â·    WASD  Mover     EspaÃ§o / Ctrl  Altura     Shift  Acelerar     "
	if not free_camera:hint.text+="G  Cair     "
	hint.text+="Alt  Cursor     H  Ocultar     F4  Retomar"

# A camada de exploraÃ§Ã£o nÃ£o participa do combate e nÃ£o Ã© consultada pela cÃ¢mera livre.
func prepare_walls():
	if not hero.circular_arena:return
	var scenery=get_node("../Scenery")
	var meshes=[]
	for part in ["arches","herons","mountains"]:
		meshes.append(scenery.get_node(part).get_child(0).mesh)
	if meshes==collider_key:return
	if walls:walls.free()
	collider_key=meshes
	walls=StaticBody3D.new()
	walls.collision_layer=WALL_LAYER
	walls.collision_mask=0
	get_parent().add_child(walls)
	for mesh in meshes:
		var shape=mesh.create_trimesh_shape()
		shape.backface_collision=true
		var collider=CollisionShape3D.new()
		collider.shape=shape
		walls.add_child(collider)

func start():
	if active or get_tree().paused or hero.body.hp<=0:return
	prepare_walls()
	var bar=hero.spells.bar
	saved={"hero":hero.transform,"rig":hero.camera_rig.transform,"camera":hero.camera.transform,
		"visible":hero.model.visible,"mask":hero.collision_mask,"offset":Vector2(hero.camera.h_offset,hero.camera.v_offset),
		"mouse":Input.mouse_mode,"mode":hero.physics_interpolation_mode,"time":Engine.time_scale,
		"bar":bar.visible,"bar_mode":bar.process_mode}
	active=true
	free_camera=false
	flying=false
	grounded=hero.is_on_floor()
	motion=Vector3.ZERO
	get_tree().paused=true
	Engine.time_scale=0.
	bar.process_mode=Node.PROCESS_MODE_DISABLED
	bar.hide()
	for tag in get_parent().find_children("*","Label3D",true,false):
		if tag.visible:
			hidden_labels.append(tag)
			tag.hide()
	hero.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	hero.collision_mask=saved.mask|WALL_LAYER
	hero.model.hide()
	hero.flight.hide()
	pose=Pose.new()
	hero.add_child(pose)
	pose.heading=hero.model.rotation.y
	pose.rotation.y=pose.heading
	hero.camera.h_offset=0.
	hero.camera.v_offset=0.
	arm_length=4.4
	hero.camera.position=Vector3(.55,0.,arm_length)
	hero.pending_mouse=Vector2.ZERO
	hero.pad.cancel_b()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	last_tick=Time.get_ticks_usec()
	update_hint()
	show()
	set_process(true)

func toggle_camera():
	if not active:return
	free_camera=not free_camera
	if free_camera:
		drone.global_transform=hero.camera.global_transform
		drone.make_current()
	else:hero.camera.make_current()
	update_hint()

func finish():
	if not active:return
	active=false
	free_camera=false
	hero.camera.make_current()
	set_process(false)
	hide()
	pose.queue_free()
	pose.hide()
	hero.model.visible=saved.visible
	hero.flight.show()
	hero.collision_mask=saved.mask
	hero.transform=saved.hero
	hero.camera_rig.transform=saved.rig
	hero.camera.transform=saved.camera
	hero.camera.h_offset=saved.offset.x
	hero.camera.v_offset=saved.offset.y
	hero.physics_interpolation_mode=saved.mode
	hero.reset_physics_interpolation()
	for tag in hidden_labels:
		if is_instance_valid(tag):tag.show()
	hidden_labels.clear()
	hero.spells.bar.visible=saved.bar
	hero.spells.bar.process_mode=saved.bar_mode
	Input.mouse_mode=saved.mouse
	Engine.time_scale=saved.time
	get_tree().paused=false
	saved.clear()

func _exit_tree():
	if active:
		Engine.time_scale=saved.time
		Input.mouse_mode=saved.mouse
		get_tree().paused=false

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F4 and not event.alt_pressed:
		if active:finish()
		else:start()
		get_viewport().set_input_as_handled()
		return
	if not active:return
	if event is InputEventMouse and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE:return
	get_viewport().set_input_as_handled()
	if event is InputEventMouseMotion:
		var movement=event.screen_relative
		if movement.is_zero_approx():movement=event.relative
		aim(movement*hero.sensitivity)
	elif event is InputEventMouseButton and event.pressed and not free_camera:
		var step=int(event.button_index==MOUSE_BUTTON_WHEEL_DOWN)-int(event.button_index==MOUSE_BUTTON_WHEEL_UP)
		arm_length=clampf(arm_length+step*.55,1.1,14.)
	elif event is InputEventKey and not event.echo:
		if event.keycode==KEY_ALT:
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if event.pressed else Input.MOUSE_MODE_CAPTURED
		if not event.pressed:return
		match event.keycode:
			KEY_H:visible=not visible
			KEY_C:toggle_camera()
			KEY_G:
				if not free_camera:
					flying=false
					update_hint()
			KEY_ESCAPE:finish()

func aim(delta:Vector2):
	var rig=drone if free_camera else hero.camera_rig
	rig.rotation.y=wrapf(rig.rotation.y-delta.x,-PI,PI)
	rig.rotation.x=clampf(rig.rotation.x-delta.y,-1.54,1.54)

func _process(_delta):
	var now=Time.get_ticks_usec()
	var dt=minf(.066,(now-last_tick)*.000001)
	last_tick=now
	if not get_window().has_focus() and DisplayServer.get_name()!="headless":return
	if Input.mouse_mode==Input.MOUSE_MODE_VISIBLE and DisplayServer.get_name()!="headless":return
	aim(Input.get_vector("look_left","look_right","look_up","look_down")*dt*2.)
	var axis=Input.get_vector("left","right","forward","back")
	var lift=Input.get_axis("flight_down","flight_up")
	advance(Vector3(axis.x,lift,axis.y),dt,Input.is_key_pressed(KEY_SHIFT))

# Subpassos limitados em tempo real, incluindo a fraÃ§Ã£o final de cada quadro. A Ã¡rvore e o relÃ³gio dos efeitos continuam congelados.
func advance(input:Vector3,dt:float,fast:bool):
	if free_camera:
		var direction=drone.global_basis*Vector3(input.x,0.,input.z)+Vector3.UP*input.y
		drone.global_position+=direction.limit_length(1.)*dt*(34. if fast else 9.)
		return
	var steps=maxi(1,ceili(dt/STEP))
	for i in steps:
		move_body(input,fast,dt/steps)
	pose.animate(dt,motion,grounded,flying,fast and not input.is_zero_approx())
	update_arm(dt)

func move_body(input:Vector3,fast:bool,step:float):
	if input.y>0. and not flying:
		flying=true
		grounded=false
		motion.y=maxf(.45,motion.y)
		update_hint()
	var flat=Vector3(input.x,0.,input.z).rotated(Vector3.UP,hero.camera_rig.rotation.y)
	if flying:
		var desired=hero.camera_rig.global_basis*Vector3(input.x,0.,input.z)+Vector3.UP*input.y
		motion=motion.move_toward(desired.limit_length(1.)*(22. if fast else 8.),step*31.)
	else:
		var target=flat*(hero.sprint_speed if fast else hero.walk_speed)
		motion.x=move_toward(motion.x,target.x,step*45.)
		motion.z=move_toward(motion.z,target.z,step*45.)
		motion.y=maxf(-32.,motion.y-16.*step)
	var remaining=motion*step
	grounded=false
	for i in 4:
		if remaining.length_squared()<1e-12:break
		var hit=hero.move_and_collide(remaining)
		if not hit:break
		var normal=hit.get_normal()
		if normal.y>.68 and motion.y<=0.:
			grounded=true
			if flying:
				flying=false
				update_hint()
		motion=motion.slide(normal)
		remaining=hit.get_remainder().slide(normal)
	# Em passos curtos a gravidade pode deslocar menos que a margem de colisão.
	if not grounded and not flying and motion.y<=0. and motion.y>-.5:
		var floor_hit=hero.move_and_collide(Vector3.DOWN*.004,true)
		if floor_hit and floor_hit.get_normal().y>.68:
			grounded=true
			motion.y=0.
	if hero.global_position.y< -48.:
		hero.transform=saved.hero
		motion=Vector3.ZERO
		flying=false
		update_hint()

func update_arm(dt):
	var rig=hero.camera_rig
	var offset=Vector3(.55,0.,arm_length)
	var ray=PhysicsRayQueryParameters3D.create(rig.global_position,rig.to_global(offset),1|WALL_LAYER,[hero.get_rid()])
	var result=hero.get_world_3d().direct_space_state.intersect_ray(ray)
	var distance=offset.length()
	if not result.is_empty():distance=maxf(.26,rig.global_position.distance_to(result.position)-.16)
	hero.camera.position=offset.normalized()*minf(distance,hero.camera.position.length()+dt*12.)
