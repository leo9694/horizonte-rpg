extends RefCounted
const D=preload("definition.gd")
const V=preload("res://vfx/visuals.gd")
const Channel=preload("channel.gd")
const S=Channel.State
var delay=0.
var phase=0
var override_phase=-1
var force=false
var tactics=preload("tactics.gd").new()
var attacks=Node3D.new()
var bot
var arms
var preview=""
var remaining=0.

func setup(owner):
	bot=owner
	arms=bot.rig.arms
	bot.get_parent().add_child(attacks)

func cancel():
	for arm in arms:arm.enter(S.Disabled)
	if is_instance_valid(attacks):attacks.queue_free()

func clear(arm,point):
	var p=arm.emitter.global_position
	if p.distance_to(point)>D.RANGE or not bot.arena.clear_path(p,point):return false
	for other in arms:
		if arm==other:continue
		var pair=Geometry3D.get_closest_points_between_segments(p,point,other.fore.global_position,other.palm.global_position)
		if pair[0].distance_to(pair[1])<.37:return false
	return true

func begin(arm,offset=0.):
	var target=bot.hero
	if not force:
		if arm.state!=S.Idle or not clear(arm,target.body.global_position):return false
		if bot.rig.global_basis.z.dot(bot.position.direction_to(target.position))<.38:return false
	arm.last_origin=arm.emitter.global_position
	arm.start(target,offset)
	arm.warning=V.glyph(attacks,V.RING,target.global_position+Vector3.UP*.07,arm.spell.radius*2.6,arm.spell.color,true,1.2,.05,.83)
	return true

func update(dt,stunned):
	phase=override_phase if override_phase>=0 else D.phase(bot.body.hp,bot.body.max_hp)
	var spec=D.PHASES[phase]
	delay-=dt
	tactics.observe(bot.hero,dt)
	remaining-=dt
	if remaining<=0.:preview=""
	if stunned:
		for arm in arms:
			if arm.busy():arm.enter(S.Interrupted,.51)
		delay=.58
	for arm in arms:arm.tick(dt,D.CAST_RATE,self)
	var opportunity=tactics.opening>0. and delay<spec[2]-.95
	if force or (not stunned and (delay<=0. or opportunity) and preview=="" and not bot.hero.body.evading and bot.hero.body.shield<.85):
		# A mão mais rápida espera antes de mirar. Cada recarga continua individual.
		var ready=arms.filter(func(arm):return force or arm.state==S.Idle)
		# Contra o deslocamento lateral, solta o feixe depois dos projéteis.
		var axis=bot.position.direction_to(bot.hero.position)
		var split=not force and not opportunity and absf(tactics.observed.dot(axis.cross(Vector3.UP)))>3.2
		var longest=0.
		for arm in ready:longest=maxf(longest,arm.charge_time())
		var started=false
		for arm in ready:
			var wait=longest-arm.charge_time()
			if split and arm.spell.base==2:wait+=.38*D.CAST_RATE
			if begin(arm,wait):started=true
		if started:
			delay=spec[2]
			tactics.opening=0.
		force=false
	var offset=(bot.hero.position-bot.position).slide(Vector3.UP)
	var dir=offset.normalized()
	var speed=spec[1]*D.MOVE_RATE
	if preview=="Walk":return dir*2.1*D.MOVE_RATE
	if preview=="Chase":return dir*speed
	if stunned or preview!="":return Vector3.ZERO
	return tactics.steer(bot,phase,speed)*speed*bot.body.speed_factor

func release_ready():
	for arm in arms:
		if not arm.release:continue
		if not clear(arm,arm.mark):
			arm.enter(S.Interrupted,.55)
			continue
		var start=arm.emitter.global_position
		var spell=arm.spell
		var hit=preload("res://variant_fx.gd").new()
		hit.target_group="hero_hitbox"
		hit.add_to_group("hostile_spells")
		attacks.add_child(hit)
		hit.walls=true
		hit.max_range=D.RANGE
		hit.effect_owner=bot.get_instance_id()
		hit.floor_y=bot.room.pos.y
		hit.fire(spell,bot.global_position,start,arm.mark,1)
		bot.arena.sounds.cast(spell,start,1,false)
		V.motes(attacks,start,spell.color,1,27,.96,.42)
		arm.last_origin=start
		arm.shots+=1
		arm.cooldown=spell.cooldown
		arm.enter(S.FollowThrough,.34)
