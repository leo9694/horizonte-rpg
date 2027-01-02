extends Node3D
const DNA=preload("res://skill_dna.gd")
const V=preload("res://vfx/visuals.gd")
const ENEMY=preload("res://enemy.tscn")
const SPAWNS=[Vector3(-4,0,-6),Vector3(4.8,0,-6),Vector3(2.25,0,-11)]
const ALLY_SPAWNS=[Vector3(-3.8,0,3),Vector3(3.8,0,3)]
const RESPAWN_SECONDS:=6.
const RADIUS=22.
@onready var circular:bool=get_parent().get_meta("herons",false)

func outside(p:Vector3)->bool:
	if circular:return Vector2(p.x,p.z).length_squared()>RADIUS*RADIUS
	return absf(p.x)>96. or absf(p.z)>96.

func confine(p:Vector3)->Vector3:
	var xz=Vector2(p.x,p.z).limit_length(RADIUS)
	return Vector3(xz.x,p.y,xz.y)

var allies:=[]
var started:=false
var rng:=RandomNumberGenerator.new()
var drops:=[]
var enemies:=[]
@onready var feedback=preload("res://impact_feedback.gd").new()
@onready var sounds=preload("res://spell_audio.gd").new()
@onready var projectiles=preload("res://projectile_audio.gd").new()
var spawn_at:Vector3
@onready var hero=$"../Hero"
@onready var spells=hero.spells

func _ready():
	add_child(feedback)
	add_child(sounds)
	add_child(projectiles)
	rng.randomize()
	spawn_at=hero.position
	started=spells.arena_match
	# Resgata apenas recompensas já geradas pelo antigo núcleo em saves anteriores.
	if not spells.unclaimed.is_empty():
		for code in spells.unclaimed:
			if code not in spells.codes:spells.codes.append(code)
		spells.unclaimed.clear()
		spells.schedule_save()
	for i in SPAWNS.size(): spawn_enemy(i)
	for i in ALLY_SPAWNS.size(): spawn_enemy(i,true)
	for item in spells.loot: show_drop(item)

func spawn_enemy(i:int,allied:=false):
	var enemy=ENEMY.instantiate()
	enemy.arena=self
	enemy.number=i+1
	enemy.allied=allied
	enemy.position=ALLY_SPAWNS[i] if allied else SPAWNS[i]
	while enemy.skills.size()<2:
		var gene:=DNA.decode(DNA.roll_drop(rng))
		if not enemy.skills.is_empty() and gene.base==enemy.skills[0].base: continue
		if gene.code in spells.codes: continue
		enemy.skills.append(gene)
	add_child(enemy)
	if not allied:
		enemy.body.player_hit.connect(spells.bar.damage_number.bind(enemy))
		enemy.body.direct_player_hit.connect(feedback.register_hit)
		enemy.body.spell_impact.connect(sounds.impact)
	if allied:allies.append(enemy)
	else:enemies.append(enemy)
	return enemy

func _physics_process(delta):
	if not started and (Vector2(hero.velocity.x,hero.velocity.z).length_squared()>.05 or spells.casting): started=true
	var collected:=0
	var loot_changed:=false
	for i in range(drops.size()-1,-1,-1):
		var item=drops[i]
		item.entry.remaining-=delta
		if item.entry.remaining<=.00001:
			spells.loot.erase(item.entry)
			item.node.queue_free()
			drops.remove_at(i)
			loot_changed=true
			continue
		if hero.can_pick_up(item.node.global_position):
			if item.entry.code not in spells.codes:
				spells.codes.append(item.entry.code)
				collected+=1
				spells.bar.notice=item.name+"    •    Tab para equipar"
				spells.bar.notice_time=3.
			spells.loot.erase(item.entry)
			item.node.queue_free()
			drops.remove_at(i)
			loot_changed=true
			continue
		item.label.text=item.name
		if item.entry.remaining<=10.: item.label.text+="  ·  %d s"%ceili(item.entry.remaining)
		item.orb.position.y=.64+.09*sin(Time.get_ticks_msec()*.003)
	if loot_changed: spells.save_book()
	if collected>1:spells.bar.notify_loot(collected)
	if hero.body.hp<=0:
		hero.respawn_in-=delta
		if hero.respawn_in<=0.:
			hero.position=spawn_at
			hero.camera_rig.rotation.x=hero.previous_pitch
			hero.reset_physics_interpolation()
			hero.body.revive()
			hero.collision_layer=1
			hero.collision_mask=3
			hero.player.play("move/Idle",0.)
			hero.player.advance(0.)
			hero.visible=true
			hero.velocity=Vector3.ZERO


func defeat(enemy):
	var team=allies if enemy.allied else enemies
	if not team.has(enemy):return
	team.erase(enemy)
	if not enemy.allied and hero.pad.target==enemy:
		hero.pad.lock_nearest(hero)
	get_tree().create_timer(RESPAWN_SECONDS,false,true).timeout.connect(spawn_enemy.bind(enemy.number-1,enemy.allied))
	if enemy.allied:
		V.motes(self,enemy.position+Vector3.UP,Color("68cfff"),1,44,1.8,.62)
		return
	var entry={"code":enemy.skills[rng.randi_range(0,1)].code,"position":enemy.global_position}
	entry.position.y=0.
	enemy.anim.animation_finished.connect(_drop_after_death.bind(entry,enemy.rig),CONNECT_ONE_SHOT)

func _drop_after_death(clip:StringName,entry:Dictionary,rig:Skeleton3D):
	if clip!=&"death/Dying":
		if not preload("res://death_animation.gd").FALLS.has_animation(String(clip).get_file()):return
		var hips=rig.find_bone("pelvis")
		if hips>=0:
			if not get_parent().get_meta("dungeon",false):
				entry.position=rig.to_global(rig.get_bone_global_pose(hips).origin)
				entry.position.y=0.
	if circular:entry.position=confine(entry.position)
	spells.loot.append(entry)
	show_drop(entry)
	spells.save_book()
	V.motes(self,entry.position+Vector3.UP,Color("ff9567"),1,44,1.8,.62)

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
	if g.base==DNA.DARK:V.black_flame(node,Vector3.UP*.37,.95,1.46)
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

func player_defeated():
	hero.respawn_in=RESPAWN_SECONDS
	hero.player.animation_finished.connect(func(_clip):hero.hide(),CONNECT_ONE_SHOT)

# Distribui os duelos no início e permite que uma IA ajude outra após um abate.
func choose_target(bot):
	var rivals=enemies if bot.allied else allies+[hero]
	var team=allies if bot.allied else enemies
	var chosen=null
	var best=INF
	for rival in rivals:
		if not is_instance_valid(rival) or rival.body.hp<=0 or rival.body.shield>0:continue
		var cost=bot.global_position.distance_to(rival.global_position)
		if bot.opponent==rival:cost-=3.
		for mate in team:
			if mate!=bot and mate.opponent==rival:cost+=9.
		if cost<best:
			best=cost
			chosen=rival
	return chosen
