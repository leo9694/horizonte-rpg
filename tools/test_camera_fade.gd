extends SceneTree
# Teste gráfico em um viewport isolado, executado com Vulkan.
func _initialize():call_deferred("run")

func sample(view,focus,x):
	RenderingServer.global_shader_parameter_set("hero_focus",focus)
	for i in 3:await RenderingServer.frame_post_draw
	var img=view.get_texture().get_image()
	var total=0.
	for u in range(x-16,x+16):
		for v in range(104,136):
			total+=img.get_pixel(u,v).r
	return total/1024.

func run():
	var view=SubViewport.new()
	view.size=Vector2i(400,240)
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var cam=Camera3D.new()
	cam.fov=53.
	view.add_child(cam)
	var bg=Environment.new()
	bg.background_mode=Environment.BG_COLOR
	bg.background_color=Color.WHITE
	bg.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED
	bg.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	cam.environment=bg
	var wall=MeshInstance3D.new()
	wall.mesh=QuadMesh.new()
	wall.mesh.size=Vector2(10,10)
	wall.position.z=-3.
	view.add_child(wall)
	var failures=0
	for shader in [preload("res://dungeon/wash.gdshader"),preload("res://procedural_environment/paint.gdshader")]:
		var mat=ShaderMaterial.new()
		mat.shader=shader
		wall.material_override=mat
		var focus=Vector4(0,0,-6,1)
		var center=await sample(view,focus,200)
		if shader==preload("res://dungeon/wash.gdshader"):
			RenderingServer.global_shader_parameter_set("dungeon_blocked",1.)
			var wide=await sample(view,focus,325)
			var left=await sample(view,focus,16)
			var right=await sample(view,focus,384)
			print("Extremos ",left," ",right)
			if minf(left,right)<.999:failures+=1
			RenderingServer.global_shader_parameter_set("dungeon_blocked",0.)
			print("Corredor bloqueado ",wide)
			if wide<.97 or center<.97:failures+=1
		var side=await sample(view,focus,350)
		var side_base=await sample(view,Vector4.ZERO,350)
		var behind=await sample(view,Vector4(0,0,-2,1),200)
		RenderingServer.global_shader_parameter_set("lock_focus",focus)
		var locked=await sample(view,Vector4(3.,0.,-6.,1.),200)
		RenderingServer.global_shader_parameter_set("lock_focus",Vector4.ZERO)
		var restored=await sample(view,Vector4.ZERO,200)
		print("Alvo travado ",locked)
		if shader==preload("res://dungeon/wash.gdshader") and locked<.999:failures+=1
		if locked-restored<.5:failures+=1
		print(shader.resource_path," centro ",center," lateral ",side," atrás ",behind," livre ",restored)
		# Cada material tem luminosidade própria, inclusive sem luz ambiente.
		if center-restored<.5 or absf(side-side_base)>.02 or absf(behind-restored)>.02:failures+=1
	print("Falhas ",failures)
	quit(failures)
