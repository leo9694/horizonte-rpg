extends Node3D

const NAMES=["chama","gelo","feixe","trovao","pulso","","luz","escuridao"]
const TRIM=[0.,-1.,-.5,-2.,1.,0.,-4.,0.]
static var muted:=false
var bank:={}
var recent:={}
var impacts:={}
var pending_hits:={}
var last_hits:={}
var charge_bank:={}
var charge_voice:AudioStreamPlayer
const CHARGE_RISE=[.31,.39,.46,.34,.24,0.,.29,.21]

func _ready():
	for name in NAMES:
		if name.is_empty():continue
		var clips=[]
		for i in 3:clips.append(load("res://audio/%s%d.wav"%[name,i]))
		bank[name]=clips
		charge_bank[name]=load("res://audio/carga_%s.wav"%name)
	for school in [0,1,2,3,4,7]:
		var hits=[]
		for i in 3:hits.append(load("res://audio/hit_%s%d.wav"%[NAMES[school],i]))
		impacts[school]=hits

func _input(event):
	if event is InputEventKey and event.keycode==KEY_F7 and event.pressed and not event.echo:
		muted=not muted
		if muted:
			var arena=get_parent()
			arena.projectiles.silence()
			arena.hero.movement_audio.silence()
			var bots=arena.get_node("Arena").enemies if arena.get_meta("dungeon",false) else arena.allies+arena.enemies
			for bot in bots:
				bot.movement_audio.silence()
				bot.charge_audio.stop()
		stop_charge()
		pending_hits.clear()
		for voice in get_children():
			voice.stop()
			voice.queue_free()

func hold(school:int,seconds:float,duration:float):
	# Toques rápidos não precisam de um segundo som antes do disparo.
	if muted or seconds<.12 or duration<=0. or school==5:return
	var clip=charge_bank[NAMES[school]]
	if charge_voice and charge_voice.stream!=clip:stop_charge()
	if not charge_voice:
		charge_voice=AudioStreamPlayer.new()
		charge_voice.stream=clip
		add_child(charge_voice)
	var t=clampf(seconds/duration,0.,1.)
	var onset=smoothstep(.12,.26,seconds)
	charge_voice.volume_db=linear_to_db(maxf(.0001,onset*lerpf(.044,.35,pow(t,1.35))))+TRIM[school]
	charge_voice.pitch_scale=.84+CHARGE_RISE[school]*t
	if not charge_voice.playing:charge_voice.play()

func stop_charge():
	if not charge_voice:return
	charge_voice.stop()
	charge_voice.queue_free()
	charge_voice=null

# Uma voz por combatente, independente dos limites de disparos e impactos.
func spatial_charge(actor,school:int,elapsed:float,hold_time:float):
	var voice:AudioStreamPlayer3D=actor.charge_audio
	if muted or school==5:
		voice.stop()
		return
	var clip=charge_bank[NAMES[school]]
	var progress=clampf(elapsed/hold_time,0.,1.)
	# A mira da IA para de acompanhar o alvo nos últimos 290 ms de carga.
	var warning=smoothstep(hold_time-.29,hold_time,elapsed)
	var threat=not actor.allied and actor.opponent==get_parent().hero and school!=6
	var base_db=-23. if actor.allied else (-14. if threat else -19.)
	voice.volume_db=base_db+TRIM[school]-8.*(1.-progress)+3.*warning
	voice.max_db=voice.volume_db+1.
	voice.pitch_scale=(.94 if actor.allied else .82)+CHARGE_RISE[school]*progress+.10*warning
	var bus_name=actor.movement_audio.directional_bus(voice.global_position)
	if voice.bus!=bus_name:voice.bus=bus_name
	if voice.stream!=clip:voice.stream=clip
	if not voice.playing:voice.play()

func cast(g:Dictionary,at:Vector3,power:int,player:bool,ally:=false):
	if muted or g.base==5:return
	var variant:int=g.get("aspect",g.get("rite",0)) if g.base==6 else g.get("pattern",0)
	var pitch=1.+float((int(g.code)%13)-6)*.007-.028*log(maxi(1,power))/log(2.)
	var level:float=TRIM[g.base]+minf(2.,log(maxi(1,power)))
	var count=0
	for v in get_children():
		if v!=charge_voice and not v.has_meta("impact") and not v.is_queued_for_deletion() and (v is AudioStreamPlayer)==player:count+=1
	var voice
	if player:
		if count>=2:return
		voice=AudioStreamPlayer.new()
		voice.volume_db=level-8.
	else:
		var now=Time.get_ticks_msec()
		if count>=4 or now-recent.get(g.base,-1000)<120:return
		recent[g.base]=now
		voice=AudioStreamPlayer3D.new()
		voice.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
		voice.max_distance=42.
		voice.panning_strength=.84
		voice.volume_db=level-(22. if ally else 17.)
	voice.stream=bank[NAMES[g.base]][variant]
	voice.pitch_scale=pitch
	add_child(voice)
	if not player:voice.global_position=at
	voice.finished.connect(voice.queue_free)
	voice.play()

func impact(school:int,amount:int,point:Vector3):
	if muted or amount<=0 or not impacts.has(school):return
	if pending_hits.is_empty():call_deferred("_flush_hits")
	if not pending_hits.has(school) or pending_hits[school].amount<amount:
		pending_hits[school]={"amount":amount,"point":point}

func _flush_hits():
	var hits=pending_hits
	pending_hits={}
	if muted or not is_inside_tree():return
	var order=hits.keys()
	order.sort_custom(func(a,b):return hits[a].amount>hits[b].amount)
	var voices=get_children().filter(func(v):return v.has_meta("impact") and not v.is_queued_for_deletion())
	var now=Time.get_ticks_msec()
	for school in order:
		var amount:int=hits[school].amount
		var tier=2 if amount>=60 else (1 if amount>=28 else 0)
		var last=last_hits.get(school)
		if last and now-last.time<105 and tier<=last.tier:continue
		if voices.size()>=3:
			voices.sort_custom(func(a,b):return a.get_meta("impact")<b.get_meta("impact"))
			if voices[0].get_meta("impact")>=amount:continue
			var weak=voices.pop_front()
			weak.stop()
			weak.queue_free()
		last_hits[school]={"time":now,"tier":tier}
		var voice=AudioStreamPlayer3D.new()
		voice.set_meta("impact",amount)
		voice.stream=impacts[school][tier]
		voice.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
		voice.panning_strength=.72
		voice.max_distance=64.
		voice.volume_db=[-13.,-10.,-7.][tier]+minf(0.,TRIM[school])
		voice.pitch_scale=lerpf(1.07,.89,clampf(float(amount)/100.,0.,1.))
		add_child(voice)
		voice.global_position=hits[school].point
		voice.finished.connect(voice.queue_free)
		voice.play()
		voices.append(voice)
