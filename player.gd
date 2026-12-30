extends CharacterBody3D

@export var walk_speed := 1.95
@export var sprint_speed := 5.8
@export var jump_speed := 5.7
@export var sensitivity := 0.0025
@onready var model: Node3D = $XBot
@onready var camera_rig: Node3D = $Orbit
@onready var camera: Camera3D = $Orbit/Camera3D
@onready var player: AnimationPlayer = $XBot/AnimationPlayer
@onready var spells := $Spells
@onready var zoom := camera.position.z
var wants_mouse := true
var sprinting := false
var jump_buffer := 0.0
const DASH_CD:=2.5
const ROLL_TIME:=.52
const LEAP_TIME:=.60
const DOUBLE_TAP:=.26
var dash_cd:=0.
var dash_left:=0.
var dash_dir:=Vector3.ZERO
var leaping:=false
var dash_side:=1.

# Apenas a locomoção mantém inércia. O efeito já fornece o impulso deste passo.
var locomotion:=Vector3.ZERO

var body=preload("res://combat_body.gd").new()
var respawn_in:=0.
var safe_time:=0.
func _ready():
	collision_mask=3
	body.setup(self,"hero_hitbox",450)
	body.defeated.connect(_die)
	body.damaged.connect(_on_damage)
	player.add_animation_library("move", preload("res://assets/movement.res"))
	player.play("move/Idle")
	get_window().focus_entered.connect(_capture)
	get_window().focus_exited.connect(_release_mouse)
	_capture()

func _capture():
	if wants_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _release_mouse():
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

# Recebe movimento antes dos Controls, inclusive quando o cursor está sobre a barra.
func _input(event):
	if body.hp<=0:return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_TAB:
		if spells.bar.opened: spells.bar.close_book()
		else: spells.bar.show_book(spells.codes.back(),0)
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
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var movement: Vector2 = event.screen_relative
		if movement.is_zero_approx():
			movement = event.relative
		camera_rig.rotation.y = wrapf(camera_rig.rotation.y-movement.x*sensitivity,-PI,PI)
		camera_rig.rotation.x = clampf(camera_rig.rotation.x-movement.y*sensitivity,-1.2,0.55)

@export var camera_shake := true
var shake_amount := 0.0
func shake(amount:float):
	if camera_shake: shake_amount = maxf(amount,shake_amount)

func _process(delta):
	shake_amount = maxf(0.,shake_amount-delta*.26)
	camera.h_offset = shake_amount*sin(Time.get_ticks_msec()*.095)
	camera.v_offset = shake_amount*cos(Time.get_ticks_msec()*.132)
	camera.position.z = lerpf(camera.position.z,zoom,1-exp(-15*delta))
	# Mantém a câmera acima do solo ao olhar para cima.
	camera.position.y = maxf(0.0,(0.24-camera_rig.global_position.y+camera.position.z*sin(camera_rig.rotation.x))/cos(camera_rig.rotation.x))

func _on_damage(_amount):
	safe_time=0.
	shake(.025)

func _dash_input(axis:Vector2,direction:Vector3):
	if spells.bar.opened or body.speed_factor<=0 or not Input.is_action_just_pressed("dash"):return
	if dash_left>0. and not leaping and ROLL_TIME-dash_left<=DOUBLE_TAP:
		if axis.x!=0.: dash_side=signf(axis.x)
		dash_dir=camera_rig.basis.x*dash_side
		dash_left=LEAP_TIME
		leaping=true
		velocity.y=8.*LEAP_TIME
	elif dash_cd<=0. and is_on_floor():
		dash_side=signf(axis.x) if axis.x!=0. else 1.
		dash_dir=direction.normalized() if not direction.is_zero_approx() else Vector3.FORWARD.rotated(Vector3.UP,camera_rig.rotation.y)
		dash_left=ROLL_TIME
		leaping=false
		dash_cd=DASH_CD
		jump_buffer=0.
		spells.interrupt()
	else:return
	model.rotation.y=atan2(dash_dir.x,dash_dir.z)
	preload("res://vfx/visuals.gd").motes(get_parent(),position+Vector3.UP*.22,Color("74e4ff"),1,22,1.6,.28)

func _die():
	dash_cd=0.
	dash_left=0.
	jump_buffer=0.
	locomotion=Vector3.ZERO
	var arena=get_parent().get_node_or_null("Arena")
	if arena: arena.player_defeated()

func _physics_process(delta):
	body.tick(delta)
	if body.hp<=0:return
	safe_time+=delta
	if safe_time>8. and body.hp<body.max_hp and body.active.is_empty():
		body.hp=mini(body.max_hp,body.hp+12)
		safe_time=7.54
	var axis := Input.get_vector("left","right","forward","back")
	var direction := Vector3(axis.x,0,axis.y).rotated(Vector3.UP,camera_rig.rotation.y)
	if spells.bar.opened: direction=Vector3.ZERO
	if Input.is_action_just_pressed("sprint") and not spells.bar.opened:
		sprinting = not sprinting
	dash_cd=maxf(0.,dash_cd-delta)
	dash_left=maxf(0.,dash_left-delta)
	if body.speed_factor<=0.: dash_left=0.
	_dash_input(axis,direction)
	var speed := sprint_speed if sprinting else walk_speed
	speed*=body.speed_factor
	locomotion=locomotion.move_toward(direction*speed,delta*(32.0 if is_on_floor() else 15.0))
	if body.speed_factor==0: locomotion=Vector3.ZERO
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
	if spells.casting:
		direction = Vector3.FORWARD.rotated(Vector3.UP,camera_rig.rotation.y)
	if not direction.is_zero_approx():
		model.rotation.y = lerp_angle(model.rotation.y,atan2(direction.x,direction.z),1-exp(-21*delta))
	jump_buffer = 0.13 if dash_left<=0. and not spells.bar.opened and Input.is_action_just_pressed("jump") else maxf(0,jump_buffer-delta)
	if is_on_floor() and jump_buffer>0 and body.speed_factor>0:
		velocity.y = jump_speed
		jump_buffer = 0
	else:
		velocity.y -= 16.0*delta
	move_and_slide()
	position.x = clampf(position.x,-96,96)
	position.z = clampf(position.z,-96,96)
	var clip := "Idle"
	if dash_left>0.:
		clip="Jump" if leaping else "Roll"
	elif not is_on_floor():
		clip = "Jump"
	elif locomotion.length()>2.5:
		clip = "Sprint"
	elif locomotion.length()>0.05:
		clip = "Walk"
	if player.current_animation != "move/"+clip:
		player.play("move/"+clip,.065 if dash_left>0. else .12)
	if clip=="Roll":
		player.speed_scale=player.current_animation_length/ROLL_TIME
		return
	player.speed_scale = (1.18 if clip=="Walk" else 1.0) * body.speed_factor





