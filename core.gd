extends Node3D

const V=preload("res://vfx/visuals.gd")
var progress:=0
var pending: Array[int]=[]
@onready var title:=Label3D.new()
@onready var bundle:=Node3D.new()
@onready var body:=Node3D.new()
var gem:MeshInstance3D
@onready var loot_label:=Label3D.new()
var last_hit:=0
var flash_time:=0.
var rng:=RandomNumberGenerator.new()
@onready var hero=get_node("../Hero")
@onready var spells=hero.get_node("Spells")

func _ready():
	rng.randomize()
	add_to_group("magic_targets")
	add_child(body)
	for sign_y in [-1,1]:
		var cone=CylinderMesh.new()
		cone.top_radius=0
		cone.bottom_radius=.53
		cone.height=.89
		cone.radial_segments=6
		cone.rings=0
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color("198697" if sign_y==1 else "164269")
		mat.emission_enabled=true
		mat.emission=Color("053946")
		mat.metallic=.48
		mat.roughness=.23
		var tip=V.mesh(body,cone,mat,Vector3.UP*sign_y*.445)
		if sign_y<0: tip.rotation.z=PI
	V.glyph(self,V.SEAL,Vector3.DOWN*1.12,3.6,Color("5dffef"),true,.24)
	for side in [-1,1]:
		var ring=V.glyph(body,V.RING,Vector3.ZERO,1.94,Color("ffe6a1"),true)
		ring.rotate_z(.42*side)
	add_child(bundle)
	bundle.position=Vector3(0,-.65,1.65)
	var m=StandardMaterial3D.new()
	m.emission_enabled=true
	var geo=SphereMesh.new()
	geo.radius=.19
	geo.height=.38
	gem=V.mesh(bundle,geo,m,Vector3.ZERO)
	V.glyph(bundle,V.STAR,Vector3.ZERO,.83,Color.WHITE,false,1.)
	V.glyph(bundle,V.SEAL,Vector3.DOWN*.47,1.25,Color("fff2be"),true,-1.5)
	for label in [title,loot_label]:
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.outline_size=10
		label.font_size=40
		label.pixel_size=.0037
		label.modulate=Color("fff4cb")
	add_child(title)
	title.position.y=1.37
	bundle.add_child(loot_label)
	loot_label.position.y=.42
	restore()

func restore():
	pending.assign(spells.unclaimed)
	progress=spells.saved_progress
	refresh()

func refresh():
	title.text="NÚCLEO ARCANO\n%d / 50"%progress
	bundle.visible=not pending.is_empty()
	if bundle.visible:
		var gene=spells.DNA.decode(pending.back())
		gem.material_override.albedo_color=gene.color
		gem.material_override.emission=gene.color

func take_damage(amount):
	progress+=int(amount)
	last_hit=int(amount)
	flash_time=.22
	var before=pending.size()
	while progress>=50:
		progress-=50
		if spells.bag_step==0: spells.fusion_at=rng.randi_range(0,4)
		var hybrid=spells.bag_step==spells.fusion_at
		spells.bag_step=(spells.bag_step+1)%5
		var code=spells.DNA.roll_code(rng,hybrid)
		while code in pending or code in spells.codes:
			code=spells.DNA.roll_code(rng,hybrid)
		pending.append(code)
	if pending.size()>before:
		V.motes(self,Vector3.ZERO,Color("ffce69"),1,18,1.2,.46)
		var tw=bundle.create_tween()
		tw.tween_property(bundle,"scale",Vector3.ONE,.24).from(Vector3.ONE*.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	refresh()
	spells.unclaimed=pending.duplicate()
	spells.saved_progress=progress
	spells.schedule_save()

func _process(delta):
	body.rotation.y+=delta*.7
	flash_time=maxf(0,flash_time-delta)
	body.scale=Vector3.ONE*(1.+flash_time*.65)
	title.text="NÚCLEO ARCANO\n%d / 50"%progress+("   −%d"%last_hit if flash_time>0 else "")
	title.modulate=Color("ffac74") if flash_time>0 else Color("fff4cb")
	if pending.is_empty(): return
	gem.position.y=sin(Time.get_ticks_msec()*.003)*.075
	var near=hero.global_position.distance_to(bundle.global_position)<4.5
	loot_label.text=("%d magia%s"%[pending.size(),"" if pending.size()==1 else "s"])+("\n[E] Coletar" if near else "\nAproxime-se")

func _unhandled_key_input(event):
	if event.pressed and not event.echo and event.keycode==KEY_E and not spells.bar.opened and hero.global_position.distance_to(bundle.global_position)<4.5:
		collect()

func collect():
	if pending.is_empty():return
	var total=pending.size()
	spells.codes.append_array(pending)
	pending.clear()
	spells.unclaimed.clear()
	spells.save_book()
	refresh()
	spells.bar.notify_loot(total)




