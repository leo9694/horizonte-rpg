extends Node3D

const SFX=preload("res://spell_audio.gd")
const LIMIT=6
const RANGE=25.
var clips={}
var flights={}
@onready var ear:AudioListener3D=get_parent().hero.get_node("Orbit/Listener")

func _ready():
	preload("res://movement_audio.gd").ensure_rear_bus()
	process_physics_priority=50
	for school in [0,1,3,6,7]:
		clips[school]=load("res://audio/voo_"+SFX.NAMES[school]+".wav")

static func track(projectile:Node3D,school:int,group:String):
	var world=projectile.get_tree().current_scene
	var arena=world if world.get_meta("dungeon",false) else world.get_node_or_null("Arena")
	if arena:arena.projectiles.follow(projectile,school,group)

func follow(projectile:Node3D,school:int,group:String):
	var id=projectile.get_instance_id()
	var offset=projectile.global_position-ear.global_position
	flights[id]={"node":projectile,"school":school,"group":group,"voice":null,
		"distance":offset.length(),"closing":0.,"age":0.,"priority":0.}
	projectile.tree_exiting.connect(finish.bind(id),CONNECT_ONE_SHOT)

func finish(id:int):
	if not flights.has(id):return
	_stop(flights[id])
	flights.erase(id)

func _stop(f):
	if f.voice:
		f.voice.stop()
		f.voice.queue_free()
		f.voice=null

func silence():
	for f in flights.values():_stop(f)

func _physics_process(delta):
	if flights.is_empty() or delta<=0.:return
	var audible=[]
	for f in flights.values():
		var distance=ear.global_position.distance_to(f.node.global_position)
		# Velocidade radial relativa ao jogador, inclusive em curvas e esquivas.
		var speed=clampf((f.distance-distance)/delta,-32.,32.)
		f.closing=lerpf(f.closing,speed,1.-exp(-36.*delta))
		f.distance=distance
		f.age+=delta
		if SFX.muted or distance>=RANGE or f.node.is_queued_for_deletion():
			_stop(f)
			continue
		var incoming=f.group=="hero_hitbox" and f.school!=6
		f.priority=distance-(6. if incoming else 0.)-clampf(f.closing*.15,-3.,3.)-(1.5 if f.voice else 0.)
		audible.append(f)
	audible.sort_custom(func(a,b):return a.priority<b.priority)
	var count=mini(audible.size(),LIMIT)
	for i in audible.size():
		var f=audible[i]
		if i>=LIMIT:
			_stop(f)
			continue
		var point:Vector3=f.node.global_position
		if not f.voice:
			var voice=AudioStreamPlayer3D.new()
			voice.stream=clips[f.school]
			voice.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
			voice.panning_strength=1.22
			add_child(voice)
			voice.global_position=point
			voice.reset_physics_interpolation()
			f.voice=voice
		var v:AudioStreamPlayer3D=f.voice
		v.global_position=point
		var bus_name=preload("res://movement_audio.gd").spatial_bus(ear,point)
		if v.bus!=bus_name:v.bus=bus_name
		var approach=clampf(f.closing/20.,-1.,1.)
		v.pitch_scale=1.+.19*approach
		var gain=1.-smoothstep(0.,RANGE,f.distance)
		gain*=.37+.63*(1.-smoothstep(0.,7.,f.distance))
		var level=-10. if f.group=="hero_hitbox" else (-17. if f.group=="magic_targets" else -20.)
		v.volume_db=level+approach*2.+linear_to_db(maxf(.0001,gain*smoothstep(0.,.08,f.age)/sqrt(float(count))))
		if not v.playing:v.play(fposmod(f.age+float(f.node.get_instance_id()%97)*.01,v.stream.get_length()))
