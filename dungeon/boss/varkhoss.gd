extends CharacterBody3D
const D=preload("definition.gd")
const V=preload("res://vfx/visuals.gd")
enum State {Rest,Intro,Battle,Dying,Done}
var state=State.Rest
var arena
var room
var hero
var level
var body=preload("res://combat_body.gd").new()
var rig=preload("animation.gd").new()
var ai=preload("coordinator.gd").new()
var chamber=preload("environment.gd").new()
var hud=preload("hud.gd").new()
var timer=0.
var stagger=0.
var room_id=18
var genes=[]
var god=false
var collider=CollisionShape3D.new()

func setup(a,r,lv):
	arena=a
	room=r
	hero=a.hero
	level=lv
	name="Varkhoss"
	position=r.boss_spawn
	for i in D.SOCKETS.size():genes.append(D.gene(arena.world.dungeon_seed,i))
	a.add_child(self)
	body.setup(self,"magic_targets",D.BASE.base_life(D.REFERENCE,level)*D.LIFE)
	body.position.y=D.height()*.55
	body.hit_half=D.height()*.31
	body.hit_radius=1.32
	body.shield=INF
	body.struck.connect(react)
	body.defeated.connect(die)
	body.player_hit.connect(arena.spells.bar.damage_number.bind(self))
	body.direct_player_hit.connect(arena.feedback.register_hit)
	body.spell_impact.connect(arena.sounds.impact)
	collider.shape=CapsuleShape3D.new()
	collider.shape.radius=1.24
	collider.shape.height=D.height()*.94
	collider.position.y=collider.shape.height*.5
	add_child(collider)
	collision_layer=2
	collision_mask=3
	floor_snap_length=.44
	rig.build(self,genes)
	ai.setup(self)
	arena.add_child(chamber)
	chamber.build(arena.world,room)
	hud.bot=self
	var layer=CanvasLayer.new()
	layer.layer=4
	add_child(layer)
	layer.add_child(hud)
	reset_physics_interpolation()

func _input(e):
	if state==State.Intro and e is InputEventKey and e.pressed and e.keycode==KEY_ENTER and not get_tree().paused:
		timer=5.
		get_viewport().set_input_as_handled()

func react(amount,dir):
	rig.motion.hit_time=0.
	rig.reaction=dir.rotated(Vector3.UP,-rig.rotation.y)*clampf(amount*.004,.08,.35)
	V.motes(arena,body.global_position-dir*1.2,Color("ffce96"),1,18,1.6,.42)
	if amount>=body.max_hp*.27:stagger=.82

func clear():
	if hero.pad.target==self:hero.pad.target=null
	arena.enemies.erase(self)
	ai.cancel()
	for key in hero.body.active.keys():
		var effect=hero.body.active[key]
		if effect.get("owner_id",0)==get_instance_id():
			effect.fx.queue_free()
			hero.body.active.erase(key)
	hero.body.recalculate()
	chamber.lock(false)
	if god or state==State.Intro:hero.body.shield=0.
	god=false

func remove():
	clear()
	chamber.queue_free()
	queue_free()

func die():
	if state==State.Dying or state==State.Done:return
	state=State.Dying
	timer=0.
	velocity=Vector3.ZERO
	body.clear_effects()
	body.remove_from_group("enemy_hitbox")
	collision_layer=0
	clear()
	arena.boss_defeated=true
	for target in [arena.world.get_node("Minimap").plan,arena.world.get_node("Minimap").full_plan]:target.queue_redraw()
	V.fade(V.glyph(arena,V.WAVE,position+Vector3.UP*.11,2.,Color("64faff"),true),1.62,23.)
	V.motes(arena,body.global_position,Color("ad8aff"),1,94,6.,1.4)

func engage():
	state=State.Battle
	timer=0.
	position=room.boss_spawn+Vector3.BACK*4.
	chamber.lock(true)
	hero.body.shield=0.
	body.shield=0.
	body.add_to_group("enemy_hitbox")
	arena.enemies.append(self)
	ai.delay=.61
	V.motes(arena,position+Vector3.UP*.12,Color("caad99"),1,57,3.,.9)

func _physics_process(dt):
	timer+=dt
	var distance=(hero.position-room.pos).slide(Vector3.UP).length()
	if state==State.Dying:
		rig.animate(dt,5.,0.,0.,0,false,timer)
		if timer>=3.92:
			state=State.Done
			arena.reward_boss(position,genes)
			chamber.queue_free()
			queue_free()
		return
	if state==State.Rest:
		if distance>room.radius+30.:
			arena.reset_boss()
			return
		if distance>room.radius+10.:return
		rig.animate(dt,0.,0.,0.,0,false,0.)
		if distance<room.radius-6. and hero.body.hp>0 and absf(hero.position.y-room.pos.y)<room.height:
			state=State.Intro
			timer=0.
			hero.body.shield=5.2
		else:return
	if hero.body.hp<=0 or distance>room.radius+1.:
		arena.reset_boss()
		return
	if god:hero.body.shield=.25
	var dir=hero.body.global_position-body.global_position
	var angle=atan2(dir.x,dir.z)
	var pitch=-asin(clampf(dir.normalized().y,-.84,.84))
	var turn=angle_difference(rig.rotation.y,angle)
	if state==State.Intro:
		position=room.boss_spawn+Vector3.BACK*4.*smoothstep(3.06,4.94,timer)
		if timer>=3.3 and timer-dt<3.3:
			V.motes(arena,position+Vector3.UP*3.,Color("c0a594"),1,44,3.4,.91)
		rig.animate(dt,timer,turn*smoothstep(0.,1.,timer),pitch,0,false,0.)
		chamber.illuminate(self,smoothstep(0.,4.,timer))
		if timer>=5.:
			if distance<room.radius-1.:engage()
			else:arena.reset_boss()
		return
	body.tick(dt)
	if body.hp<=0:return
	stagger=maxf(0.,stagger-dt)
	var stunned=body.speed_factor<=0. or stagger>0.
	var desired=ai.update(dt,stunned)
	if ai.preview=="Turn":angle+=PI*.67
	rig.rotation.y=rotate_toward(rig.rotation.y,angle,dt*D.MOVE_RATE*4.4/sqrt(D.height()))
	velocity=velocity.slide(Vector3.UP).move_toward(desired+body.push.limit_length(3.),dt*D.MOVE_RATE*12.)
	velocity.y=-1.4
	move_and_slide()
	var local=(position-room.pos).slide(Vector3.UP)
	if local.length()>room.radius-7. and local.dot(velocity)>0.:
		position-=velocity.slide(Vector3.UP)*dt
	rig.animate(dt,5.,turn,pitch,ai.phase,stunned,0.)
	ai.release_ready()
	chamber.illuminate(self,[1.,1.21,1.96][ai.phase])
