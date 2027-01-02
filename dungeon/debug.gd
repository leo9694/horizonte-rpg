extends CanvasLayer

var world
var map_view=Control.new()
var options=VBoxContainer.new()
var input=LineEdit.new()
var stats=Label.new()
var graph=false
var nav=false
var selected=-1
var saved_mouse
var live={}
var dirty=false
var metrics=Vector3.ZERO
const GOLD=Color("efd299")
const CENTER=Vector2(455,452)

func _ready():
	world=get_parent()
	process_mode=Node.PROCESS_MODE_ALWAYS
	layer=123
	hide()
	add_child(map_view)
	map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_view.draw.connect(draw_map)
	map_view.gui_input.connect(map_input)
	var lab=preload("boss/debug.gd").new()
	lab.build(self)
	var open_lab=Button.new()
	open_lab.text="Varkhoss"
	open_lab.position=Vector2(756,17)
	open_lab.pressed.connect(func():lab.visible=not lab.visible)
	add_child(open_lab)
	add_child(options)
	options.position=Vector2(929,29)
	options.custom_minimum_size.x=310
	label("CATACUMBAS    /    F8   fechar")
	var row=HBoxContainer.new()
	options.add_child(row)
	input.text=str(world.dungeon_seed)
	input.custom_minimum_size.x=104
	row.add_child(input)
	button("Sortear",func():input.text=str(randi_range(1,999999)),row)
	button("Gerar",generate,row)
	button("Câmera livre   ·   C para alternar",free_view)
	toggle("Grafo de conexões",false,func(v):graph=v;map_view.queue_redraw())
	toggle("Áreas navegáveis",false,func(v):nav=v;map_view.queue_redraw())
	toggle("Colisões 3D",false,wire)
	toggle("Decoração",true,func(v):live.decorate=v;dirty=true)
	toggle("Partículas e movimento",true,func(v):live.particles=v;dirty=true)
	for setting in [["density","Densidade",0.,1.6],["humidity","Umidade",-.5,.5],["damage","Deterioração",-.5,.5],["light","Exposição",.55,2.],["quality","Qualidade",0.,2.]]:
		slider(setting)
	button("Aplicar e reconstruir",generate)
	stats.add_theme_font_size_override("font_size",15)
	options.add_child(stats)
	set_process(false)

func label(title):
	var l=Label.new()
	l.text=title
	l.modulate=GOLD
	options.add_child(l)
	return l
func button(title,cb,parent=options):
	var b=Button.new()
	b.text=title
	b.pressed.connect(cb)
	parent.add_child(b)
func toggle(title,value,cb):
	var b=CheckBox.new()
	b.text=title
	b.button_pressed=value
	b.toggled.connect(cb)
	options.add_child(b)
func slider(s):
	var row=HBoxContainer.new()
	options.add_child(row)
	var l=Label.new()
	l.custom_minimum_size.x=160
	l.text=s[1]+"   "+str(world.cfg[s[0]])
	row.add_child(l)
	var bar=HSlider.new()
	bar.min_value=s[2]
	bar.max_value=s[3]
	bar.step=1 if s[0]=="quality" else .05
	bar.value=world.cfg[s[0]]
	bar.custom_minimum_size.x=141
	bar.value_changed.connect(func(v):
		live[s[0]]=int(v) if s[0]=="quality" else v
		l.text=s[1]+"   "+str(v)
		dirty=true)
	row.add_child(bar)
func wire(value):
	world.collision_view=value
	for data in world.loaded.values():
		if value:world.show_shapes(data.node)
		elif data.node.has_node("Wire"):data.node.get_node("Wire").queue_free()
func generate():
	if not input.text.is_valid_int():return
	world.cfg.merge(live,true)
	world.regenerate(input.text.to_int())
	dirty=false
	selected=-1
	map_view.queue_redraw()
func free_view():
	close()
	var flight=world.get_node("Flight")
	flight.start()
	flight.toggle_camera()
func close():
	get_tree().paused=false
	Input.mouse_mode=saved_mouse
	hide()
	set_process(false)

func _input(e):
	if not e is InputEventKey or not e.pressed or e.echo:return
	if e.keycode==KEY_F8 or (visible and e.keycode==KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		if visible:close()
		else:
			if world.get_node("Flight").active:world.get_node("Flight").finish()
			if get_tree().paused:return
			saved_mouse=Input.mouse_mode
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			metrics=Vector3(Engine.get_frames_per_second(),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			get_tree().paused=true
			show()
			map_view.queue_redraw()
			set_process(true)
	elif visible and e.keycode==KEY_F4:get_viewport().set_input_as_handled()

func _process(_dt):
	var total=0
	for s in world.loaded.values():total+=s.count
	stats.text="Último quadro em jogo\n%d FPS    ·    %d chamadas    ·    %d triângulos\n%d setores    ·    %d peças contabilizadas\nGeração inicial   %s   ·   %d salas\n%s"%[metrics.x,metrics.y,metrics.z,world.loaded.size(),total,"%.0f ms"%world.elapsed if world.elapsed else "em curso",world.map.rooms.size(),"Alterações por aplicar" if dirty else "Clique numa sala para viajar"]

func xy(p):return CENTER+Vector2(p.x,p.z)*1.96
func map_input(e):
	if not e is InputEventMouseMotion and not e is InputEventMouseButton:return
	selected=-1
	for r in world.map.rooms:
		if xy(r.pos).distance_to(e.position)<r.radius*1.96+5:
			selected=r.id
			if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
				world.teleport(selected)
				close()
			break
	map_view.queue_redraw()
func draw_map():
	var m=map_view
	var f=ThemeDB.fallback_font
	m.draw_rect(Rect2(0,0,1280,720),Color("0c0a19f9"))
	m.draw_rect(Rect2(906,0,374,720),Color("19192a"))
	m.draw_string(f,Vector2(43,42),"CATACUMBAS DO VALE PERDIDO    /    %d"%world.dungeon_seed,0,-1,21,GOLD)
	m.draw_circle(Vector2(645,347),139,Color("0b3655"))
	for e in world.map.links:
		var points=PackedVector2Array()
		if graph:points.append(xy(world.map.find_room(e.a).pos))
		for q in e.points:points.append(xy(q))
		if graph:points.append(xy(world.map.find_room(e.b).pos))
		var tint=Color("986a43") if e.kind=="wood" else Color("79728a")
		if e.kind=="shortcut":tint=Color("b489d0")
		if e.kind=="secret":tint=Color("63384f")
		m.draw_polyline(points,Color("67edba") if nav else tint,2. if graph else e.width*1.96,true)
	for r in world.map.rooms:
		var p=xy(r.pos)
		var c=Color("b69678").lerp(Color("279cbb"),r.wet)
		if r.id==18:c=Color("31cdb5")
		if r.name in ["Segredo","Tesouro"]:c=GOLD
		if r.name=="Miniboss":c=Color("d27463")
		var size=14 if graph else r.radius*1.96
		m.draw_circle(p,size,Color("63d9ab") if nav else c)
		if nav and world.navigation.has(r.id):
			for shape in world.navigation[r.id]:
				var pos=shape[0].origin
				var dim=shape[1]
				if not dim is Vector3:continue
				if pos.y-dim.y*.5>r.pos.y+1.78:continue
				var corners=PackedVector2Array()
				for d in [Vector3(-1,0,1),Vector3(1,0,1),Vector3(1,0,-1),Vector3(-1,0,-1)]:
					corners.append(xy(shape[0]*(dim*d*.5)))
				m.draw_colored_polygon(corners,Color("503d58"))
		m.draw_arc(p,size,0,TAU,40,Color.WHITE if selected==r.id else c.lightened(.27),3. if selected==r.id else 1.3,true)
		m.draw_string(f,p+Vector2(-15,5),str(r.id),HORIZONTAL_ALIGNMENT_CENTER,30,15,Color("100e22"))
	m.draw_circle(xy(world.hero.position),5,Color.WHITE)
	var caption="Oeste   ·   Necrópole            Leste   ·   Lago perdido            Norte   ·   Mausoléu"
	if selected>=0:
		var r=world.map.find_room(selected)
		caption="%02d     %s    /    %s      ·      %.1f m de diâmetro      ·      Cota %+.1f m"%[selected,r.name,r.region,r.diameter,r.pos.y]
	m.draw_string(f,Vector2(44,692),caption,0,-1,17,GOLD)
