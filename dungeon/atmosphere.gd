extends Node3D
var mats=[]
var pool=[]
var sparks=[]
var env=Environment.new()
var sources=[]
var particles=[]
var settings
var pulse=0.
func setup(options):
	settings=options
	var noise=FastNoiseLite.new()
	noise.seed=1887
	noise.frequency=.041
	noise.fractal_octaves=5
	var image=noise.get_image(384,384)
	image.generate_mipmaps()
	var wash=ImageTexture.create_from_image(image)
	for mode in 8:
		var mat=ShaderMaterial.new()
		if mode==7:
			mat.shader=preload("contact.gdshader")
			mats.append(mat)
			continue
		mat.shader=preload("mist.gdshader") if mode==6 else preload("wash.gdshader")
		mat.set_shader_parameter("pigment",wash)
		if mode!=6:mat.set_shader_parameter("mode",mode)
		mats.append(mat)
	var world=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("211832")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("8a79c5")
	env.ambient_light_energy=.38
	env.fog_enabled=true
	env.fog_light_color=Color("281e4c")
	env.fog_light_energy=.44
	env.fog_density=.011
	env.fog_sky_affect=1.
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_white=3.
	env.glow_enabled=true
	env.glow_intensity=.86
	env.glow_bloom=.014
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-47,32,0)
	sun.light_color=Color("afc3ff")
	sun.light_energy=.31
	add_child(sun)
	for i in 12:
		var light=OmniLight3D.new()
		light.shadow_enabled=false
		light.omni_attenuation=1.05
		add_child(light)
		pool.append(light)
	for i in 8:
		var fx=CPUParticles3D.new()
		add_child(fx)
		fx.amount=26
		fx.lifetime=4.
		fx.preprocess=2.
		fx.local_coords=true
		fx.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
		fx.emission_box_extents=Vector3(1.75,.72,1.75)
		fx.initial_velocity_min=.09
		fx.initial_velocity_max=.38
		fx.direction=Vector3.UP
		fx.gravity=Vector3(0,.08,0)
		fx.spread=60.
		var mesh=QuadMesh.new()
		var mat=StandardMaterial3D.new()
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
		mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		var grad=Gradient.new()
		grad.set_color(0,Color.WHITE)
		grad.set_color(1,Color(1,1,1,0))
		var texture=GradientTexture2D.new()
		texture.gradient=grad
		texture.fill=GradientTexture2D.FILL_RADIAL
		texture.fill_from=Vector2(.5,.5)
		texture.fill_to=Vector2(1.,.5)
		mat.albedo_texture=texture
		mesh.material=mat
		fx.mesh=mesh
		sparks.append(fx)
	apply()

# Os focos decorativos permanecem estáveis ao cruzar o limite do pool móvel.
func lit_material(mode,spots):
	var mat=mats[mode].duplicate()
	var locations=PackedVector4Array()
	var colors=PackedVector4Array()
	for i in 12:
		if i>=spots.size():
			locations.append(Vector4.ZERO)
			colors.append(Vector4.ZERO)
			continue
		var s=spots[i]
		var p=s[0]
		var c=s[1].srgb_to_linear()
		var power=s[2]*(1.82 if c.r>c.b else 2.1)
		locations.append(Vector4(p.x,p.y,p.z,1./(s[3]*s[3])))
		colors.append(Vector4(c.r,c.g,c.b,1.)*power)
	mat.set_shader_parameter("lamps",locations)
	mat.set_shader_parameter("hues",colors)
	return mat

func apply():
	for mat in mats.slice(0,7):
		mat.set_shader_parameter("damp",settings.humidity)
		mat.set_shader_parameter("wear",settings.damage)
		mat.set_shader_parameter("animation",1. if settings.particles else 0.)
	env.tonemap_exposure=settings.light
func update(pos,loaded,dt):
	pulse+=dt
	env.fog_light_color=Color("311e4b").lerp(Color("11336b"),smoothstep(-25.,48.,pos.x))
	if pulse>.14:
		pulse=0.
		sources=[]
		particles=[]
		for item in loaded.values():
			for light in item.lights:
				if pos.distance_squared_to(light[0])<1156.:sources.append(light)
			for fx in item.effects:
				if pos.distance_squared_to(fx[0])<625.:particles.append(fx)
		var order=func(a,b):return a[0].distance_squared_to(pos)<b[0].distance_squared_to(pos)
		sources.sort_custom(order)
		particles.sort_custom(order)
		for i in sparks.size():
			var fx=sparks[i]
			fx.visible=settings.particles and i<particles.size() and i<4+settings.quality*2
			fx.emitting=fx.visible
			if not fx.visible:continue
			var info=particles[i]
			fx.position=info[0]
			fx.mesh.material.albedo_color=info[1]*Color(1.,1.,1.,.094 if info[2]==2 else .83)
			fx.mesh.size=Vector2(2.8,.58) if info[2]==2 else Vector2.ONE*.064
			fx.amount=9 if info[2]>=3 else 26
			fx.gravity=Vector3.UP*(.01 if info[2]==2 else .16)
			if info[2]>=3:
				fx.gravity=Vector3.DOWN*4.2
				fx.mesh.size=Vector2(.028,.17) if info[2]==3 else Vector2(.076,.081)
			fx.emission_box_extents=Vector3(.3,.23,.3) if info[2]==1 else Vector3(2.6,.18,2.6)
	for i in pool.size():
		var light=pool[i]
		light.visible=i<sources.size() and i<6+settings.quality*3
		if not light.visible:continue
		var s=sources[i]
		light.position=s[0]
		light.light_color=s[1]
		light.omni_range=s[3]
		light.light_energy=s[2]*1.65*(1.+.054*sin(Time.get_ticks_msec()*.006+s[0].x)*float(settings.particles))
