extends "res://enemy.gd"
const TITLES=["Lanceiro","Pirovidente","Arqueiro","Carrasco","Necromante","Besteiro","Guardião","Oráculo","Glaciomante","Tempestário"]
const SCHOOLS=[-1,0,-1,-1,7,-1,-1,2,1,3]
var kind:int
var room_id:int
var record:Dictionary
var life:int
# Duração, contato e instante do clipe que corresponde ao contato.
const STRIKES={
	0:[1.08,.61,"Surge",.55],
	2:[1.32,.86,"Channel",.48],
	3:[1.22,.72,"Reap",.40],
	5:[1.19,.56,"Bestow",.37],
	6:[1.16,.66,"Sword_Attack",.72]
}
const CASTS={1:"Surge",4:"Reap",7:"Channel",8:"Bestow",9:"Ritual"}
var swing=0.
var duration=0.
var contact=0.
var weapon_pose
var reach=2.
var ranged=false

static func stature():
	var scene=preload("res://enemy.tscn").get_state()
	for i in scene.get_node_count():
		if scene.get_node_name(i)=="Collider":
			for j in scene.get_node_property_count(i):
				if scene.get_node_property_name(i,j)=="shape":return scene.get_node_property_value(i,j).height

static func base_life(role,level):
	return (135 if role in [0,3,6] else 95)+level*5

func configure(data,room):
	undead=true
	record=data
	kind=data.kind
	room_id=room.id
	ranged=kind in [2,5]
	reach=2.75 if kind==0 else 1.95
	life=base_life(kind,room.difficulty)
	if room.name=="Miniboss" or room.id==18:life+=65
	var random=RandomNumberGenerator.new()
	random.seed=data.seed
	if SCHOOLS[kind]>=0:
		for i in 2:
			var school=SCHOOLS[kind]
			if i and random.randf()<.42:school=[0,1,2,3,4,7][random.randi_range(0,5)]
			for attempt in 192:
				var g=DNA.decode(DNA.roll_drop(random))
				if g.base==school and (skills.is_empty() or skills[0].name.split(" · ")[0]!=g.name.split(" · ")[0]):
					skills.append(g)
					break
			if skills.size()<=i:
				skills.append(DNA.decode(DNA.SOLO+i))

var smith
func _dress():
	if not smith:smith=preload("bone_smith.gd").new()
	weapon_pose=smith.build(rig,kind,record.seed)
	smith=null

func _ready():
	super()
	# A arma lê a pose final, depois da conjuração e da reação ao impacto.
	rig.add_child(weapon_pose)
	if STRIKES.has(kind):
		duration=STRIKES[kind][0]
		contact=STRIKES[kind][1]
	body.max_hp=life
	body.hp=life if record.hp<0 else record.hp
	team_ring.hide()
	title.font_size=32
	text.font_size=28
	delay=1.6+record.slot*.32
	floor_snap_length=.36

func _physics_process(delta):
	super(delta)
	if body.hp<=0:return
	if position.y<home.y-3.:
		position=home
		velocity=Vector3.ZERO
		reset_physics_interpolation()
	title.text="%s   %d / %d"%[TITLES[kind],body.hp,body.max_hp]
	title.visible=chasing or body.impact>0 or arena.hero.pad.target==self
	text.visible=title.visible
	if not chasing or body.speed_factor<=0:_end_strike()
	if cast_index>=0:
		weapon_pose.phase=phase_at(pose.time,pose.release_at,pose.end_at)
	elif swing<=0.:weapon_pose.phase=0.
	if swing>duration-contact:
		text.text="Disparo" if ranged else "Ataque"
		text.modulate=Color("ffc677")

func _start_gesture(gene:Dictionary):
	pose.begin_skill(gene,anim,CASTS[kind])

func _launch(gene:Dictionary,_start:Vector3,multiplier:int):
	var tip=weapon_pose.gear[-1].to_global(Vector3.UP*.84)
	super(gene,tip if arena.clear_path(body.global_position,tip) else body.global_position,multiplier)

# 0 = guarda, 1 = impacto, 2 = guarda recuperada.
func phase_at(elapsed:float,impact:float,end:float)->float:
	if elapsed<=impact:return elapsed/impact
	return 1.+(elapsed-impact)/(end-impact)

func _begin_strike():
	var key=STRIKES[kind][2]
	pose.begin(anim.get_animation(key) if kind==6 else pose.LIB.get_animation(key))
	pose.aim=Vector3.INF
	weapon_pose.lead=-1 if casts[0]%2==0 else 1
	swing=duration

func _end_strike():
	if swing<=0.:return
	swing=0.
	pose.clip=null
	weapon_pose.phase=0.

func _choose_tier(_distance:float)->int:
	return 0

func _consider_dodge(_delta:float,_distance:float):
	pass

func _position_for_cast(direction:Vector3,distance:float,delta:float)->Vector3:
	if not arena.clear_path(body.global_position,opponent.body.global_position):
		if cast_index>=0:_cancel()
		_end_strike()
		return Vector3.ZERO
	if not skills.is_empty():
		return super(direction,distance,delta)*.7
	if swing>0.:
		var previous=duration-swing
		var elapsed=minf(duration,previous+delta)
		if elapsed<contact-.19:mark=opponent.body.global_position
		weapon_pose.phase=phase_at(elapsed,contact,duration)
		if ranged:
			var shot=body.global_position.direction_to(mark)
			weapon_pose.aim_pitch=-asin(clampf(shot.y,-.95,.95))
		var key_time:float=STRIKES[kind][3]
		pose.time=key_time*weapon_pose.phase if elapsed<contact else lerpf(key_time,pose.end_at,weapon_pose.phase-1.)
		if elapsed>=duration:_end_strike()
		else:swing=duration-elapsed
		if previous<contact and elapsed>=contact:
			casts[0]+=1
			if ranged:
				var missile=preload("bolt.gd").new()
				arena.add_child(missile)
				var launcher=weapon_pose.gear[1 if kind==2 else -1]
				missile.launch(launcher.to_global(Vector3.UP*.072),mark,kind==5,opponent)
			elif distance<=reach+.32 and direction.dot(model.basis.z)>.4:
				if opponent.body.evading:opponent.body.evaded_attack.emit(body.global_position,mark,.48)
				else:opponent.body.take_damage(34 if kind==3 else 26,false,direction)
		return Vector3.ZERO
	if distance>(14. if ranged else reach):return direction*(2.55 if ranged else 3.35)
	if delay<=0.:
		mark=opponent.body.global_position
		_begin_strike()
		delay=arena.rng.randf_range(2.5,3.4) if ranged else arena.rng.randf_range(1.8,2.6)
	if ranged and distance<4. and swing<=0.:return -direction*1.7
	return Vector3.ZERO

func _die():
	_end_strike()
	weapon_pose.fallen=true
	super()
