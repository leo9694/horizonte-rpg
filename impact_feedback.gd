extends Node

const SHAKE=[.009,.018,.029]
const STOP=[0.,.032,.052]
const SLOW_SCALE=.055
const SHAKE_GAP=.09
const STOP_GAP=.28
var hero
var pending:=-1
var shake_gap:=0.
var stop_gap:=0.
var previous_scale:=1.
var stopping:=false

func _ready():
	hero=get_parent().hero

func register_hit(amount:int,lethal:bool):
	if hero.body.hp<=0 or amount<=0:return
	var tier=2 if lethal or amount>=60 else (1 if amount>=28 else 0)
	# Um ataque em área produz somente o impacto mais forte do quadro.
	if pending<0:call_deferred("flush_hits")
	pending=maxi(pending,tier)

func _process(delta):
	shake_gap=maxf(0.,shake_gap-delta)
	stop_gap=maxf(0.,stop_gap-delta)

func flush_hits():
	var tier=pending
	pending=-1
	if tier<0 or not is_inside_tree() or get_tree().paused or hero.body.hp<=0:return
	if shake_gap<=0.:
		hero.shake(SHAKE[tier])
		shake_gap=SHAKE_GAP
	if tier==0 or stopping or stop_gap>0. or Engine.time_scale<=0.:return
	previous_scale=Engine.time_scale
	stopping=true
	stop_gap=STOP_GAP
	# Tempo real, inclusive se o grimório for aberto durante a pausa de impacto.
	# O temporizador também recebe o delta do quadro em que é criado.
	var frame=minf(.033,get_process_delta_time()/previous_scale) if Engine.is_in_physics_frame() else 0.
	Engine.time_scale=previous_scale*SLOW_SCALE
	get_tree().create_timer(STOP[tier]+frame,true,false,true).timeout.connect(restore_speed)

func restore_speed():
	if stopping and is_equal_approx(Engine.time_scale,previous_scale*SLOW_SCALE):
		Engine.time_scale=previous_scale
	stopping=false

func _exit_tree():
	restore_speed()
