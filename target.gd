extends "res://element_state.gd"
const MAX_HP=500
@onready var label := Label3D.new()
@onready var subtitle := Label3D.new()
var hp := MAX_HP
var hits := 0
@onready var reset := Timer.new()
var mobile:=false
var home:=Vector3.ZERO
var patrol:=0.
var flash:=0.
var mat:=StandardMaterial3D.new()

func _ready():
	add_to_group("magic_targets")
	home=position
	mat.albedo_color=Color("7642ce")
	mat.metallic=.45
	mat.emission_enabled=true
	for side in [-1,1]:
		var tip:=CylinderMesh.new()
		tip.top_radius=0
		tip.bottom_radius=.38
		tip.height=.68
		tip.radial_segments=5
		var node=V.mesh(self,tip,mat,Vector3.UP*side*.34)
		node.rotation.z=PI if side==-1 else 0.
	for text in [label,subtitle]:
		add_child(text)
		text.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		text.font_size=38
		text.outline_size=11
		text.pixel_size=.0037
	label.position.y=.95
	subtitle.position.y=1.25
	label.text="%d / %d"%[hp,MAX_HP]
	add_child(reset)
	reset.one_shot=true
	reset.timeout.connect(restore)

func take_damage(amount):
	hits+=1
	hurt(roundi(amount*(1.+exposure)))

func hurt(amount:int):
	hp=maxi(0,hp-amount)
	label.text="−%d   ·   %d / %d"%[amount,hp,MAX_HP]
	label.modulate=Color("ffde81")
	flash=.15
	reset.start(4.)

func _physics_process(delta):
	var pushed=advance_effects(delta)
	subtitle.text=effect_text
	subtitle.modulate=emission.lightened(.5)
	mat.emission=emission
	flash=maxf(0.,flash-delta)
	scale=Vector3.ONE*(1.+flash)
	if mobile: patrol+=delta*speed_factor*.86
	if not pushed: drift=drift.move_toward(Vector3.ZERO,delta*speed_factor*.72)
	position=home+Vector3.RIGHT*sin(patrol)*.68+get_parent_node_3d().global_basis.inverse()*drift

func restore():
	if not active.is_empty():
		reset.start(1.)
		return
	hp=MAX_HP
	label.text="%d / %d"%[hp,MAX_HP]
	label.modulate=Color.WHITE

