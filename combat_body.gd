extends "res://element_state.gd"

signal damaged(amount:int)
signal defeated
var hp:=0
var max_hp:=0
var team:=""
var shield:=0.
var push:=Vector3.ZERO
var impact:=0.

func setup(actor:Node3D,group:String,life:int):
	team=group
	hp=life
	max_hp=life
	actor.add_child(self)
	position.y=1.1
	add_to_group(team)

func take_damage(amount):
	hurt(roundi(amount*(1.+exposure)))

func apply_status(spec:Dictionary,source:Vector3):
	if hp>0 and shield<=0:
		super(spec,source)

func hurt(amount:int):
	if hp<=0 or shield>0: return
	hp=maxi(0,hp-amount)
	impact=.25
	damaged.emit(amount)
	if hp==0:
		remove_from_group(team)
		defeated.emit()

func revive():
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
