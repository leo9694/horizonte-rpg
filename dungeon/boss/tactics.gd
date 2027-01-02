extends RefCounted
const U=Vector3.UP
var direction=Vector3.ZERO
var observed=Vector3.ZERO
var rethink=0.
var flank=1.
var dodge=0.
var cooldown=0.
var last_cast=-1
var decision=""

var was_evading=false
var opening=0.
var reversal=0.
var dodge_axis=Vector3.ZERO

func observe(hero,dt):
	var current=hero.velocity.limit_length(16.)
	reversal=maxf(0.,reversal-dt)
	opening=maxf(0.,opening-dt)
	if observed.slide(U).dot(current.slide(U))< -6.:
		reversal=.35
		rethink=0.
	if was_evading and not hero.body.evading:
		opening=.64
		rethink=0.
		observed=current
	was_evading=hero.body.evading
	observed=observed.lerp(current,1.-exp(-dt*(22. if reversal>0. else 10.)))
	dodge=maxf(0.,dodge-dt)
	cooldown=maxf(0.,cooldown-dt)
	rethink-=dt

# Corrige o tempo de voo com a distância prevista e limita a mira à arena.
func predict(bot,arm,p):
	var lead=.115
	if arm.spell.base!=2:
		var speed=arm.spell.velocity*arm.DNA.PROJECTILE_SCALE
		for i in 3:
			lead=minf(1.45,.115+arm.emitter.global_position.distance_to(p+observed*lead)/speed)
		if reversal>0.:lead*=.28 if arm.spell.base==0 else .7
	var aim=p+observed*lead
	var center=bot.room.pos
	var flat=(aim-center).slide(U).limit_length(bot.room.radius-.9)
	aim=Vector3(center.x+flat.x,maxf(center.y+.45,aim.y),center.z+flat.z)
	if not bot.arena.clear_path(arm.emitter.global_position,aim):return p
	return aim

func threatened(bot):
	var magic=bot.hero.spells
	if cooldown>0. or magic.cast_serial==last_cast:return false
	if not magic.casting and magic.danger_time<=0.:return false
	var origin=magic.aim_origin
	var target=magic.aim_mark
	if origin.distance_to(target)<.1:return false
	return bot.body.distance_to_path(origin,target)<1.7

func steer(bot,phase,speed):
	if threatened(bot):
		last_cast=bot.hero.spells.cast_serial
		dodge=.4
		var spell=bot.hero.spells
		dodge_axis=(spell.aim_mark-spell.aim_origin).cross(U).normalized()
		if dodge_axis.dot(bot.room.pos-bot.position)<0.:dodge_axis=-dodge_axis
		cooldown=3.6-.54*phase
		rethink=0.
		flank=-flank
	if rethink>0.:return direction
	rethink=.095-.015*phase
	var delta=(bot.hero.position-bot.position).slide(U)
	var distance=delta.length()
	var forward=delta.normalized()
	if forward.is_zero_approx():forward=bot.rig.basis.z.normalized()
	var lateral=forward.cross(U)
	var range_goal=15.-phase*1.35
	var blocked=not bot.arena.clear_path(bot.body.global_position,bot.hero.body.global_position)
	var desired=forward
	if dodge>0.:
		decision="Esquivar"
		desired=dodge_axis if not dodge_axis.is_zero_approx() else lateral*flank
	elif blocked:
		decision="Flanquear"
		desired=(lateral*flank+forward*.41).normalized()
	elif opening>0. and distance>range_goal:
		decision="Punir esquiva"
		desired=(delta+observed.slide(U)*.32).normalized()
	elif distance>range_goal+3.:
		decision="Interceptar"
		desired=(delta+observed.slide(U)*minf(.94,distance/speed*.36)).normalized()
	elif distance<range_goal-5.:
		decision="Recuar"
		desired=(-forward+lateral*flank*.57).normalized()
	else:
		decision="Cercar"
		var cross_speed=observed.dot(lateral)
		if absf(cross_speed)>2.4:flank=signf(cross_speed)
		desired=(lateral*flank+forward*clampf((distance-range_goal)*.19,-.6,.6)).normalized()
	var best=-INF
	direction=Vector3.ZERO
	var radius=bot.room.radius-7.4
	var center=bot.room.pos
	var old=(bot.position-center).slide(U).length()
	for angle in [0.,.74,-.74,1.57,-1.57,PI]:
		var candidate=desired.rotated(U,angle)
		var offset=candidate*maxf(4.,speed*.39)
		var radial=(bot.position+offset-center).slide(U).length()
		if radial>radius and radial>=old:continue
		var eye=bot.body.global_position
		if not bot.arena.clear_path(eye,eye+offset):continue
		var score=desired.dot(candidate)-maxf(0.,radial-radius+3.)*.23
		var future=(delta+observed.slide(U)*.39-offset).length()
		if dodge<=0.:
			score-=absf(future-range_goal)*.046
			if future<5.:score-=1.5
		else:
			score+=absf(candidate.dot(dodge_axis))*.72
		if blocked and bot.arena.clear_path(eye+offset,bot.hero.body.global_position):score+=2.
		if score>best:
			best=score
			direction=candidate
	if decision=="Cercar":direction*=.51
	return direction
