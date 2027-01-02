extends RefCounted

# O único modelo necessário é o UAL (CC0). Compartilhe os clipes entre atores.
static var combat := AnimationLibrary.new()
static var air := AnimationLibrary.new()
static var falls := AnimationLibrary.new()
static var hits := AnimationLibrary.new()
const CLIPS=["Fire","Ice","Direct2H01","Lightning","Pulse","Summon","Bless","Hex"]
const SOURCES=["Direct1H01_R","Direct1H01_L","Direct2H01","Call1H01_L","Omni01","Summon","Bless","Hex"]
const HANDS=[["r"],["l"],["l","r"],["l"],["l","r"],["r"],["l","r"],["r"]]
static var casts:AnimationLibrary=preload("res://assets/spells/ual_casts.res")
static var movement := AnimationLibrary.new()

static func _static_init():
	var model=preload("res://assets/UAL.glb").instantiate()
	var ap:AnimationPlayer=model.get_node("AnimationPlayer")
	var lib=combat
	for n in ["Idle","Walk","Sprint","Jog_Fwd"]:
		var clip=ap.get_animation(n).duplicate(true)
		clip.set_meta("stride",3.5 if n=="Sprint" else 1.5)
		lib.add_animation(n,clip)
		movement.add_animation(n,clip)
	for d in ["Left","Right","Forward","Back"]:
		for gait in ["Walk","Run"]:
			var clip=ap.get_animation("Walk" if gait=="Walk" else "Jog_Fwd").duplicate(true)
			clip.set_meta("stride",1.55 if gait=="Walk" else 2.5)
			for t in range(clip.get_track_count()-1,-1,-1):
				if clip.track_get_type(t)!=Animation.TYPE_ROTATION_3D:clip.remove_track(t)
			lib.add_animation(gait+d,clip)
	lib.add_animation("Running",lib.get_animation("Sprint"))
	lib.add_animation("Hit",ap.get_animation("Hit_Chest"))
	for k in ["Jump","JumpRun","Land","LandRun","Roll","RollRun","RollBack"]:
		air.add_animation(k,ap.get_animation("Roll" if k.begins_with("Roll") else ("Jump_Land" if k.begins_with("Land") else "Jump_Start")))
	for k in ["Forward","Backward","Left","Right"]:falls.add_animation(k,ap.get_animation("Death01"))
	for d in ["Left","Right","Front","Back"]:
		for power in ["Light","Heavy"]:
			var a=Animation.new()
			a.length=.3
			var t=a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(t,"Rig:spine_02")
			a.rotation_track_insert_key(t,0.,Quaternion.IDENTITY)
			a.rotation_track_insert_key(t,.09,Quaternion(Vector3.RIGHT if d in ["Front","Back"] else Vector3.FORWARD,.32 if d in ["Front","Left"] else -.32))
			a.rotation_track_insert_key(t,.3,Quaternion.IDENTITY)
			hits.add_animation(power+d,a)
	model.free()
	# Prioriza os clipes locais sem exigir arquivos do Mixamo em um clone limpo.
	combat=local_library("combat_mix",combat).duplicate()
	air=local_library("acrobatics",air)
	falls=local_library("falls",falls)
	hits=local_library("reactions",hits)
	movement=local_library("movement",movement)
	# Mantém os movimentos locais e usa as conjurações UAL para os gestos de base.
	for i in CLIPS.size():
		if combat.has_animation(CLIPS[i]):combat.remove_animation(CLIPS[i])
		combat.add_animation(CLIPS[i],casts.get_animation(SOURCES[i]))
	for gesture in ["Surge","Channel","Ritual","Bestow","Reap"]:
		if not combat.has_animation(gesture):
			combat.add_animation(gesture,casts.get_animation("Omni01" if gesture=="Ritual" else "Direct2H01"))

static func local_library(key:String,fallback:AnimationLibrary)->AnimationLibrary:
	var path="res://assets/"+key+".res"
	if ResourceLoader.exists(path):return load(path)
	return fallback
