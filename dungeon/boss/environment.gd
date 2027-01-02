extends Node3D
const V=preload("res://vfx/visuals.gd")
var wards=StaticBody3D.new()
var light=OmniLight3D.new()
var ritual
var hero
var active=false

func build(world,r):
	hero=world.hero
	add_child(wards)
	var mat=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("8630f457")
	for port in r.ports:
		var gate=CollisionShape3D.new()
		gate.shape=BoxShape3D.new()
		gate.shape.size=Vector3(r.radius*sin(port.half)*2.+.8,9.,.68)
		gate.position=port.end+Vector3.UP*4.4
		gate.rotation.y=-port.angle
		wards.add_child(gate)
		var mesh=MeshInstance3D.new()
		mesh.mesh=BoxMesh.new()
		mesh.mesh.size=gate.shape.size
		mesh.material_override=mat
		gate.add_child(mesh)
		var seal=V.glyph(gate,V.SEAL,Vector3.DOWN*1.1+Vector3.BACK*.4,6.,Color("d785ff"),false,.4,.04)
		seal.rotation.x=0.
	add_child(light)
	light.omni_range=26.
	light.shadow_enabled=false
	ritual=V.glyph(self,V.SEAL,r.pos+Vector3.UP*.084,r.radius*1.28,Color("ac6aff"),true,.058,.06,.42)
	lock(false)

func lock(enabled):
	active=enabled
	wards.collision_layer=1 if enabled else 0
	wards.visible=enabled
	ritual.visible=enabled
	if not enabled:
		hero.encounter_zoom=0.
		light.hide()

func illuminate(bot,level):
	light.visible=level>0
	light.light_energy=level*(2.5+.26*sin(bot.rig.clock*2.2))
	light.light_color=Color("9abaff").lerp(Color("e62cfa"),clampf(level-1.,0.,1.))
	light.position=bot.position+Vector3(3.,9.,4.)
	ritual.scale=Vector3.ONE*(1.+.024*sin(bot.rig.clock*level))
	if active:
		var distance=bot.position.distance_to(hero.position)
		hero.encounter_zoom=lerpf(hero.encounter_zoom,clampf(6.-distance*.16,1.5,4.6),.054)

func _exit_tree():
	if is_instance_valid(hero):hero.encounter_zoom=0.
