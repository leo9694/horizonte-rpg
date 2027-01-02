extends RefCounted

const LOCK_BUTTON=JOY_BUTTON_RIGHT_STICK
const HOLD=.17
const LABELS=["RB","LB","RT","LT","Y"]
var target
var stick_ready=true
var lock_down=false
var lock_pending=false
var flick=Vector2.ZERO
var sample=Vector2.ZERO
var b_time=-1.
var roll_axis=Vector2.ZERO
var roll_pending=false
var running=false

func bind(action,event):
	if not InputMap.has_action(action):InputMap.add_action(action,.22)
	event.device=-1
	if not InputMap.action_has_event(action,event):InputMap.action_add_event(action,event)

func setup():
	var buttons={"flight_up":JOY_BUTTON_A,"flight_toggle":JOY_BUTTON_X,"flight_down":JOY_BUTTON_LEFT_STICK,"target_lock":LOCK_BUTTON,"jump":JOY_BUTTON_A,"spell_1":JOY_BUTTON_RIGHT_SHOULDER,"spell_2":JOY_BUTTON_LEFT_SHOULDER,"spell_5":JOY_BUTTON_Y}
	for action in buttons:
		var e=InputEventJoypadButton.new()
		e.button_index=buttons[action]
		bind(action,e)
	var axes={"left":[JOY_AXIS_LEFT_X,-1],"right":[JOY_AXIS_LEFT_X,1],"forward":[JOY_AXIS_LEFT_Y,-1],"back":[JOY_AXIS_LEFT_Y,1],
		"look_left":[JOY_AXIS_RIGHT_X,-1],"look_right":[JOY_AXIS_RIGHT_X,1],"look_up":[JOY_AXIS_RIGHT_Y,-1],"look_down":[JOY_AXIS_RIGHT_Y,1],
		"spell_3":[JOY_AXIS_TRIGGER_RIGHT,1],"spell_4":[JOY_AXIS_TRIGGER_LEFT,1]}
	for action in axes:
		var e=InputEventJoypadMotion.new()
		e.axis=axes[action][0]
		e.axis_value=axes[action][1]
		bind(action,e)

func cancel_b():
	b_time=-1.
	roll_pending=false
	running=false
	roll_axis=Vector2.ZERO

func press_b(pressed):
	if pressed:
		cancel_b()
		b_time=0.
		roll_axis=Input.get_vector("left","right","forward","back")
	elif b_time>=0.:
		roll_pending=b_time<HOLD
		running=false
		b_time=-1.

func update_b(axis,delta):
	if b_time>=0.:
		b_time+=delta
		if not axis.is_zero_approx():roll_axis=axis
		running=b_time>=HOLD and not axis.is_zero_approx()
	if roll_pending:
		roll_pending=false
		return axis if not axis.is_zero_approx() else roll_axis
	return Vector2.ZERO

func has_target():
	return is_instance_valid(target) and target.is_inside_tree() and not target.is_queued_for_deletion() and target.body.hp>0

# Guarda toques que começam e terminam entre dois quadros.
func record_input(event):
	if event is InputEventJoypadButton and event.button_index==LOCK_BUTTON:
		if event.pressed and not lock_down:lock_pending=true
		lock_down=event.pressed
	elif event is InputEventJoypadMotion and has_target():
		if event.axis==JOY_AXIS_RIGHT_X:sample.x=event.axis_value
		elif event.axis==JOY_AXIS_RIGHT_Y:sample.y=event.axis_value
		else:return
		if sample.length()<.26:stick_ready=true
		elif stick_ready and sample.length()>=.48:
			flick=sample
			stick_ready=false
		elif not flick.is_zero_approx() and sample.length()>flick.length():
			flick=sample

func lock_step(hero):
	var down=Input.is_action_pressed("target_lock")
	for device in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(device,LOCK_BUTTON):down=true
	if lock_pending or (down and not lock_down):
		toggle(hero)
	lock_down=down
	lock_pending=false
	if not flick.is_zero_approx():
		switch_target(hero,flick)
		flick=Vector2.ZERO

func toggle(hero):
	if has_target():
		target=null
		flick=Vector2.ZERO
		return
	lock_nearest(hero)

func lock_nearest(hero):
	target=null
	flick=Vector2.ZERO
	sample=Input.get_vector("look_left","look_right","look_up","look_down",0.)
	stick_ready=sample.length()<.26
	var arena=hero.get_parent().get_node_or_null("Arena")
	if not arena or hero.body.hp<=0:return
	var best=INF
	for enemy in arena.enemies:
		if not is_instance_valid(enemy) or enemy.body.hp<=0:continue
		var d=hero.global_position.distance_squared_to(enemy.global_position)
		if d<best:
			target=enemy
			best=d

func switch_target(hero,stick):
	var arena=hero.get_parent().get_node_or_null("Arena")
	if not arena or not has_target():return
	# Projeta o deslocamento no chão relativo à câmera. Para cima procura mais ao fundo.
	var best=INF
	var next=target
	for enemy in arena.enemies:
		if not is_instance_valid(enemy) or enemy==target or enemy.body.hp<=0:continue
		var offset=(enemy.global_position-target.global_position).rotated(Vector3.UP,-hero.camera_rig.rotation.y)
		var v=Vector2(offset.x,offset.z)
		var alignment=stick.normalized().dot(v.normalized())
		if alignment<=.05:continue
		# Favorece o mais próximo no sentido do toque, inclusive nas diagonais.
		var score=v.length()/(alignment*alignment)
		if score<best:
			next=enemy
			best=score
	target=next

func camera_step(hero,delta):
	var stick=Input.get_vector("look_left","look_right","look_up","look_down",.15)
	var rig=hero.camera_rig
	if not has_target():
		target=null
		rig.rotation.y=wrapf(rig.rotation.y-stick.x*3.85*delta,-PI,PI)
		rig.rotation.x=hero.limit_pitch(rig.rotation.x-stick.y*2.65*delta)
		return
	var offset=target.body.global_position-rig.global_position
	var distance=Vector2(offset.x,offset.z).length()
	# Limita a correção de ombro e a inclinação quando os dois se aproximam.
	var framing=maxf(distance,1.45)
	var yaw=rig.rotation.y
	if distance>.05:
		yaw=atan2(-offset.x,-offset.z)+asin(hero.camera.position.x/framing)
	var pitch=atan2(offset.y,maxf(distance,2.2))-.055
	var weight=1.-exp(-21.*delta)
	rig.rotation.y=wrapf(lerp_angle(rig.rotation.y,yaw,weight),-PI,PI)
	rig.rotation.x=lerpf(rig.rotation.x,hero.limit_pitch(pitch),weight)
