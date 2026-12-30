extends Control
var spells
var opened:=false
var confirming:=false
var page:=0
var selected:=0
var compare:=0
var notice:=""
var notice_time:=0.
var font_ui:=ThemeDB.fallback_font
const ROWS=8
const INK=Color("ecf2fa")
const MUTED=Color("a2b7ce")
const GOLD=Color("ffda88")

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS

func _input(event):
	if not opened or not get_tree().paused: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_TAB,KEY_ESCAPE]:
		close_book()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		click(event.position)
		get_viewport().set_input_as_handled()

func _process(delta):
	notice_time-=delta
	queue_redraw()

func _draw():
	var font := ThemeDB.fallback_font
	var center := size*0.5
	var life=spells.hero.body
	if life.hp<=0:
		draw_rect(Rect2(Vector2.ZERO,size),Color("240c17aa"))
		draw_string(font,center+Vector2(-center.x,-12),"Você caiu",HORIZONTAL_ALIGNMENT_CENTER,size.x,36,INK)
		draw_string(font,center+Vector2(-center.x,31),"Retorno em %d s"%ceili(spells.hero.respawn_in),HORIZONTAL_ALIGNMENT_CENTER,size.x,20,GOLD)
		return
	if not opened:
		box(Rect2(20,18,268,87),Color("111b2be9"),Color("3a485b"))
		label_hp(font,life)
		if life.impact>0:
			draw_rect(Rect2(Vector2.ZERO,size),Color(1.,.04,.03,life.impact*.35))
	var tint_aim := Color("5effcb") if spells.locked else Color.WHITE
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			draw_line(center+dir*5,center+dir*12,Color("122032aa"),4,true)
			draw_line(center+dir*5,center+dir*12,tint_aim,2,true)
		draw_circle(center,2,tint_aim)
	elif not opened:
		draw_string(font,Vector2(0,48),"Clique em uma magia para inspecionar ou no cenário para voltar",HORIZONTAL_ALIGNMENT_CENTER,size.x,18,Color.WHITE)
	if spells.casting and not spells.released and spells.charge>0.12:
		var col: Color = spells.COLORS[spells.slot]
		var anchor := center+Vector2(42,38)
		draw_rect(Rect2(anchor,Vector2(260,44)),Color("101e2bea"))
		var text := "%s   ×%d    %.1f / %.1f s" % [spells.NAMES[spells.slot],spells.power,floorf(spells.charge*10+0.0001)/10,spells.max_charge]
		if spells.current.base==5:
			var count=spells.DNA.summon_count(spells.power)*(3 if spells.current.role==-1 else 1)
			text="%d %s   ×%d    %.1f / %.1f s"%[count,"eco" if count==1 else "ecos",spells.power,spells.charge,spells.max_charge]
		draw_string(font,anchor+Vector2(0,22),text,HORIZONTAL_ALIGNMENT_CENTER,260,16,Color.WHITE)
		for i in 4:
			var at := anchor+Vector2(8+62*i,30)
			draw_rect(Rect2(at,Vector2(58,6)),Color("425165"))
			draw_rect(Rect2(at,Vector2(58*clampf(spells.charge*4./spells.max_charge-i,0,1),6)),col)
	if spells.reduced_effects:
		draw_string(font,Vector2(20,128),"F3  ·  Efeitos leves",HORIZONTAL_ALIGNMENT_LEFT,228,16,Color.WHITE)
	if spells.hero.sprinting:
		draw_string(font,Vector2(22,size.y-30),"»  Corrida",HORIZONTAL_ALIGNMENT_LEFT,150,18,Color.WHITE)
	var x := size.x*0.5-318.5
	var y := size.y-85
	for i in spells.slots.size():
		var tint = spells.COLORS[i]
		var active = spells.slot==i
		var cd = spells.remaining[i]
		var rect := Rect2(x+i*107,y,102,60)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("131d2ded") if not active else tint.darkened(0.7)
		style.set_corner_radius_all(8)
		style.border_color = tint
		style.set_border_width_all(2 if active else 0)
		draw_style_box(style,rect)
		var p := rect.position
		draw_string(font,p+Vector2(10,23),str(i+1),0,-1,17,tint)
		draw_string(font,p+Vector2(0,46),spells.NAMES[i],HORIZONTAL_ALIGNMENT_CENTER,102,13 if spells.equipped[i]>=5 else 16,Color.WHITE)
		if cd>0:
			draw_string(font,p+Vector2(40,22),"%.1f s"%cd,HORIZONTAL_ALIGNMENT_RIGHT,52,13,tint)
		else:
			draw_circle(p+Vector2(86,17),4,tint)
		draw_rect(Rect2(p+Vector2(7,55),Vector2(88*clampf(1-cd/spells.DELAYS[i],0,1),3)),tint)
	draw_string(font,Vector2(0,y-10),"Tab   Grimório      •      Esc   Cursor      •      T   Treino",HORIZONTAL_ALIGNMENT_CENTER,size.x,14,Color.WHITE)
	if notice_time>0 and not opened:
		draw_string_outline(font,Vector2(0,86),notice,HORIZONTAL_ALIGNMENT_CENTER,size.x,19,5,Color("122236"))
		draw_string(font,Vector2(0,86),notice,HORIZONTAL_ALIGNMENT_CENTER,size.x,19,GOLD)
	if opened: draw_book()

func notify_loot(count):
	notice="+"+str(count)+" no grimório    ·    Tab para equipar"
	notice_time=3.5

func show_book(code:int,index:int):
	opened=true
	if spells.hero.get_parent().has_node("Arena"): get_tree().paused=true
	selected=code
	compare=index
	page=(spells.codes.size()-1-spells.codes.find(code))/ROWS
	spells.queued=-1
	spells.hero.wants_mouse=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func close_book():
	if confirming:
		confirming=false
		return
	opened=false
	get_tree().paused=false
	spells.hero.wants_mouse=true
	spells.hero._capture()

func origin() -> Vector2:
	return Vector2(roundf(size.x*.5-475),roundf((size.y-106)*.5-242))

func box(rect:Rect2,bg:Color,edge:=Color.TRANSPARENT):
	var style=StyleBoxFlat.new()
	style.bg_color=bg
	style.border_color=edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	draw_style_box(style,rect)

func label(at:Vector2,value:String,px:int,tint:Color,width:=550.):
	draw_string(font_ui,origin()+at,value,HORIZONTAL_ALIGNMENT_LEFT,width,px,tint)

func draw_book():
	var o:=origin()
	var g=spells.DNA.decode(selected)
	draw_rect(Rect2(0,0,size.x,size.y-105),Color("08111c80"))
	box(Rect2(o,Vector2(950,484)),Color("101a2afc"),Color("496076"))
	label(Vector2(26,43),"Grimório",26,INK)
	label(Vector2(182,41),str(spells.codes.size())+" magias",15,MUTED)
	box(Rect2(o+Vector2(670,14),Vector2(150,36)),Color("3e2431"),Color("985561"))
	label(Vector2(685,38),"Zerar grimório",16,Color("ffc3b8"))
	label(Vector2(852,39),"Fechar  ×",16,INK)
	draw_line(o+Vector2(323,18),o+Vector2(323,464),Color("2b4059"))
	for row in ROWS:
		var idx=spells.codes.size()-1-page*ROWS-row
		if idx<0: break
		var gene=spells.DNA.decode(spells.codes[idx])
		var p:=Vector2(18,63+row*45)
		var chosen=selected==gene.code
		box(Rect2(o+p,Vector2(287,40)),Color("243954" if chosen else "17273b"),gene.color if chosen else Color.TRANSPARENT)
		draw_circle(o+p+Vector2(19,20),7,gene.color)
		if gene.extra>=0: draw_circle(o+p+Vector2(24,23),4,gene.accent)
		label(p+Vector2(36,26),gene.name,15,INK,243)
	label(Vector2(28,458),"‹ Anterior",15,MUTED)
	label(Vector2(140,458),"%d / %d"%[page+1,ceili(spells.codes.size()/float(ROWS))],15,INK)
	label(Vector2(226,458),"Mais ›",15,MUTED)
	var category="ORIGINAL"
	if g.has("partner"): category="FUSÃO DE VARIANTES"
	elif g.has("form") or g.get("role",-1)>=0: category="VARIANTE    /    "+spells.DNA.NAMES[g.base].to_upper()
	elif g.extra>=0: category="FUSÃO    /    "+spells.DNA.NAMES[g.base].to_upper()+"  +  "+spells.DNA.NAMES[g.extra].to_upper()
	label(Vector2(350,40),category,14,GOLD)
	label(Vector2(350,83),g.name,27,g.color)
	var line_y=118
	for line in spells.DNA.describe(g).split("\n"):
		label(Vector2(350,line_y),line,15,INK if line_y<168 else MUTED,580)
		line_y+=23 if line!="" else 9
	var old=spells.slots[compare]
	box(Rect2(o+Vector2(350,305),Vector2(572,62)),Color("1a2a40"))
	label(Vector2(365,330),"Tecla %d    ·    %s"%( [compare+1,old.name] ),16,old.color)
	label(Vector2(365,352),("Cura %d PV"%old.healing if old.get("role")==2 else ("Três ecos" if old.code==spells.DNA.INVOCATION else "Dano %d"%old.damage))+"    •    Recarga %.1f s    •    Canalização %.1f s"%[old.cooldown,old.channel],15,MUTED)
	label(Vector2(350,397),"Feche o grimório para concluir o gesto" if spells.casting else "Equipar na tecla",16,INK)
	for i in spells.slots.size():
		var p:=Vector2(350+96*i,411)
		var active=selected==spells.equipped[i]
		box(Rect2(o+p,Vector2(91,48)),g.color.darkened(.62) if active else Color("21364e"),g.color if active else Color("3c5874"))
		label(p+Vector2(7,30),str(i+1)+"   "+("Atual" if active else "Equipar"),15,INK)

	if confirming:
		draw_rect(Rect2(Vector2.ZERO,size),Color("040811cc"))
		var anchor=o+Vector2(191,122)
		box(Rect2(anchor,Vector2(568,232)),Color("172437"),Color("916369"))
		label(Vector2(222,166),"Zerar o grimório?",25,INK)
		label(Vector2(222,205),"As magias coletadas serão apagadas e as seis originais",17,INK)
		label(Vector2(222,230),"voltarão à barra. Os drops no chão serão mantidos.",17,INK)
		box(Rect2(o+Vector2(222,275),Vector2(220,50)),Color("243950"),MUTED)
		box(Rect2(o+Vector2(473,275),Vector2(255,50)),Color("953d41"),Color("ff9982"))
		label(Vector2(291,307),"Cancelar",17,INK)
		label(Vector2(519,307),"Apagar e restaurar",17,INK)

func click(pos:Vector2) -> bool:
	if confirming:
		var at=pos-origin()
		if Rect2(222,275,220,50).has_point(at): confirming=false
		if Rect2(473,275,255,50).has_point(at) and spells.reset_book():
			confirming=false
			show_book(0,0)
		return true
	for i in spells.slots.size():
		if Rect2(size.x*.5-318.5+i*107,size.y-85,102,60).has_point(pos):
			show_book(spells.equipped[i],i)
			return true
	if not opened: return false
	var p:=pos-origin()
	if Rect2(670,14,150,36).has_point(p) and not spells.casting:
		confirming=true
	elif Rect2(837,8,107,49).has_point(p):
		close_book()
	elif p.x>=18 and p.x<=305:
		if p.y>=430 and p.y<480:
			if p.x<125: page=maxi(0,page-1)
			if p.x>202: page=mini((spells.codes.size()-1)/ROWS,page+1)
		elif p.y>=63 and p.y<423:
			var idx=spells.codes.size()-1-page*ROWS-floori((p.y-63)/45)
			if idx>=0: selected=spells.codes[idx]
	elif not spells.casting:
		for i in spells.slots.size():
			if Rect2(350+i*96,411,91,48).has_point(p):
				compare=i
				var prev=spells.equipped.find(selected)
				if prev>=0 and prev!=i:
					spells.set_slot(prev,spells.equipped[i])
					var old_cd=spells.remaining[i]
					spells.remaining[i]=spells.remaining[prev]
					spells.remaining[prev]=old_cd
				spells.set_slot(i,selected)
				spells.save_book()
				break
	return true




func label_hp(font,life):
	draw_string(font,Vector2(34,42),"VIDA",HORIZONTAL_ALIGNMENT_LEFT,90,14,INK)
	draw_string(font,Vector2(116,42),"%d / %d"%[life.hp,life.max_hp],HORIZONTAL_ALIGNMENT_RIGHT,158,16,INK)
	draw_rect(Rect2(34,52,240,10),Color("4f2738"))
	draw_rect(Rect2(34,52,240.*life.hp/life.max_hp,10),Color("46cda5" if life.shield>0 else "ee5261"))
	var hero=spells.hero
	var ready:bool=hero.dash_cd<=.001
	var hint:="Pronta" if ready else "%.1f s"%hero.dash_cd
	if hero.dash_left>0. and not hero.leaping and hero.ROLL_TIME-hero.dash_left<=hero.DOUBLE_TAP: hint="2º toque"
	draw_string(font,Vector2(34,83),"ESPAÇO   Esquiva",HORIZONTAL_ALIGNMENT_LEFT,148,14,INK)
	draw_string(font,Vector2(184,83),hint,HORIZONTAL_ALIGNMENT_RIGHT,90,14,INK)
	draw_rect(Rect2(34,90,240,4),Color("33455c"))
	draw_rect(Rect2(34,90,240.*(1.-hero.dash_cd/hero.DASH_CD),4),Color("60dcff"))
	var status=life.effect_text
	if life.shield>0: status="Proteção  %.1f s"%life.shield
	if status!="":
		draw_string_outline(font,Vector2(24,130),status,HORIZONTAL_ALIGNMENT_LEFT,625,16,5,Color("102338"))
		draw_string(font,Vector2(24,130),status,HORIZONTAL_ALIGNMENT_LEFT,625,16,INK)

