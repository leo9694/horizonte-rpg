extends PanelContainer
const D=preload("definition.gd")
var menu
var arena
var details=Label.new()
var level=SpinBox.new()
var column=VBoxContainer.new()
var spells=[]
var enabled=false
var lines=MeshInstance3D.new()
var ink=StandardMaterial3D.new()
var status=Label.new()

func build(parent):
	menu=parent
	arena=menu.world.get_node("Arena")
	menu.add_child(self)
	position=Vector2(143,90)
	custom_minimum_size.x=621
	var panel=StyleBoxFlat.new()
	panel.bg_color=Color("151326")
	panel.border_color=Color("c49c68")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(8)
	panel.set_content_margin_all(15)
	add_theme_stylebox_override("panel",panel)
	column.add_theme_constant_override("separation",9)
	add_child(column)
	var row=HBoxContainer.new()
	column.add_child(row)
	button(row,"Ir ao covil",travel)
	level.prefix="Nv."
	level.min_value=1
	level.max_value=99
	level.value=10
	row.add_child(level)
	button(row,"Gerar / reiniciar",restart)
	button(row,"Voltar ao mapa",hide)
	column.add_child(details)
	for i in 3:
		var bar=HBoxContainer.new()
		column.add_child(bar)
		var label=Label.new()
		label.text=["Direito superior","Direito inferior","Esquerdo"][i]
		label.custom_minimum_size.x=152
		bar.add_child(label)
		var choices=OptionButton.new()
		for j in 9:choices.add_item(D.DNA.FORMS[j][0])
		bar.add_child(choices)
		choices.item_selected.connect(equip.bind(i))
		spells.append(choices)
		button(bar,"Conjurar",cast.bind(i))
	row=HBoxContainer.new()
	column.add_child(row)
	for i in 3:button(row,"Fase %d"%(i+1),phase.bind(i))
	button(row,"Automática",phase.bind(-1))
	button(row,"Três magias",cast.bind(-1))
	for group in [["Repouso","Caminhar","Girar","Perseguir"],["Impacto","Atordoar","Morte","Introdução"]]:
		row=HBoxContainer.new()
		column.add_child(row)
		for key in group:button(row,key,preview.bind(key))
	row=HBoxContainer.new()
	column.add_child(row)
	button(row,"Articulações e alcance",wire)
	button(row,"Invulnerabilidade",god_mode)
	button(row,"Câmera livre",menu.free_view)
	hide()
	lines.mesh=ImmediateMesh.new()
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo=true
	ink.no_depth_test=true
	arena.add_child(lines)
	var layer=CanvasLayer.new()
	layer.layer=6
	menu.world.add_child(layer)
	layer.add_child(status)
	status.position=Vector2(20,192)
	status.add_theme_color_override("font_outline_color",Color.BLACK)
	status.add_theme_constant_override("outline_size",5)
	status.hide()

func button(box,text,action):
	var b=Button.new()
	b.text=text
	box.add_child(b)
	b.pressed.connect(action)

func current():
	return arena.boss if is_instance_valid(arena.boss) and not arena.boss_defeated else null

func travel():
	menu.world.teleport(18)
	menu.close()

func restart():
	arena.reset_boss()
	arena.boss_level=int(level.value)
	arena.boss_defeated=false
	var map_ui=menu.world.get_node("Minimap")
	map_ui.plan.queue_redraw()
	map_ui.full_plan.queue_redraw()
	travel()

func phase(i):
	if current():current().ai.override_phase=i

func equip(form,i):
	var b=current()
	if not b:return
	var g=D.gene(menu.world.dungeon_seed,i,form)
	b.genes[i]=g
	b.rig.arms[i].equip(g)

func cast(i):
	var b=current()
	if not b:return
	if b.state!=b.State.Battle:b.engage()
	b.ai.force=true
	if i>=0:
		b.ai.begin(b.rig.arms[i])
		b.ai.force=false
		b.ai.delay=2.6
	menu.close()

func preview(key):
	if key=="Introdução":
		restart()
		return
	var b=current()
	if not b:return
	if b.state!=b.State.Battle:b.engage()
	for arm in b.rig.arms:arm.enter(arm.State.Interrupted,.31)
	b.ai.remaining=3.
	b.ai.preview={"Caminhar":"Walk","Girar":"Turn","Perseguir":"Chase"}.get(key,"Idle")
	match key:
		"Impacto":b.react(100,Vector3.RIGHT)
		"Atordoar":b.stagger=1.6
		"Morte":b.body.hurt(b.body.hp)
	menu.close()

func god_mode():
	if current():current().god=not current().god

func wire():
	enabled=not enabled

func stroke(a,b,c):
	for p in [a,b]:
		lines.mesh.surface_set_color(c)
		lines.mesh.surface_add_vertex(p)

func _process(_dt):
	var b=current()
	var show_rig=enabled and b!=null and not menu.visible
	lines.visible=show_rig
	status.visible=show_rig
	if not is_visible_in_tree() and not show_rig:return
	if not b:
		details.text="Nível no seletor acima. Viaje ao covil para inspecionar Varkhoss."
		return
	var info="Varkhoss   ·   Nv. %d   ·   %d / %d PV   ·   %.2f m   ·   Invulnerável %s"%[b.level,b.body.hp,b.body.max_hp,D.height(),"sim" if b.god else "não"]
	info+="\n"+b.ai.tactics.decision
	for i in 3:
		var arm=b.rig.arms[i]
		spells[i].select(arm.spell.form)
		info+="\n%s   %s   %.2f s   ·   %d dano"%[arm.spell.short,arm.State.keys()[arm.state],arm.cooldown,arm.spell.damage]
	details.text=info
	status.text=info
	if not show_rig:return
	lines.mesh.clear_surfaces()
	lines.mesh.surface_begin(Mesh.PRIMITIVE_LINES,ink)
	for chain in b.rig.joints:
		for i in range(1,chain.size()):
			var p=chain[i].global_position
			stroke(chain[i-1].global_position,p,Color.CYAN)
			stroke(p-Vector3.RIGHT*.12,p+Vector3.RIGHT*.12,Color.WHITE)
	for arm in b.rig.arms:
		var p=arm.emitter.global_position
		var center=arm.socket.global_position
		stroke(p-Vector3.UP*.32,p+Vector3.UP*.32,arm.spell.color)
		for i in 32:
			stroke(center+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/32)*3.7,center+Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/32)*3.7,arm.spell.color)
	lines.mesh.surface_end()
