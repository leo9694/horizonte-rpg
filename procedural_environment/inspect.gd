extends CanvasLayer

# O painel não processa quadros durante a partida.
const VIEWS=["Panorama","Superior","Órbita","Livre","Jogador"]
const LEVELS=["LOW","MEDIUM","HIGH"]
var scene
var environment
var cam:Camera3D
var hud:Label
var bounds:MeshInstance3D
var mode=0
var part=0
var angle=0.
var last_mouse=0
var status=""
var lod=false
var timer=0.

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	layer=100
	scene=get_parent()
	environment=scene.get_node("Scenery")
	visible=false
	set_process(false)

func open_panel():
	if get_tree().paused:return
	last_mouse=Input.mouse_mode
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	get_tree().paused=true
	visible=true
	if not cam:
		cam=Camera3D.new()
		cam.near=.22
		cam.fov=48.
		add_child(cam)
		hud=Label.new()
		hud.position=Vector2(18,18)
		hud.add_theme_font_size_override("font_size",15)
		var bg=StyleBoxFlat.new()
		bg.bg_color=Color("071628e6")
		bg.set_content_margin_all(12)
		hud.add_theme_stylebox_override("normal",bg)
		add_child(hud)
		bounds=MeshInstance3D.new()
		var line=ImmediateMesh.new()
		line.surface_begin(Mesh.PRIMITIVE_LINES)
		for j in 128:
			for h in [.05,1.8]:
				for k in [j,j+1]:
					line.surface_add_vertex(Vector3(22*cos(k*TAU/128),h,22*sin(k*TAU/128)))
			if j%4==0:
				for h in [.05,1.8]:line.surface_add_vertex(Vector3(22*cos(j*TAU/128),h,22*sin(j*TAU/128)))
		line.surface_end()
		bounds.mesh=line
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=Color.CYAN
		bounds.material_override=mat
		add_child(bounds)
		bounds.hide()
	scene.get_node("Hero/Spells").bar.hide()
	select_view(0)
	set_process(true)
	timer=0.

func close_panel():
	visible=false
	set_process(false)
	bounds.hide()
	set_lod(false)
	get_viewport().debug_draw=Viewport.DEBUG_DRAW_DISABLED
	scene.get_node("Hero/Spells").bar.show()
	scene.get_node("Hero").camera.make_current()
	Input.mouse_mode=last_mouse
	get_tree().paused=false

func select_view(i):
	mode=i
	if mode==4:
		scene.get_node("Hero").camera.make_current()
		return
	cam.make_current()
	match mode:
		0:cam.look_at_from_position(Vector3(0,29,42),Vector3(0,0,-2))
		1:cam.look_at_from_position(Vector3(0,58,.01),Vector3.ZERO)
		3:cam.look_at_from_position(Vector3(0,6,12),Vector3(0,5,-24))

func set_lod(enabled):
	lod=enabled
	for group in environment.get_children():
		for obj in group.get_children():
			if not obj.has_meta("kind"):continue
			obj.material_overlay=null
			if enabled:
				var mat=StandardMaterial3D.new()
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color=Color(.12,.78,.97,.48) if group.name in ["mountains","falls"] else Color(.94,.56,.04,.44)
				obj.material_overlay=mat

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F8:
		if visible:close_panel()
		else:open_panel()
		get_viewport().set_input_as_handled()
		return
	if not visible:return
	get_viewport().set_input_as_handled()
	if mode==3 and event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		cam.rotation.y-=event.relative.x*.004
		cam.rotation.x=clampf(cam.rotation.x-event.relative.y*.004,-1.55,1.55)
	if not event is InputEventKey or not event.pressed or event.echo:return
	var dna=environment.dna
	var key=dna.PARTS[part]
	status=""
	match event.keycode:
		KEY_ESCAPE:close_panel()
		KEY_F7:
			close_panel()
			get_tree().change_scene_to_file.call_deferred("res://arena_match.tscn")
			return
		KEY_V:select_view((mode+1)%VIEWS.size())
		KEY_C:bounds.visible=not bounds.visible
		KEY_F:get_viewport().debug_draw=Viewport.DEBUG_DRAW_WIREFRAME if get_viewport().debug_draw==Viewport.DEBUG_DRAW_DISABLED else Viewport.DEBUG_DRAW_DISABLED
		KEY_L:set_lod(not lod)
		KEY_TAB:part=(part+1)%dna.PARTS.size()
		KEY_B:dna.lock(key)
		KEY_R:
			dna.renew(key)
			environment.generate(key)
		KEY_N:
			dna.renew()
			environment.generate()
		KEY_G:
			dna.quality=(dna.quality+1)%3
			environment.generate()
		KEY_HOME:
			environment.dna=environment.DNA.new()
			environment.generate()
		KEY_F5:
			status="Salvo" if ResourceSaver.save(dna,environment.SAVE)==OK else "Falha ao salvar"
		KEY_F6:
			if ResourceLoader.exists(environment.SAVE):
				environment.dna=ResourceLoader.load(environment.SAVE,"",ResourceLoader.CACHE_MODE_IGNORE)
				environment.generate()
			else:status="Nenhum preset salvo"
	if lod:set_lod(true)
	timer=0.

func _process(delta):
	if mode==2:
		angle+=delta*.24
		cam.look_at_from_position(Vector3(29*sin(angle),16,29*cos(angle)),Vector3(0,3,0))
	if mode==3:
		var move=Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_E))-int(Input.is_key_pressed(KEY_Q)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		cam.position+=cam.basis*move*delta*14.
	timer-=delta
	if timer>0:return
	timer=.25
	var dna=environment.dna
	var key=dna.PARTS[part]
	var fps=Engine.get_frames_per_second()
	hud.text="SOLAR SANCTUARY    ·    %s    ·    %s    ·    %d\n"%[VIEWS[mode],LEVELS[dna.quality],dna.world_seed]
	hud.text+="%d FPS   %.1f ms   %d objetos   %d triângulos   %d chamadas\n"%[fps,1000./maxi(1,fps),Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
	hud.text+="Vídeo %.1f MiB    Geração %d ms   %s %d ms %s\n"%[Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,environment.elapsed,key,environment.stats.get(key,0),"fixo" if dna.locks.has(key) else ""]
	hud.text+="V câmera    C limite   F aramado   L camadas   G qualidade\nTab componente   B fixar   R regenerar   N nova seed\nF5 salvar   F6 carregar   Home padrão   F8 voltar\nF7 iniciar nova partida na Arena Plana   "+status
	if mode==3:hud.text+="\nWASD mover   Q/E altura   Botão direito girar"
