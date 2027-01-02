extends "res://element_state.gd"

signal damaged(amount:int)
signal struck(amount:int,direction:Vector3)
signal player_hit(amount:int)
signal direct_player_hit(amount:int,lethal:bool)
signal spell_impact(school:int,amount:int,point:Vector3)
signal defeated
signal evaded_attack(a:Vector3,b:Vector3,radius:float)
# Volume adicional para criaturas maiores que o alvo humano padrão.
var hit_radius=0.
var hit_half=0.
func distance_to_path(a:Vector3,b:Vector3)->float:
	var p=global_position
	if hit_half<=0.:
		return p.distance_to(a if a==b else Geometry3D.get_closest_point_to_segment(p,a,b))
	var h=Vector3.UP*hit_half
	if a==b:return a.distance_to(Geometry3D.get_closest_point_to_segment(a,p-h,p+h))-hit_radius
	var pair=Geometry3D.get_closest_points_between_segments(a,b,p-h,p+h)
	return pair[0].distance_to(pair[1])-hit_radius

var fatal_direction:=Vector3.ZERO
var hp:=0
var max_hp:=0
var team:=""
var shield:=0.
var evading:=false
var push:=Vector3.ZERO
var impact:=0.

func setup(actor:Node3D,group:String,life:int):
	team=group
	hp=life
	max_hp=life
	actor.add_child(self)
	position.y=1.1
	add_to_group(team)

# A trajetória do feixe prevalece. Em áreas, a força parte do centro do impacto.
func incoming(center:Vector3,caster:Vector3,trajectory:=Vector3.ZERO)->Vector3:
	var impulse=trajectory.slide(Vector3.UP)
	if impulse.length_squared()<.0001:
		impulse=(global_position-center).slide(Vector3.UP)
		if impulse.length_squared()<.04:
			impulse=(global_position-caster).slide(Vector3.UP)
	return impulse.normalized()

func take_damage(amount,from_player:=true,direction:=Vector3.ZERO,school:=-1):
	_apply_damage(roundi(amount*(1.+exposure)),from_player,direction,true,school)

func periodic_damage(state:Dictionary):
	_apply_damage(state.value,state.get("from_player",false),state.get("impact_direction",Vector3.ZERO),false)

func apply_status(spec:Dictionary,source:Vector3,from_player:=true,direction:=Vector3.ZERO):
	if hp>0 and shield<=0 and not evading:
		super(spec,source)
		if spec.intensity>=active[spec.element].value:
			active[spec.element].from_player=from_player
			active[spec.element].impact_direction=direction if not direction.is_zero_approx() else incoming(source,source)

func hurt(amount:int):
	_apply_damage(amount,false)

func _apply_damage(amount:int,from_player:bool,direction:=Vector3.ZERO,direct:=true,school:=-1):
	if hp<=0 or shield>0 or evading: return
	if active.has("vigor"):amount=roundi(amount*(1.-active.vigor.value*.01))
	hp=maxi(0,hp-amount)
	impact=.25
	damaged.emit(amount)
	if direct and amount>0 and hp>0:struck.emit(amount,direction)
	if from_player and team=="magic_targets" and amount>0:
		player_hit.emit(amount)
		if direct:direct_player_hit.emit(amount,hp==0)
		if direct and school>=0:spell_impact.emit(school,amount,global_position)
	if hp==0:
		fatal_direction=direction
		remove_from_group(team)
		defeated.emit()

func revive():
	fatal_direction=Vector3.ZERO
	evading=false
	clear_effects()
	hp=max_hp
	push=Vector3.ZERO
	shield=3.
	if not is_in_group(team): add_to_group(team)

func tick(delta:float):
	shield=maxf(0,shield-delta)
	impact=maxf(0,impact-delta)
	push=Vector3.ZERO
	if hp<=0:return
	advance_effects(delta)
	push=drift/delta
	drift=Vector3.ZERO
