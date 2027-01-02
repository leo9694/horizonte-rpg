extends "res://assets/flight_pose.gd"

const DRAIN:=20.
const CRUISE:=8.
const BOOST:=22.
var flying:=false
var boosting:=false
var exhausted:=false
var motion:=Vector3.ZERO
var modifier:=FlightModifier.new()

# Aplicar antes das magias e impactos no próprio esqueleto do combatente.
class FlightModifier extends SkeletonModifier3D:
	var flight
	func _process_modification():
		flight.apply_limbs()
		var sk=get_skeleton()
		var hip=flight.joints.pelvis
		var transform=sk.get_bone_global_pose(hip)
		transform.origin.y+=(.044*sin(flight.phase)+.045)*flight.weight
		transform.basis=Basis(Vector3.RIGHT,flight.lean)*transform.basis
		sk.set_bone_global_pose(hip,transform)

func setup(actor,sk:Skeleton3D):
	rig=sk
	actor.add_child(self)
	modifier.flight=self
	modifier.active=false
	rig.add_child(modifier)
	rig.move_child(modifier,0)

func stop():
	flying=false
	boosting=false
	motion=Vector3.ZERO
	trails.hide()

func reset():
	stop()
	exhausted=false
	modifier.active=false
	blend_pose=0.
	weight=0.
	lean=0.
	glide=0.
	glide_rate=0.

func steer(direction:Vector3,fast:bool,delta:float,actor):
	if not fast:exhausted=false
	elif actor.stamina<=0.:exhausted=true
	boosting=fast and not exhausted and actor.stamina>0. and not direction.is_zero_approx()
	var speed=BOOST if boosting else CRUISE
	motion=motion.move_toward(direction.limit_length(1.)*speed*actor.body.speed_factor,delta*31.)
	return motion+actor.body.push

func after_move(actor,delta:float,can_regen:=true):
	var actual:Vector3=actor.get_real_velocity()-actor.body.push
	if actual.length_squared()<=.01:boosting=false
	if boosting:
		actor.stamina=maxf(0.,actor.stamina-DRAIN*delta)
		if actor.stamina<=0.:
			exhausted=true
			boosting=false
	elif can_regen:
		actor.stamina=minf(actor.MAX_STAMINA,actor.stamina+actor.STAMINA_REGEN*delta)
	if not flying and blend_pose<=0.:return
	airborne=flying
	update_pose(delta,actual,boosting)
	modifier.active=weight>.001
