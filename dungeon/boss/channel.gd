extends RefCounted
const DNA=preload("res://skill_dna.gd")
enum State {Idle, SelectingTarget, Aiming, Anticipation, Charging, Casting, FollowThrough, Recovery, Cooldown, Interrupted, Disabled}
var state=State.Idle
var spell:Dictionary
var cooldown=0.
var elapsed=0.
var duration=1.
var mark=Vector3.ZERO
var target
var shots=0
var last_origin=Vector3.ZERO
var warning
var release=false

func enter(next,time=1.):
	state=next
	elapsed=0.
	duration=time
	if next in [State.Interrupted,State.Disabled,State.FollowThrough,State.Idle]:
		if is_instance_valid(warning):warning.queue_free()
		warning=null
		release=false
		target=null

func progress():
	return smoothstep(0.,duration,elapsed)

func busy():
	return state>=State.SelectingTarget and state<=State.FollowThrough

func charge_time():
	return .6+DNA.PREP[spell.base]/spell.speed

func start(victim,offset=0.):
	if is_instance_valid(warning):warning.queue_free()
	release=false
	target=victim
	mark=victim.body.global_position
	enter(State.SelectingTarget,.08+offset)

func tick(dt,rate,ai):
	cooldown=maxf(0.,cooldown-dt)
	elapsed+=dt*rate if state>=State.SelectingTarget and state<=State.Casting else dt
	if busy() and state!=State.FollowThrough:
		if not is_instance_valid(target) or target.body.hp<=0:
			enter(State.Interrupted,.53)
			return
		if state<State.Charging or (state==State.Charging and duration-elapsed>.27):
			var p=target.body.global_position
			mark=ai.tactics.predict(ai.bot,self,p)
			mark.y=maxf(target.global_position.y+.12,mark.y)
		if is_instance_valid(warning):
			warning.global_position=Vector3(mark.x,target.global_position.y+.065,mark.z)
	if elapsed<duration or state in [State.Idle,State.Disabled]:return
	var carry=elapsed-duration
	match state:
		State.SelectingTarget:enter(State.Aiming,.21)
		State.Aiming:enter(State.Anticipation,.31)
		State.Anticipation:enter(State.Charging,charge_time())
		State.Charging:enter(State.Casting,.19)
		State.Casting:release=true
		State.FollowThrough:enter(State.Recovery,.49)
		State.Recovery,State.Interrupted:enter(State.Cooldown,cooldown)
		State.Cooldown:enter(State.Idle)
	if state in [State.Aiming,State.Anticipation,State.Charging,State.Casting] and not release:elapsed=carry
