extends Node3D
const DNA=preload("res://skill_dna.gd")
const V=preload("res://vfx/visuals.gd")
const ENEMY=preload("res://enemy.tscn")
const SPAWNS=[Vector3(-4,0,-6),Vector3(10,0,-8),Vector3(-18,0,6),Vector3(6,0,25),
	Vector3(-10,0,-27),Vector3(28,0,10),Vector3(-33,0,-18),Vector3(32,0,-30)]
var started:=false
var rng:=RandomNumberGenerator.new()
var drops:=[]
var enemies:=[]
var spawn_at:Vector3
@onready var hero=$"../Hero"
@onready var spells=hero.spells

func _ready():
	rng.randomize()
	spawn_at=hero.position
	for i in SPAWNS.size(): spawn_enemy(i)
	for item in spells.loot: show_drop(item)

func spawn_enemy(i:int):
	var enemy=ENEMY.instantiate()
	enemy.arena=self
	enemy.number=i+1
	enemy.position=SPAWNS[i]
	while enemy.skills.size()<2:
		var hybrid:=rng.randi_range(0,4)==0
		var gene:=DNA.decode(DNA.roll_code(rng,hybrid))
		if not enemy.skills.is_empty() and gene.base==enemy.skills[0].base: continue
		if gene.code in spells.codes: continue
		enemy.skills.append(gene)
	add_child(enemy)
	enemies.append(enemy)
	return enemy

func _physics_process(delta):
	if not started and (Vector2(hero.velocity.x,hero.velocity.z).length_squared()>.05 or spells.casting): started=true
	var expired:=false
	for i in range(drops.size()-1,-1,-1):
		var item=drops[i]
		item.entry.remaining-=delta
		if item.entry.remaining<=.00001:
			spells.loot.erase(item.entry)
			item.node.queue_free()
			drops.remove_at(i)
			expired=true
			continue
		var close:bool=hero.position.distance_to(item.node.position)<3.2
		item.label.text=("[E]  " if close else "")+item.name
		if item.entry.remaining<=10.: item.label.text+="  ·  %d s"%ceili(item.entry.remaining)
		item.orb.position.y=.64+.09*sin(Time.get_ticks_msec()*.003)
	if expired: spells.save_book()
	if hero.body.hp<=0:
		hero.respawn_in-=delta
		if hero.respawn_in<=0.:
			hero.position=spawn_at
			hero.body.revive()
			hero.visible=true
			hero.velocity=Vector3.ZERO
			started=false

func defeat(enemy):
	enemies.erase(enemy)
	var entry={"code":enemy.skills[rng.randi_range(0,1)].code,"position":enemy.global_position}
	entry.position.y=0.
	spells.loot.append(entry)
	show_drop(entry)
	spells.save_book()
	V.motes(self,entry.position+Vector3.UP,Color("ff9567"),1,44,1.8,.62)
	var index:int=enemy.number-1
	get_tree().create_timer(24.,false).timeout.connect(spawn_enemy.bind(index))

func show_drop(entry):
	entry.remaining=entry.get("remaining",60.)
	var g=DNA.decode(entry.code)
	var node:=Node3D.new()
	add_child(node)
	node.position=entry.position
	V.glyph(node,V.SEAL,Vector3.UP*.045,1.65,g.color,true,.6)
	var orb=V.glyph(node,V.STAR,Vector3.UP*.64,.96,g.color,false,1.4,0.,1.,.55)
	var pillar=V.glyph(node,V.FLAME,Vector3.UP*.54,.84,g.color,false,1.6,.12,.86,.3)
	pillar.scale.y=1.18
	var label:=Label3D.new()
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size=.0038
	label.font_size=40
	label.outline_size=12
	label.position.y=1.24
	label.modulate=g.color.lightened(.6)
	label.no_depth_test=true
	label.visibility_range_end=18.
	node.add_child(label)
	drops.append({"node":node,"label":label,"orb":orb,"name":g.name,"entry":entry})

func _unhandled_key_input(event):
	if not event.pressed or event.echo or event.keycode!=KEY_E or spells.bar.opened or hero.body.hp<=0:return
	var collected:=false
	for item in drops.duplicate():
		if hero.position.distance_to(item.node.position)>=3.2: continue
		collected=true
		if not item.entry.code in spells.codes: spells.codes.append(item.entry.code)
		spells.loot.erase(item.entry)
		item.node.queue_free()
		drops.erase(item)
		spells.bar.notice=item.name+"    •    Tab para equipar"
		spells.bar.notice_time=3.
	if collected:
		spells.save_book()
		get_viewport().set_input_as_handled()

func player_defeated():
	hero.respawn_in=3.
	hero.visible=false
	hero.spells.interrupt()
	for attack in get_tree().get_nodes_in_group("hostile_spells"): attack.queue_free()
	for enemy in enemies: enemy.retreat()



