extends RefCounted

# O único modelo necessário é o UAL (CC0). Compartilhe os clipes entre atores.
static var combat := AnimationLibrary.new()
static var air := AnimationLibrary.new()
static var falls := AnimationLibrary.new()
static var hits := AnimationLibrary.new()
static var casts := AnimationLibrary.new()
static var movement := AnimationLibrary.new()

static func _static_init():
	var model=preload("res://assets/UAL.glb").instantiate()
	var ap:AnimationPlayer=model.get_node("AnimationPlayer")
	for name in ["Direct1H01_L","Direct1H01_R","Direct2H01","Omni01","Call1H01_L"]:
		var cast=ap.get_animation("Spell_Simple_Shoot").duplicate(true)
		cast.loop_mode=Animation.LOOP_NONE
		# O gesto precisa cobrir a preparação mais longa (feixe) e a recuperação.
		var duration=1.22 if name=="Direct2H01" else .98
		var factor=duration/cast.length
		for track in cast.get_track_count():
			for key in range(cast.track_get_key_count(track)-1,-1,-1):
				cast.track_set_key_time(track,key,cast.track_get_key_time(track,key)*factor)
		cast.length=duration
		casts.add_animation(name,cast)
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
	var mapping={"Fire":"Direct1H01_R","Ice":"Direct1H01_L","Lightning":"Call1H01_L","Pulse":"Omni01","Hex":"Direct1H01_R","Bless":"Omni01","Bestow":"Call1H01_L","Reap":"Direct2H01"}
	mapping["Direct2H01"]="Direct2H01"
	for k in mapping:
		lib.add_animation(k,casts.get_animation(mapping[k]))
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
