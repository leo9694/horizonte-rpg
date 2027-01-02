extends Node3D

const Audio=preload("res://spell_audio.gd")
const VOLUME={"passo":-18.,"corrida":-15.,"rolamento":-12.,"pulo":-14.,"pouso":-11.}
var clips:={}
var previous:={}
var rng:=RandomNumberGenerator.new()
var phase:=-1.
var gait:=""
var cooldown:=0.
const REAR_BUS=&"Passos atrás"
const HEARING_RANGE=26.
var listener:AudioListener3D
var friendly:=false

func spatialize(ear:AudioListener3D,ally:bool):
	listener=ear
	friendly=ally
	position.y=.18
	ensure_rear_bus()

static func ensure_rear_bus():
	if AudioServer.get_bus_index(REAR_BUS)<0:
		AudioServer.add_bus()
		var index=AudioServer.bus_count-1
		AudioServer.set_bus_name(index,REAR_BUS)
		var filter=AudioEffectLowPassFilter.new()
		filter.cutoff_hz=3400.
		AudioServer.add_bus_effect(index,filter)

func _ready():
	for cue in VOLUME:
		var samples=[]
		var count=4 if cue in ["passo","corrida"] else 1
		for i in count:
			var suffix=str(i) if count>1 else ""
			samples.append(load("res://audio/mov_"+cue+suffix+".wav"))
		clips[cue]=samples

func silence():
	for voice in get_children():
		voice.stop()
		voice.queue_free()
	phase=-1.
	gait=""

func directional_bus(source:Vector3)->StringName:
	return spatial_bus(listener,source)

static func spatial_bus(ear:AudioListener3D,source:Vector3)->StringName:
	var offset=(source-ear.global_position).slide(Vector3.UP)
	return REAR_BUS if offset.normalized().dot(ear.global_basis.z)>.25 else &"Master"

func play_cue(cue:String,trim:=0.):
	if Audio.muted:return
	var spatial=is_instance_valid(listener)
	if spatial and global_position.distance_squared_to(listener.global_position)>=HEARING_RANGE*HEARING_RANGE:return
	var samples:Array=clips[cue]
	var index=rng.randi_range(0,samples.size()-1)
	if index==previous.get(cue,-1):index=(index+1)%samples.size()
	previous[cue]=index
	var voice
	if spatial:
		voice=AudioStreamPlayer3D.new()
		voice.unit_size=6.
		voice.max_distance=HEARING_RANGE
		voice.panning_strength=1.15
		voice.attenuation_filter_db=-8.
		# Em estéreo, o timbre mais abafado distingue a retaguarda.
		voice.bus=directional_bus(global_position)
		trim+=-4. if friendly else 1.
	else:
		voice=AudioStreamPlayer.new()
	voice.stream=samples[index]
	voice.volume_db=VOLUME[cue]+trim
	if spatial:voice.max_db=voice.volume_db+3.
	voice.pitch_scale=rng.randf_range(.965,1.035)
	if spatial:voice.pitch_scale*=1.09 if friendly else .93
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func action(cue:String,trim:=0.):
	gait=""
	phase=-1.
	cooldown=.18
	play_cue(cue,trim)

func stride(delta:float,clip:String,player:AnimationPlayer,locked:bool,lock_phase:float,speed:float):
	cooldown=maxf(0.,cooldown-delta)
	if speed<.25 or clip not in ["Walk","Jog_Fwd","Sprint"]:
		gait=""
		phase=-1.
		return
	# Dois apoios por ciclo. Com mira travada as pernas usam a fase do modificador.
	var cycle=lock_phase if locked else player.current_animation_position/maxf(player.current_animation_length,.001)
	var contact=.31 if locked else (.34 if clip=="Sprint" else .01)
	var next=fposmod((cycle-contact)*2.,1.)
	var mode="lock" if locked else clip
	if mode!=gait:
		gait=mode
		phase=-1.
	if cooldown<=0. and ((phase<0. and next<.20) or (phase>=0. and next<phase-.45)):
		play_cue("corrida" if clip=="Sprint" else "passo",clampf((speed-4.)*1.2,-4.,0.))
		cooldown=.13
	phase=next
