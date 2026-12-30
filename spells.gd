extends Node3D

const CLIPS = ["Direct1H01_L","Direct1H01_R","Direct2H01","Call1H01_L","Omni01","Call1H01_L"]
const RELEASE = [0.4,0.4,0.84,0.65,0.37,0.65]
const DNA = preload("res://skill_dna.gd")
const SAVE = "user://spellbook_v1.cfg"
var codes: Array[int]=[0,1,2,3,4,DNA.INVOCATION]
var equipped: Array[int]=[0,1,2,3,4,DNA.INVOCATION]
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
var current: Dictionary
var COLORS = DNA.COLORS.duplicate()
var DELAYS = DNA.DELAYS.duplicate()
var NAMES = DNA.NAMES.duplicate()
@export var reduced_effects := false
const FX = preload("res://magic_fx.gd")
var remaining := [0.0,0.0,0.0,0.0,0.0,0.0]
var casting := false
var slot := -1

const LIB = preload("res://assets/spells.res")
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
@onready var skeleton: Skeleton3D = $"../XBot/Skeleton3D"
@onready var orbit: Node3D = $"../Orbit"
@onready var camera: Camera3D = $"../Orbit/Camera3D"

func _ready():
	if get_tree().get_script()!=null:
		save_path=""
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
	if not save_path.is_empty() and file.load(save_path)==OK:
		loot=file.get_value("book","loot",[])
		codes.assign(file.get_value("book","codes",codes))
		equipped.assign(file.get_value("book","equipped",equipped))
		unclaimed.assign(file.get_value("book","drops",[]))
		bag_step=file.get_value("book","step",0)
		fusion_at=file.get_value("book","fusion_at",0)
		saved_progress=file.get_value("book","progress",0)
	if DNA.INVOCATION not in codes: codes.insert(5,DNA.INVOCATION)
	if equipped.size()==5: equipped.append(DNA.INVOCATION)
	slots.clear()
	for i in DNA.ORIGINALS.size():
		slots.append({})
		set_slot(i,equipped[i])

func set_slot(index:int,code:int):
	if not code in codes or index<0 or index>=DNA.ORIGINALS.size(): return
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
	file.set_value("book","loot",loot)
	file.set_value("book","codes",codes)
	file.set_value("book","equipped",equipped)
	file.set_value("book","drops",unclaimed)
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
		if hero.dash_left<=0. and not bar.opened and Input.is_action_just_pressed("spell_"+str(i+1)) and remaining[i]<=0.22:
			queued = i
			queue_time = 0.23
	if queued>=0:
		queue_time -= delta
		if not casting and remaining[queued]<=0:
			_start(queued)
			queued = -1
		elif queue_time<=0:
			queued = -1

	var point := aim_point()
	if casting and not released:
		aim_origin=hero.body.global_position
		aim_mark=point
	if casting:
		if channeling:
			if Input.is_action_pressed("spell_"+str(slot+1)):
				charge = minf(max_charge,charge+delta)
				power = 1 << mini(4,floori(charge*4./max_charge+0.00001))
				aura.update_charge(charge*4./max_charge)
				for socket in charges:
					socket.get_child(0).scale = Vector3.ONE*(0.19+charge/max_charge*0.18)
			channeling = charge<max_charge-0.00001 and Input.is_action_pressed("spell_"+str(slot+1))
		if channeling:
			var windup := minf(0.13,(max_charge-charge)*1.6)
			pose.time = minf(pose.time+delta*current.speed,RELEASE[current.base]-windup)
		else:
			pose.time += delta*(2.5 if charge>0.6 and not released else current.speed)
			if charge>=max_charge-0.00001:
				pose.time = maxf(pose.time,RELEASE[current.base])
		if not released and not channeling and pose.time>=RELEASE[current.base]:
			_release(point)
		if pose.time>=pose.clip.length:
			pose.clip = null
			casting = false
			slot = -1

# Raio central da câmera. A assistência só seleciona cristais próximos à mira.
func aim_point() -> Vector3:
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
		var score := miss/depth
		if miss<=0.5+depth*0.021 and score<best:
			locked = true
			best = score
			result = p
	return result

func _start(i):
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
	aura = preload("res://aura.gd").new()
	add_child(aura)
	aura.setup(COLORS[i])
	pose.begin(LIB.get_animation(CLIPS[current.base]))
	for side in (["Left","Right"] if current.base in [2,4] else ["Right" if current.base==1 else "Left"]):
		var socket := BoneAttachment3D.new()
		skeleton.add_child(socket)
		socket.bone_name = "mixamorig_"+side+"Hand"
		charges.append(socket)
		FX.orb(socket,current.accent if current.has("partner") and side=="Right" else COLORS[i],0.095)
	if current.has("partner"):
		var visual=preload("res://vfx/visuals.gd")
		visual.glyph(aura,visual.SEAL,Vector3.UP*.12,2.9,current.accent,true,-1.7)

func _release(point: Vector3):
	aim_mark=point
	danger_time=[.85,.7,.0,.48,.0,.0][current.base]
	released = true
	remaining[slot] = DELAYS[slot]
	if power==16:
		var visual=preload("res://vfx/visuals.gd")
		var wave=visual.glyph(get_tree().current_scene,visual.WAVE,global_position+Vector3.UP*.09,.6,COLORS[slot],true,0.,.16)
		visual.fade(wave,.38,8.)
		visual.motes(get_tree().current_scene,global_position+Vector3.UP*.6,COLORS[slot],1,48,2.5,.45)
	aura.queue_free()
	aura = null
	var start := Vector3.ZERO
	for socket in charges:
		start += socket.global_position
		socket.queue_free()
	start /= charges.size()
	charges.clear()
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
	if casting: return false
	codes.assign([0,1,2,3,4,DNA.INVOCATION])
	for i in DNA.ORIGINALS.size(): set_slot(i,DNA.ORIGINALS[i])
	remaining.fill(0.)
	queued=-1
	save_book()
	return true


func interrupt():
	queued=-1
	if not casting: return
	if is_instance_valid(aura): aura.queue_free()
	aura=null
	for socket in charges:
		if is_instance_valid(socket): socket.queue_free()
	charges.clear()
	pose.clip=null
	slot=-1
	channeling=false
	casting=false
