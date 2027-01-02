extends Node3D

const CLIPS = preload("res://assets/animations.gd").CLIPS
const HANDS = preload("res://assets/animations.gd").HANDS
const DNA = preload("res://skill_dna.gd")
const RELEASE = DNA.PREP
const SAVE = "user://spellbook_v1.cfg"
var codes: Array[int]=[]
var starters:Array[int]=[]
# Mantém invocações no arquivo, fora da coleção ativa e dos orbes da arena.
var archived:Dictionary={}
var favorites:Array[int]=[]
var equipped: Array[int]=[]
var loot:Array=[]
var unclaimed: Array[int]=[]
var saved_progress:=0
var bag_step:=0
var fusion_at:=0
var slots: Array[Dictionary]=[]
var bar
var dirty:=false
var save_time:=0.
var save_path:=SAVE
var arena_match:=false
var current: Dictionary
var COLORS = DNA.COLORS.duplicate()
var DELAYS = DNA.DELAYS.duplicate()
var NAMES = DNA.NAMES.duplicate()
@export var reduced_effects := false
const FX = preload("res://magic_fx.gd")
var remaining := [0.0,0.0,0.0,0.0,0.0]
var casting := false
var instant_ready:=false
var slot := -1

static var LIB:AnimationLibrary=preload("res://assets/animations.gd").combat
const RANGE := 24.0
var max_charge := 4.0
var channeling := false
var charge := 0.0
var power := 1
var aura
var released := false
var cast_serial:=0
var danger_time:=0.
var aim_origin:=Vector3.ZERO
var aim_mark:=Vector3.ZERO
var charges := []
var locked := false
var queued := -1
var queue_time := 0.0
var pose := preload("res://cast_pose.gd").new()
@onready var hero = get_parent()
@onready var arena=get_node("../..") if get_node("../..").get_meta("dungeon",false) else get_node_or_null("../../Arena")
@onready var skeleton: Skeleton3D = $"../XBot/Armature/Skeleton3D"
@onready var orbit: Node3D = $"../Orbit"
@onready var camera: Camera3D = $"../Orbit/Camera3D"

func _ready():
	arena_match=hero.get_parent().get_meta("arena_match",false)
	if arena_match:
		save_path=""
		var rng=RandomNumberGenerator.new()
		rng.randomize()
		var schools=[]
		while codes.size()<DNA.ORIGINALS.size():
			var code=DNA.roll_drop(rng)
			var g=DNA.decode(code)
			if g.base in schools:continue
			schools.append(g.base)
			codes.append(code)
			equipped.append(code)
			slots.append({})
			set_slot(codes.size()-1,code)
		starters.assign(codes)
	else:
		if get_tree().get_script()!=null:save_path=""
		load_book()
	preload("res://vfx/visuals.gd").reduced = reduced_effects
	skeleton.add_child(pose)
	var layer := CanvasLayer.new()
	add_child(layer)
	bar = preload("res://hotbar.gd").new()
	bar.spells = self
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func load_book():
	var file=ConfigFile.new()
	var loaded=not save_path.is_empty() and file.load(save_path)==OK
	if loaded:
		starters.assign(file.get_value("book","starters",[]))
		favorites.assign(file.get_value("book","favorites",[]))
		loot=file.get_value("book","loot",[])
		codes.assign(file.get_value("book","codes",DNA.ORIGINALS))
		equipped.assign(file.get_value("book","equipped",DNA.ORIGINALS))
		unclaimed.assign(file.get_value("book","drops",[]))
		bag_step=file.get_value("book","step",0)
		fusion_at=file.get_value("book","fusion_at",0)
		saved_progress=file.get_value("book","progress",0)
		archived.clear()
		for key in ["codes","favorites","drops","loot"]:
			var items:Array={"codes":codes,"favorites":favorites,"drops":unclaimed,"loot":loot}[key]
			archived[key]=items.filter(func(v):return DNA.archived(v.code if key=="loot" else v))
			for item in archived[key]:items.erase(item)
	var migrate=starters.size()!=9
	if migrate:
		_roll_starters()
		# Mantém a ordem, os favoritos e os atalhos ao substituir os nove modelos antigos.
		var old=DNA.ORIGINALS+DNA.STARTER_RITES
		for items in [codes,equipped,favorites]:
			for i in items.size():
				var index=old.find(items[i])
				if index>=0:items[i]=starters[index]
	for code in starters:
		if code not in codes:codes.append(code)
	var previous=equipped.duplicate()
	equipped.resize(DNA.ORIGINALS.size())
	slots.clear()
	for i in equipped.size():
		if equipped[i] not in codes:
			for candidate in previous+starters:
				if candidate in codes and candidate not in equipped:
					equipped[i]=candidate
					break
		slots.append({})
		set_slot(i,equipped[i])
	if migrate and not save_path.is_empty():
		if loaded:
			var backup=save_path+".antes-dna"
			if not FileAccess.file_exists(backup) and DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path),ProjectSettings.globalize_path(backup))!=OK:
				push_warning("Não foi possível criar a cópia do grimório.")
		save_book()

func _roll_starters():
	var rng=RandomNumberGenerator.new()
	rng.randomize()
	starters=DNA.roll_starters(rng,codes+unclaimed+loot.map(func(item):return item.code))

func set_slot(index:int,code:int):
	if DNA.archived(code) or not code in codes or index<0 or index>=DNA.ORIGINALS.size(): return
	var g:=DNA.decode(code)
	slots[index]=g
	equipped[index]=code
	COLORS[index]=g.color
	DELAYS[index]=g.cooldown
	NAMES[index]=g.short

func schedule_save():
	if not dirty:
		save_time=.55
	dirty=true

func save_book():
	if save_path.is_empty(): return
	var file=ConfigFile.new()
	file.set_value("book","starters",starters)
	file.set_value("book","favorites",favorites+archived.get("favorites",[]))
	file.set_value("book","loot",loot+archived.get("loot",[]))
	file.set_value("book","codes",codes+archived.get("codes",[]))
	file.set_value("book","equipped",equipped)
	file.set_value("book","drops",unclaimed+archived.get("drops",[]))
	file.set_value("book","progress",saved_progress)
	file.set_value("book","step",bag_step)
	file.set_value("book","fusion_at",fusion_at)
	if file.save(save_path)!=OK: push_warning("Falha ao salvar grimório.")
	dirty=false

func _exit_tree():
	if dirty or not loot.is_empty(): save_book()

func _physics_process(delta):
	danger_time=maxf(0.,danger_time-delta)
	if dirty:
		save_time-=delta
		if save_time<=0: save_book()
	if hero.body.hp<=0 or hero.body.speed_factor==0:
		interrupt()
		return
	for i in DNA.ORIGINALS.size():
		remaining[i] = maxf(0,remaining[i]-delta)
		if (hero.dash_left<=0. or instant_ready) and bar.gameplay_ready() and Input.is_action_just_pressed("spell_"+str(i+1)) and remaining[i]<=0.22:
			queued = i
			queue_time = 0.23+hero.dash_left
	if queued>=0:
		queue_time -= delta
		if hero.dash_left<=0. and not casting and remaining[queued]<=0:
			_start(queued)
			queued = -1
		elif queue_time<=0:
			queued = -1

	var point := aim_point()
	if casting and not released:
		aim_origin=hero.body.global_position
		aim_mark=point
		pose.aim=point
		var heading=point-hero.global_position
		if heading.x*heading.x+heading.z*heading.z>.001:
			hero.model.rotation.y=atan2(heading.x,heading.z)
		if instant_ready:
			instant_ready=false
			channeling=false
			pose.time=RELEASE[current.base]
			_release(point,true)
	if casting:
		if channeling:
			if Input.is_action_pressed("spell_"+str(slot+1)):
				charge = minf(max_charge,charge+delta)
				power = 1 << mini(4,floori(charge*4./max_charge+0.00001))
				pose.set_charge(charge,max_charge)
				aura.update_charge(charge*4./max_charge)
				for socket in charges:
					socket.get_child(0).scale = Vector3.ONE*(0.19+charge/max_charge*0.18)
			channeling = charge<max_charge-0.00001 and Input.is_action_pressed("spell_"+str(slot+1))
			if arena:
				if channeling:arena.sounds.hold(current.base,charge,max_charge)
				else:arena.sounds.stop_charge()
		if channeling:
			var windup := minf(0.13,(max_charge-charge)*1.6)
			pose.time = minf(pose.time+delta*current.speed,RELEASE[current.base]-windup)
		else:
			pose.time += delta*current.speed
			if charge>=max_charge-0.00001:
				pose.time = maxf(pose.time,RELEASE[current.base])
		if not released and not channeling and pose.time>=RELEASE[current.base]:
			_release(point)
		if released and pose.time>=pose.end_at:
			pose.clip = null
			casting = false
			slot = -1

# Raio central da câmera. A assistência só seleciona cristais próximos à mira.
func aim_point() -> Vector3:
	if hero.pad.has_target():
		var origin=hero.body.global_position
		var offset=hero.pad.target.body.global_position-origin
		locked=offset.length()<=RANGE
		return origin+offset.limit_length(RANGE)
	var center := get_viewport().get_visible_rect().size*0.5
	var eye := camera.project_ray_origin(center)
	var ray := camera.project_ray_normal(center)
	var reach := eye.distance_to(global_position)+RANGE
	if ray.y < -0.001:
		reach = minf(reach,(eye.y-0.05)/-ray.y)
	var result := eye+ray*reach
	var best := INF
	locked = false
	for target in get_tree().get_nodes_in_group("magic_targets"):
		var p: Vector3 = target.global_position
		var depth := (p-eye).dot(ray)
		if depth<=camera.position.z or depth>reach+0.5 or p.distance_to(global_position)>RANGE: continue
		var miss := p.distance_to(eye+ray*depth)
		if target.has_method("distance_to_path") and target.hit_half>0.:miss=maxf(0.,target.distance_to_path(eye,eye+ray*reach))
		var score := miss/depth
		if miss<=0.5+depth*0.021 and score<best:
			locked = true
			best = score
			result = p
	return result

func _start(i):
	if i<0 or i>=slots.size() or slots[i].base==5:return
	cast_serial+=1
	danger_time=0.
	slot = i
	current=slots[i]
	max_charge=current.channel
	casting = true
	released = false
	charge = 0
	power = 1
	channeling = true
	pose.begin_skill(current,hero.player)
	if instant_ready:return
	aura = preload("res://aura.gd").new()
	add_child(aura)
	aura.setup(COLORS[i])
	if current.base==DNA.DARK:aura.add_black_fire()
	var sides=pose.hands
	for side in sides:
		var socket := BoneAttachment3D.new()
		skeleton.add_child(socket)
		socket.bone_name = "hand_"+side
		charges.append(socket)
		FX.orb(socket,current.accent if current.has("partner") and side=="r" else COLORS[i],0.095,current.base==DNA.DARK)
	if current.has("partner"):
		var visual=preload("res://vfx/visuals.gd")
		visual.glyph(aura,visual.SEAL,Vector3.UP*.12,2.9,current.accent,true,-1.7)

func _release(point: Vector3,instant:=false):
	aim_mark=point
	danger_time=[.85,.7,.0,.48,.0,.0,0.,1.5][current.base]
	released = true
	if arena:arena.sounds.cast(current,global_position,power,true)
	remaining[slot] = DELAYS[slot]
	if power==16:
		var visual=preload("res://vfx/visuals.gd")
		var wave=visual.glyph(get_tree().current_scene,visual.WAVE,global_position+Vector3.UP*.09,.6,COLORS[slot],true,0.,.16)
		visual.fade(wave,.38,8.)
		visual.motes(get_tree().current_scene,global_position+Vector3.UP*.6,COLORS[slot],1,48,2.5,.45)
	if is_instance_valid(aura):aura.queue_free()
	aura = null
	# No disparo imediato os ossos das mãos ainda estão na pose do rolamento.
	var start:Vector3=aim_origin if instant else Vector3.ZERO
	for socket in charges:
		start += socket.global_position
		socket.queue_free()
	if not charges.is_empty():start /= charges.size()
	charges.clear()
	if current.has("rite"):
		var victim=hero.pad.target.body if hero.pad.has_target() else null
		preload("res://rites.gd").cast(hero,current,start,point,power,"magic_targets",victim)
		return
	if current.base==5 or current.has("form"):
		if current.base==5:
			preload("res://summon.gd").invoke(hero,current,point,power,"magic_targets")
		else:
			var solo=preload("res://variant_fx.gd").new()
			get_tree().current_scene.add_child(solo)
			solo.fire(current,global_position,start,point,power)
		if current.has("partner"):
			var second=preload("res://variant_fx.gd").new()
			get_tree().current_scene.add_child(second)
			second.fire(current.partner,global_position,start,point,floori(sqrt(power)))
		return
	var effect = FX.new()
	get_tree().current_scene.add_child(effect)
	effect.configure(current.base,current.damage,current.area,current.extra>=0)
	effect.status=current.status
	effect.fire(current.base,current.color,global_position,start,point,power)
	if current.extra>=0:
		var echo=FX.new()
		get_tree().current_scene.add_child(echo)
		echo.configure(current.extra,current.bonus,current.area,true)
		echo.status=current.extra_status
		echo.fire(current.extra,current.accent,global_position,start,point,floori(sqrt(power)))

func _unhandled_key_input(event):
	if bar.opened: return
	if event.pressed and not event.echo and event.keycode == KEY_F3:
		reduced_effects = not reduced_effects
		preload("res://vfx/visuals.gd").reduced = reduced_effects
	if event.pressed and not event.echo and event.keycode == KEY_T:
		var group = get_node_or_null("Training")
		if group:
			group.queue_free()
			return
		group = Node3D.new()
		group.name = "Training"
		add_child(group)
		group.top_level = true
		group.global_position = global_position
		group.rotation.y = orbit.rotation.y
		for offset in [Vector3(0,1.15,-8),Vector3(-2,1.15,-4),Vector3(2,1.15,-4)]:
			var target = preload("res://target.gd").new()
			target.position = offset
			target.mobile=offset.x!=0
			group.add_child(target)










func reset_book() -> bool:
	if arena_match or casting: return false
	favorites.clear()
	_roll_starters()
	codes.assign(starters)
	for i in DNA.ORIGINALS.size(): set_slot(i,starters[i])
	remaining.fill(0.)
	queued=-1
	save_book()
	return true


func interrupt():
	queued=-1
	queue_time=0.
	if not casting: return
	if arena:arena.sounds.stop_charge()
	if is_instance_valid(aura): aura.queue_free()
	aura=null
	for socket in charges:
		if is_instance_valid(socket): socket.queue_free()
	charges.clear()
	pose.clip=null
	pose.time=0.
	charge=0.
	power=1
	slot=-1
	channeling=false
	casting=false
