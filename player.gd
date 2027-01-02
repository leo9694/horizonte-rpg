extends CharacterBody3D

@export var walk_speed := 4.35
@export var sprint_speed := 7.8
@export var jump_speed := 5.7
@export var sensitivity := 0.0025
@onready var model: Node3D = $XBot
@onready var mannequin:MeshInstance3D = $XBot/Armature/Skeleton3D/Mannequin
@onready var camera_rig: Node3D = $Orbit
@onready var camera: Camera3D = $Orbit/Camera3D
@onready var player: AnimationPlayer = $XBot/AnimationPlayer
@onready var spells := $Spells
@onready var zoom := camera.position.z
var wants_mouse := true
var pad=preload("res://gamepad.gd").new()
var roll_pose=preload("res://lock_roll.gd").new()
var locked_roll:=false
var hit_pose=preload("res://hit_pose.gd").new()
var steps=preload("res://lock_steps.gd").new()
@onready var movement_audio=preload("res://movement_audio.gd").new()
var sprinting := false
var jump_buffer := 0.0
var running_jump:=false
var running_roll:=false
var backward_roll:=false
var landing_left:=0.
var air_time:=0.
static var AIR_CLIPS:AnimationLibrary=preload("res://assets/animations.gd").air
const LOCK_STOP_DISTANCE:=1.05
const LOCK_ORBIT_RATE:=2.8
const MAX_STAMINA:=100.
const ROLL_COST:=20.
const STAMINA_REGEN:=30.
const ROLL_BUFFER:=.18
const ROLL_TIME:=.42
const PERFECT_WINDOW:=.12
var roll_origin:=Vector3.ZERO
var perfect_this_roll:=false
const ROLL_INVULNERABLE_TIME:=.25
const LEAP_TIME:=.60
const DOUBLE_TAP:=.26
var stamina:=MAX_STAMINA
var flight=preload("res://combat_flight.gd").new()
var buffered_roll:=Vector3.ZERO
var buffered_axis:=Vector2.ZERO
var dash_left:=0.
var dash_dir:=Vector3.ZERO
var leaping:=false
var dash_side:=1.

# Apenas a locomoção mantém inércia. O efeito já fornece o impulso deste passo.
var locomotion:=Vector3.ZERO

var body=preload("res://combat_body.gd").new()
var respawn_in:=0.
var previous_pitch:=0.
var safe_time:=0.
func _ready():
	if get_parent().get_meta("dungeon",false):
		zoom=DUNGEON_ZOOM
		camera.position=Vector3(.55,0.,zoom)
		camera_rig.position.y=1.39
	RenderingServer.frame_pre_draw.connect(_publish_focus)
	add_child(movement_audio)
	var suit=StandardMaterial3D.new()
	suit.albedo_color=Color("2876ae")
	suit.metallic=.32
	suit.roughness=.38
	mannequin.material_override=suit
	pad.setup()
	flight.setup(self,spells.skeleton)
	spells.skeleton.add_child(steps)
	spells.skeleton.move_child(steps,0)
	spells.skeleton.add_child(hit_pose)
	body.struck.connect(hit_pose.react.bind(model))
	Input.joy_connection_changed.connect(_joy_changed)
	get_window().focus_exited.connect(pad.cancel_b)
	collision_mask=3
	body.setup(self,"hero_hitbox",450)
	body.defeated.connect(_die)
	body.evaded_attack.connect(_check_perfect_roll)
	body.damaged.connect(_on_damage)
	var movement=steps.movement(preload("res://assets/animations.gd").movement)
	for key in AIR_CLIPS.get_animation_list():
		if movement.has_animation(key):movement.remove_animation(key)
		movement.add_animation(key,AIR_CLIPS.get_animation(key))
	player.add_animation_library("move",movement)
	spells.skeleton.add_child(roll_pose)
	roll_pose.setup()
	player.play("move/Idle")
	preload("res://death_animation.gd").install(player,spells.skeleton)
	get_window().focus_entered.connect(_capture)
	get_window().focus_exited.connect(_release_mouse)
	_capture()

func _joy_changed(_id,connected):
	if not connected:pad.cancel_b()

func _capture():
	if wants_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _release_mouse():
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

# Recebe movimento antes dos Controls, inclusive quando o cursor está sobre a barra.
func _input(event):
	if body.hp<=0:return
	if not is_physics_processing() and event is InputEventJoypadButton:return
	if not spells.bar.opened:pad.record_input(event)
	if event is InputEventJoypadButton:
		if not spells.bar.opened:
			if event.button_index==JOY_BUTTON_B:pad.press_b(event.pressed)
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_TAB:
		if spells.bar.opened: spells.bar.close_book()
		else: spells.bar.show_book(-1,0)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not wants_mouse:
		if spells.bar.click(event.position):
			get_viewport().set_input_as_handled()
			return
	if spells.bar.opened:
		if event.is_action_pressed("ui_cancel"): spells.bar.close_book()
		return
	if event.is_action_pressed("ui_cancel"):
		wants_mouse = false
		_release_mouse()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			wants_mouse = true
			_capture()
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom + (-0.5 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.5), 2.4, 8.0)
	elif event is InputEventMouseMotion and not pad.has_target() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var movement: Vector2 = event.screen_relative
		if movement.is_zero_approx():
			movement = event.relative
		pending_mouse += movement

@onready var circular_arena:bool=get_parent().get_meta("herons",false)
var pending_mouse := Vector2.ZERO
@export var camera_shake := true
var shake_amount := 0.0
func shake(amount:float):
	if camera_shake: shake_amount = maxf(amount,shake_amount)

# Atualize a câmera no mesmo passo que o corpo interpolado.
func limit_pitch(pitch:float)->float:
	return clampf(pitch,-1.54,1.54) if flight.flying else clampf(pitch,-1.2,.55)

func _update_camera(delta):
	if not pending_mouse.is_zero_approx():
		if not pad.has_target() and not spells.bar.opened:
			camera_rig.rotation.y = wrapf(camera_rig.rotation.y-pending_mouse.x*sensitivity,-PI,PI)
			var pitch=camera_rig.rotation.x-pending_mouse.y*sensitivity
			camera_rig.rotation.x=limit_pitch(pitch)
		pending_mouse=Vector2.ZERO
	if body.hp>0 and not spells.bar.opened:pad.camera_step(self,delta)
	elif body.hp<=0:camera_rig.rotation.x=lerpf(camera_rig.rotation.x,-.24,1.-exp(-5.*delta))
	shake_amount = maxf(0.,shake_amount-delta*.26)
	camera.h_offset = shake_amount*sin(Time.get_ticks_msec()*.095)
	camera.v_offset = shake_amount*cos(Time.get_ticks_msec()*.132)

var dungeon_blocked:=0.
const DUNGEON_ZOOM=4.0
const CLOSE_LIMIT=3.0

func _publish_focus():
	if not is_inside_tree():return
	var center=global_position+Vector3.UP*1.05
	var focus=Vector4(center.x,center.y,center.z,1.) if camera.current else Vector4.ZERO
	RenderingServer.global_shader_parameter_set("hero_focus",focus)
	RenderingServer.global_shader_parameter_set("dungeon_blocked",dungeon_blocked if camera.current else 0.)

	var locked=Vector4.ZERO
	if camera.current and pad.has_target():
		var point=pad.target.body.global_position
		locked=Vector4(point.x,point.y,point.z,1.)
	RenderingServer.global_shader_parameter_set("lock_focus",locked)

func _exit_tree():
	RenderingServer.frame_pre_draw.disconnect(_publish_focus)
	RenderingServer.global_shader_parameter_set("hero_focus",Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("dungeon_blocked",0.)
	RenderingServer.global_shader_parameter_set("lock_focus",Vector4.ZERO)

const CAMERA_MASK = 1
const CAMERA_RADIUS = .26
var camera_probe := PhysicsShapeQueryParameters3D.new()

var encounter_zoom=0.
func _follow_camera(delta):
	var in_dungeon=get_parent().get_meta("dungeon",false)
	var depth=zoom if body.hp>0 or in_dungeon else maxf(zoom,5.8)
	depth+=encounter_zoom
	var offset=Vector3(.55 if in_dungeon else .61,0.,depth)
	var ground=global_position.y if get_parent().get_meta("dungeon",false) else 0.
	if not flight.flying:
		offset.y=maxf(0.,(.28+ground-camera_rig.global_position.y+depth*sin(camera_rig.rotation.x))/cos(camera_rig.rotation.x))
	resolve_camera(offset,delta)
	# Evita ver o interior da cabeça quando o personagem encosta na parede.
	mannequin.visible=camera.position.length()>(.52 if mannequin.visible else .70)

func resolve_camera(offset:Vector3,delta:float):
	# Nos cenários procedurais, o material dissolve apenas o trecho à frente do herói.
	if circular_arena:
		camera.position=camera.position.move_toward(offset,delta*10.)
		return
	if camera_probe.shape==null:
		var sphere=SphereShape3D.new()
		sphere.radius=CAMERA_RADIUS
		camera_probe.shape=sphere
		camera_probe.collision_mask=CAMERA_MASK
		camera_probe.exclude=[get_rid()]
	var origin=camera_rig.global_position
	var motion=camera_rig.global_basis*offset
	var dungeon=get_parent().get_meta("dungeon",false)
	var distance=motion.length()
	var space=get_world_3d().direct_space_state
	camera_probe.transform=Transform3D(Basis.IDENTITY,origin)
	camera_probe.motion=motion
	var sweep=space.cast_motion(camera_probe)
	if not sweep.is_empty():distance=minf(distance,sweep[0]*motion.length())
	# A varredura ignora objetos que já encostam na esfera inicial.
	var ray=PhysicsRayQueryParameters3D.create(origin,origin+motion,CAMERA_MASK,[get_rid()])
	var hit=space.intersect_ray(ray)
	if hit:distance=minf(distance,maxf(.02,origin.distance_to(hit.position)-CAMERA_RADIUS))
	if dungeon:
		# Haste curta com retorno amortecido. Só recorta se o obstáculo
		# estiver dentro da distância mínima ou durante a aproximação.
		var previous=camera.position.length()
		var goal=minf(motion.length(),maxf(CLOSE_LIMIT,distance))
		if encounter_zoom>0.:goal=minf(goal,distance)
		var rate=19. if goal<previous else 6.5
		var arm=lerpf(previous,goal,1.-exp(-rate*delta))
		if absf(arm-goal)<.008:arm=goal
		if encounter_zoom>0.:arm=minf(arm,distance)
		camera.position=offset.normalized()*arm
		dungeon_blocked=1. if arm>distance+.05 else 0.
		return
	# Recolhe imediatamente e recupera a distância gradualmente.
	var previous=camera.position.length()
	camera.position=offset.normalized()*minf(distance,previous+delta*10.)
	if previous-distance>.3:camera.reset_physics_interpolation()

func _on_damage(_amount):
	safe_time=0.
	shake(.025)

func _move_direction(axis:Vector2)->Vector3:
	if pad.has_target():
		var toward:Vector3=pad.target.global_position-global_position
		toward.y=0.
		if toward.length_squared()>.001:
			toward=toward.normalized()
			return toward.cross(Vector3.UP)*axis.x-toward*axis.y
	return Vector3(axis.x,0,axis.y).rotated(Vector3.UP,camera_rig.rotation.y)

func _orbit_velocity(motion:Vector3,delta:float)->Vector3:
	var offset:Vector3=pad.target.global_position-global_position
	offset.y=0.
	var radius=offset.length()
	if radius<.05:return motion
	var forward=offset/radius
	var right=forward.cross(Vector3.UP)
	var approach=minf(motion.dot(forward),maxf(0.,radius-LOCK_STOP_DISTANCE)*14.)
	var lateral=clampf(motion.dot(right),-radius*LOCK_ORBIT_RATE,radius*LOCK_ORBIT_RATE)
	# Avança sobre o arco, evitando o afastamento que um passo tangente gera.
	var next_radius=radius-approach*delta
	var angle=lateral*delta/radius
	return (forward*(radius-next_radius*cos(angle))+right*next_radius*sin(angle))/delta

func _dash_input(axis:Vector2,direction:Vector3,roll:=false):
	if spells.bar.opened or body.speed_factor<=0:
		buffered_roll=Vector3.ZERO
		return
	var pressed=roll or Input.is_action_just_pressed("dash")
	if not pressed and (buffered_roll.is_zero_approx() or dash_left>0.):return
	if pressed and not roll and dash_left>0. and not leaping and ROLL_TIME-dash_left<=DOUBLE_TAP:
		if axis.x!=0.: dash_side=signf(axis.x)
		dash_dir=camera_rig.basis.x*dash_side
		dash_left=LEAP_TIME
		leaping=true
		running_jump=true
		velocity.y=8.*LEAP_TIME
		movement_audio.action("pulo")
		buffered_roll=Vector3.ZERO
	else:
		if pressed:
			if dash_left>ROLL_BUFFER:return
			buffered_axis=axis if pad.has_target() else Vector2.ZERO
			buffered_roll=direction.normalized() if not direction.is_zero_approx() else _move_direction(Vector2.UP)
		if dash_left>0.:return
		var requested=buffered_roll
		if pad.has_target() and not buffered_axis.is_zero_approx():
			requested=_move_direction(buffered_axis).normalized()
		buffered_roll=Vector3.ZERO
		if not is_on_floor() or stamina<ROLL_COST:return
		dash_dir=requested
		var side=dash_dir.dot(camera_rig.basis.x)
		dash_side=signf(side) if absf(side)>.01 else 1.
		backward_roll=pad.has_target() and requested.dot(_move_direction(Vector2.UP))<-.55
		running_roll=locomotion.length()>5.2 and requested.dot(locomotion.normalized())>.7
		dash_left=ROLL_TIME
		leaping=false
		roll_origin=body.global_position
		perfect_this_roll=false
		stamina-=ROLL_COST
		movement_audio.action("rolamento")
		jump_buffer=0.
		spells.interrupt()
		# Uma sequência pode começar e terminar no mesmo clipe, sem passar por Idle.
		if player.current_animation in ["move/Roll","move/RollRun","move/RollBack"]:
			player.stop(true)
	locked_roll=pad.has_target() and not leaping
	if not locked_roll:model.rotation.y=atan2(dash_dir.x,dash_dir.z)
	preload("res://vfx/visuals.gd").motes(get_parent(),position+Vector3.UP*.22,Color("74e4ff"),1,22,1.6,.28)

func _check_perfect_roll(a:Vector3,b:Vector3,radius:float):
	if perfect_this_roll or leaping or ROLL_TIME-dash_left>=PERFECT_WINDOW:return
	# Conta também o golpe que teria acertado se o jogador não tivesse rolado.
	for point in [roll_origin,body.global_position]:
		var nearest:=a if a==b else Geometry3D.get_closest_point_to_segment(point,a,b)
		if point.distance_squared_to(nearest)>radius*radius:continue
		perfect_this_roll=true
		stamina=minf(MAX_STAMINA,stamina+ROLL_COST)
		spells.instant_ready=true
		var fx=preload("res://vfx/visuals.gd")
		var gold=Color("ffda78")
		var ring=fx.glyph(get_parent(),fx.RING,position+Vector3.UP*.08,1.2,gold,true,2.,.06)
		fx.fade(ring,.42,3.6)
		fx.motes(self,Vector3.UP*.8,gold,1,46,1.9,.52)
		return

func can_pick_up(point:Vector3)->bool:
	if body.hp<=0 or spells.bar.opened or spells.bar.paused_menu:return false
	var offset=point-global_position
	return absf(offset.y)<1.8 and Vector2(offset.x,offset.z).length_squared()<=1.2*1.2

func _die():
	flight.reset()
	movement_audio.silence()
	air_time=0.
	landing_left=0.
	hit_pose.active=false
	spells.instant_ready=false
	roll_pose.active=false
	locked_roll=false
	steps.active=false
	spells.pose.lock_point=Vector3.INF
	previous_pitch=camera_rig.rotation.x
	spells.interrupt()
	collision_layer=0
	collision_mask=0
	velocity=Vector3.ZERO
	if not get_parent().get_meta("dungeon",false):position.y=0.
	preload("res://death_animation.gd").play(player,model,body.fatal_direction)
	pad.target=null
	pad.cancel_b()
	stamina=MAX_STAMINA
	buffered_roll=Vector3.ZERO
	dash_left=0.
	jump_buffer=0.
	locomotion=Vector3.ZERO
	var arena=get_parent().get_node_or_null("Arena")
	if arena: arena.player_defeated()

func _physics_process(delta):
	# Ao sair da exploração (F4), o primeiro passo ainda pode vir com tempo zero.
	if delta<=0.:return
	_update_camera(delta)
	body.tick(delta)
	if body.hp<=0:
		_follow_camera(delta)
		return
	if not spells.bar.opened:pad.lock_step(self)
	safe_time+=delta
	if safe_time>8. and body.hp<body.max_hp and body.active.is_empty():
		body.hp=mini(body.max_hp,body.hp+12)
		safe_time=7.54
	var axis := Input.get_vector("left","right","forward","back",.15)
	# Mantém a caminhada perto do centro, com resposta plena antes do limite físico.
	axis=(axis/.92).limit_length(1.)
	var direction := _move_direction(axis)
	if spells.bar.opened: direction=Vector3.ZERO
	var ready_for_input=spells.bar.gameplay_ready()
	if flight.flying and body.speed_factor<=0.:flight.stop()
	var toggle=Input.is_action_just_pressed("flight_toggle")
	if ready_for_input and dash_left<=0. and body.speed_factor>0.:
		if flight.flying and (toggle or Input.is_action_just_pressed("flight_drop")):
			flight.stop()
			velocity.y=minf(0.,velocity.y)
		elif not flight.flying and (toggle or Input.is_action_just_pressed("flight_takeoff")):
			if is_on_floor():movement_audio.action("pulo")
			flight.flying=true
			flight.motion=locomotion+Vector3.UP*(8. if is_on_floor() else 0.)
			jump_buffer=0.
			buffered_roll=Vector3.ZERO
			landing_left=0.
	if not flight.flying and Input.is_action_just_pressed("sprint") and not spells.bar.opened:
		sprinting = not sprinting
	dash_left=maxf(0.,dash_left-delta)
	if body.speed_factor<=0.: dash_left=0.
	if dash_left<=0.:locked_roll=false
	# Só um toque confirmado cancela o ataque. Segurar B continua sendo corrida.
	var cancel_tap=pad.roll_pending and spells.casting
	var tap=pad.update_b(axis,delta)
	if cancel_tap and tap.is_zero_approx():tap=Vector2.DOWN
	if flight.flying:buffered_roll=Vector3.ZERO
	elif not tap.is_zero_approx():
		_dash_input(tap,_move_direction(tap),true)
	else:_dash_input(axis,direction)
	# O tempo restante da própria esquiva delimita a proteção, inclusive em sequência.
	body.evading=not leaping and dash_left>ROLL_TIME-ROLL_INVULNERABLE_TIME+.000001
	var walking_locked=pad.has_target() and dash_left<=0.
	if flight.flying:
		var lift=Input.get_axis("flight_down","flight_up")
		var course=camera_rig.global_basis*Vector3(axis.x,0.,axis.y)
		var steer=course+Vector3.UP*lift if ready_for_input else Vector3.ZERO
		velocity=flight.steer(steer,ready_for_input and (Input.is_action_pressed("sprint") or pad.b_time>=pad.HOLD),delta,self)
		locomotion=flight.motion.slide(Vector3.UP).limit_length(sprint_speed)
		jump_buffer=0.
		direction=flight.motion.slide(Vector3.UP)
	else:
		direction=_ground_motion(direction,walking_locked,delta)
	var before=global_position
	var fall_speed=-velocity.y
	move_and_slide()
	if flight.flying and is_on_floor() and flight.motion.y<=0.:flight.stop()
	flight.after_move(self,delta,dash_left<=0.)
	# O pouso acompanha o contato real com o solo e nunca bloqueia uma nova ação.
	landing_left=maxf(0.,landing_left-delta)
	if not is_on_floor():
		air_time+=delta
		landing_left=0.
	else:
		if air_time>.1:
			landing_left=.14 if running_jump else .18
			movement_audio.action("pouso",clampf((fall_speed-jump_speed)*1.5,-7.,2.))
		air_time=0.
	if dash_left>0.:landing_left=0.
	if circular_arena:position=get_parent().get_node("Arena").confine(position)
	elif not get_parent().get_meta("dungeon",false):
		position.x = clampf(position.x,-96,96)
		position.z = clampf(position.z,-96,96)
	_follow_camera(delta)
	if walking_locked or (locked_roll and pad.has_target()):
		direction=pad.target.global_position-global_position
		direction.y=0.
	elif locked_roll:
		direction=Vector3.ZERO
	elif spells.casting:
		direction=spells.aim_mark-global_position
		direction.y=0.
	if direction.length_squared()>.0001:
		model.rotation.y=lerp_angle(model.rotation.y,atan2(direction.x,direction.z),1.-exp(-35.*delta))
	hit_pose.update_hit(delta,dash_left>0.,spells.casting,pad.has_target() or spells.casting)
	roll_pose.active=locked_roll
	if locked_roll:
		roll_pose.progress=1.-dash_left/ROLL_TIME
		roll_pose.direction=(-dash_dir if backward_roll else dash_dir).rotated(Vector3.UP,-model.rotation.y)
	var clip := "Idle"
	var stride_velocity=locomotion
	if walking_locked and is_on_floor():
		# O contato com uma parede ou outro mago pode bloquear parte do passo.
		stride_velocity=((global_position-before)/delta-body.push).slide(Vector3.UP).limit_length(locomotion.length())
	var pace=stride_velocity.length()/maxf(.01,body.speed_factor)
	if flight.flying:clip="Idle"
	elif dash_left>0.:
		if leaping:clip="JumpRun"
		elif backward_roll:clip="RollBack"
		else:clip="RollRun" if running_roll else "Roll"
	elif not is_on_floor():
		clip="JumpRun" if running_jump else "Jump"
	elif landing_left>0.:
		clip="LandRun" if running_jump else "Land"
	elif pace>.05:
		var jogging=player.current_animation in ["Jog_Fwd","move/Jog_Fwd"]
		if pace>5.2:clip="Sprint"
		elif pace>(1.95 if jogging else 2.35):clip="Jog_Fwd"
		else:clip="Walk"
	spells.pose.lock_point=pad.target.body.global_position if pad.has_target() and dash_left<=0. else Vector3.INF
	steps.update_stride(stride_velocity.rotated(Vector3.UP,-model.rotation.y),walking_locked and is_on_floor() and landing_left<=0.,delta)
	var animation="move/"+clip
	if clip=="Jog_Fwd" and not player.has_animation(animation):
		animation="Jog_Fwd" if player.has_animation("Jog_Fwd") else "move/Sprint"
	if player.current_animation!=animation:
		player.play(animation,.035 if AIR_CLIPS.has_animation(clip) else .075)
	var traveled=(global_position-before).slide(Vector3.UP).length()/maxf(delta,.00001)
	movement_audio.stride(delta,clip,player,walking_locked,steps.phase,minf(traveled,stride_velocity.length()))
	if clip in ["Jump","JumpRun","Land","LandRun"]:
		player.speed_scale=.71/LEAP_TIME if leaping and dash_left>0. else 1.
		return
	if clip in ["Roll","RollRun","RollBack"]:
		player.speed_scale=player.current_animation_length/ROLL_TIME
		return
	var cadence=1.
	match clip:
		"Walk":cadence=clampf(pace/1.65,.55,1.35)
		"Jog_Fwd":cadence=clampf(pace/3.85,.76,1.28)
		"Sprint":cadence=clampf(pace/6.7,.88,1.3)
	player.speed_scale=cadence*body.speed_factor

func _ground_motion(direction:Vector3,walking_locked:bool,delta:float)->Vector3:
	var speed := sprint_speed if sprinting or pad.running else walk_speed
	speed*=body.speed_factor
	var desired=direction*speed
	var accel=88.0
	if desired.is_zero_approx():accel=132.0
	elif desired.dot(locomotion)<0.:accel=155.0
	if not is_on_floor():accel*=.52
	locomotion=locomotion.move_toward(desired,delta*accel)
	if body.speed_factor==0: locomotion=Vector3.ZERO
	if walking_locked:
		locomotion=_orbit_velocity(locomotion,delta)
	var planar:Vector3=locomotion+body.push
	if dash_left>0.:
		var duration:=LEAP_TIME if leaping else ROLL_TIME
		# Integra a curva de desaceleração sem guardar velocidade residual.
		var a:=dash_left/duration
		var b:=maxf(0.,dash_left-delta)/duration
		var distance:=(4.2 if leaping else 4.6)*(a-b)*(.55+.45*(a+b))
		planar=dash_dir*distance*body.speed_factor/delta+body.push
		direction=dash_dir
	velocity.x = planar.x
	velocity.z = planar.z
	jump_buffer = 0.13 if dash_left<=0. and spells.bar.gameplay_ready() and Input.is_action_just_pressed("jump") else maxf(0,jump_buffer-delta)
	if is_on_floor() and jump_buffer>0 and body.speed_factor>0:
		running_jump=locomotion.length()>1.8 or desired.length()>2.
		velocity.y = jump_speed
		movement_audio.action("pulo")
		jump_buffer = 0
	else:
		velocity.y -= 16.0*delta
	return direction
