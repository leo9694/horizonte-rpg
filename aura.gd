extends Node3D
const V = preload("res://vfx/visuals.gd")
var light := OmniLight3D.new()
var veil := ColorRect.new()
var seal
var rim
var crown
var motes
var shards
var color:Color
var stage := 0

func add_black_fire():
	V.glyph(self,V.SMOKE,Vector3.UP*.055,2.2,Color("101116"),true,.62,.085,.77)
	for i in (3 if V.reduced else 6):
		var theta=i*TAU/(3. if V.reduced else 6.)
		V.black_flame(self,Vector3(cos(theta)*.62,.04,sin(theta)*.62),.72,.98,0.,0.,sin(theta)*.34)

func setup(tint:Color,local_player:=true):
	color=tint
	add_child(light)
	light.position.y=1.1
	light.light_color=tint
	light.omni_range=3.8
	motes=V.motes(self,Vector3.ZERO,color,0,96,1.2)
	shards=V.motes(self,Vector3.ZERO,color,3,22,0.83)
	seal=V.glyph(self,V.SEAL,Vector3.UP*.035,2.5,color,true,0.58)
	rim=V.glyph(self,V.RING,Vector3.UP*.055,2.6,color,true,0.,.16)
	crown=V.glyph(self,V.SEAL,Vector3.UP*.09,3.6,color,true,-.38)
	if not local_player:
		veil.free()
		veil=null
		update_charge(0.)
		return
	var layer:=CanvasLayer.new()
	layer.layer=-1
	add_child(layer)
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	veil.material=V.material(preload("res://vfx/focus.gdshader"),{"tint":color})
	layer.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	update_charge(0.)

func update_charge(seconds:float):
	var p:=seconds/4.
	var hit:=exp(-6.*fmod(seconds,1.))
	var tier:=floori(seconds+.00001)
	if tier>stage:
		stage=tier
		V.fade(V.glyph(self,V.WAVE,Vector3.UP*.09,.55,color,true),.46,6.+p*4.)
		V.motes(self,Vector3.UP*.12,color,1,32,1.4,.5)
		if tier==3: V.distortion(self,Vector3.UP*.09,1.,true,.55)
	light.light_energy=.25+p*1.6+hit*.45
	if veil: veil.material.set_shader_parameter("intensity",p*.43)
	motes.material_override.set_shader_parameter("phase",seconds)
	motes.material_override.set_shader_parameter("strength",p)
	motes.scale=Vector3.ONE*maxf(.01,p)
	motes.visible=seconds>.22
	shards.visible=seconds>=2.75
	shards.material_override.set_shader_parameter("phase",seconds)
	rim.visible=seconds>.4
	rim.scale=Vector3.ONE*(1.2+p*1.9+hit*.23)
	rim.material_override.set_shader_parameter("opacity",.28+p*.53)
	seal.visible=seconds>=1.
	seal.scale=Vector3.ONE*(1.55+p*1.46)
	crown.visible=seconds>=3.
	crown.scale=Vector3.ONE*(3.45+p*.85)
	crown.material_override.set_shader_parameter("opacity",.65)
