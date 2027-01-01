extends Node3D

const V=preload("res://vfx/visuals.gd")
const COLORS={"vigor":"ffe67b","maldição":"c7c9cc","corrupção":"9c9fa3","fogo":"ff6526","lava":"ff481b","meteoro":"ff9944","gelo":"83eaff","granizo":"a6cfff","neve":"edfaff","lama":"b06d32","cinza":"ad9c91","água":"20bbff","pulso":"43fdbe","luz":"ffed77","plasma":"fc70ff","choque":"bc87ff","terra":"e69856"}
var drift:=Vector3.ZERO
var active:Dictionary={}
var speed_factor:=1.
var exposure:=0.
var effect_text:=""
var emission:=Color.BLACK

func hurt(_amount:int):
	pass

func periodic_damage(state:Dictionary):
	hurt(state.value)

func clear_effects():
	for state in active.values():
		state.fx.queue_free()
	active.clear()
	drift=Vector3.ZERO
	effect_text=""
	recalculate()

func apply_status(spec:Dictionary,source:Vector3):
	var element:String=spec.element
	var direction:=global_position-source
	direction.y=0
	if direction.is_zero_approx(): direction=Vector3.FORWARD
	var color:=Color(COLORS[element])
	if active.has(element):
		var old=active[element]
		old.left=maxf(old.left,spec.duration)
		old.value=maxi(old.value,spec.intensity)
		return
	var fx=Node3D.new()
	add_child(fx)
	active[element]={"left":spec.duration,"value":spec.intensity,"tick":.5,"fx":fx,"color":color,
		"duration":spec.duration,"direction":direction.normalized(),"phase":0.}
	match element:
		"gelo","granizo":
			for i in 7:
				var d:=Vector3(cos(i*TAU/7.),0,sin(i*TAU/7.))
				V.crystal(fx,d*.35-Vector3.UP*.19,1.15+.27*sin(i*4.),Vector3.UP+d*.31)
			V.glyph(fx,V.FROST,Vector3.ZERO,1.7,Color.WHITE,false,-.55,.07,.54)
		"lama","terra","cinza","neve":
			var form:int={"lama":12,"terra":14,"cinza":2,"neve":5}[element]
			var mud=V.material(preload("res://vfx/element.gdshader"),{"ground":true,"form":form,"tint":color})
			var disc=V.mesh(fx,V.quad,mud,Vector3.DOWN*1.11)
			disc.rotation.x=-PI/2
			disc.scale=Vector3.ONE*2.25
			for i in 3:
				V.glyph(fx,V.RING,Vector3.DOWN*(.69+i*.16),1.35+i*.21,color,true,1.,.22)
		"corrupção","maldição":
			for side in [-1,1]:
				V.black_flame(fx,Vector3(.32*side,-.69,0),.66,1.23,0.,0.,side*.35)
			if element=="maldição":V.glyph(fx,V.SEAL,Vector3.ZERO,1.26,color,false,1.35)
		"fogo","lava","meteoro":
			for i in 3:
				V.glyph(fx,V.FIRE,Vector3((i-1)*.24,-.18+sin(i*3.)*.2,0),.84,color,false,2.+i,.16,.88)
			V.glyph(fx,V.SMOKE,Vector3.UP*.48,1.35,Color("654236"),false,1.,.12,.55)
		"água","pulso":
			for i in 3:
				var r=V.glyph(fx,V.RING,Vector3.ZERO,.85+i*.3,color,true,1.,.12)
				r.position=-direction.normalized()*.22*i
				r.quaternion=Quaternion(Vector3.BACK,direction.normalized())
			V.motes(self,Vector3.ZERO,color,1,44,1.75,.46)
		"luz","plasma","vigor":
			V.glyph(fx,V.SEAL,Vector3.ZERO,1.64,color,false,1.35)
			V.glyph(fx,V.STAR,Vector3.ZERO,1.,color,false,-1.)
		"choque":
			for i in 3:
				V.glyph(fx,V.ARC,Vector3.ZERO,2.,color,false,1.8+i,.13,.94)
	recalculate()

func recalculate():
	speed_factor=1.
	exposure=0.
	for k in active:
		var v:float=active[k].value*.01
		match k:
			"gelo","granizo":
				speed_factor=0.
				exposure=maxf(exposure,v)
			"luz","maldição": exposure=maxf(exposure,v)
			"plasma":
				exposure=maxf(exposure,v)
				speed_factor=minf(speed_factor,.8)
			"lava": speed_factor=minf(speed_factor,.75)
			"meteoro": exposure=maxf(exposure,.1)
			"cinza":
				speed_factor=minf(speed_factor,1.-v)
				exposure=maxf(exposure,.1)
			"lama","neve","choque","terra": speed_factor=minf(speed_factor,1.-v)

func advance_effects(delta:float) -> bool:
	var messages:=PackedStringArray()
	emission=Color.BLACK
	var pushed:=false
	for k in active.keys():
		var state:Dictionary=active[k]
		var dt=minf(delta,state.left)
		state.left-=dt
		state.phase+=dt
		var tint:Color=state.color
		if k in ["fogo","lava","meteoro","corrupção"]:
			state.tick-=dt
			if state.tick<.00001:
				state.tick+=.5
				periodic_damage(state)
				V.motes(self,Vector3.ZERO,tint,1,16,.84,.39)
		elif k in ["água","pulso"]:
			pushed=true
			var t:float=clampf(state.phase/state.duration,0.,1.)
			var prev:float=clampf((state.phase-dt)/state.duration,0.,1.)
			drift+=state.direction*state.value*.1*(t-prev)*(2.-prev-t)
		if state.left<.00001:
			state.fx.queue_free()
			active.erase(k)
			recalculate()
			continue
		emission+=tint*.35
		messages.append("%s %.1fs"%[str(k).capitalize(),state.left])

	effect_text="  ·  ".join(messages)
	return pushed
