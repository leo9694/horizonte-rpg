extends Control

const BOOK=preload("res://ui/book.png")
const HUD=preload("res://ui/hud.png")
const DNA=preload("res://skill_dna.gd")
const INK=Color("fff1cf")
const GOLD=Color("ecc776")
const DIM=Color("bda781")
const EDGE=Color("91713e")
const NIGHT=Color("14100d")
const COLUMNS=7
const PAGE_SIZE=COLUMNS*6
enum Tab { ALL, ATTACK, SUPPORT, FAVORITES, RECENT, FUSIONS }
enum Order { DAMAGE, COOLDOWN, CAST, NEWEST }
const CATEGORIES=["Todas","Ataque","Suporte","Favoritas","Recentes","Fusões"]
const ORDERS=["Maior dano","Menor recarga","Menor conjuração","Mais recentes"]
const ELEMENTS=["Todos","Fogo","Água","Gelo","Feixe","Trovão","Pulso","Luz","Escuridão"]
const SCHOOL_FILTER=[1,3,4,5,6,-1,7,8]
const RECENT_LIMIT=20
var element_filter:=0
var order:=Order.DAMAGE
var saved_order:=Order.DAMAGE
var axis_latched:={}
var glow:=0.0
var last_focus:=[]
const SIGILS=[
	["ff9052","M12 1C14 8 22 10 20 16Q19 21 13 22Q17 17 12 12Q12 16 8 18L9 22Q1 18 6 9L8 12Q12 8 12 1Z"],
	["64baff","M12 2C10 7 4 11 5 16A7 7 0 0 0 19 16C20 11 14 7 12 2ZM8 15Q8 18 11 19"],
	["a4edff","M12 1V23M9 3L12 6L15 3M9 21L12 18L15 21M2 6L22 18M2 18L22 6M3 10L7 9L6 5M18 19L17 15L21 14M3 14L7 15L6 19M18 5L17 9L21 10"],
	["ca9fff","M2 22L14 7L17 10ZM16 1V6L11 8L16 9L18 14L19 9L23 7L19 6L18 1ZM3 15L8 10M9 21L14 16"],
	["ffde78","M15 1L4 14H11L8 23L21 9H14Z"],
	["75e5bc","M1 12H6L9 6L12 19L15 9L18 12H23M6 6Q12 0 18 6M6 18Q12 24 18 18"],
	["fff1a0","M12 1L14 9L22 12L14 15L12 23L10 15L2 12L10 9ZM5 5L7 7M17 17L19 19M5 19L7 17M17 7L19 5"],
	["d9d4eb","M14 2A10 10 0 1 0 22 16A9 9 0 0 1 14 2ZM18 4L19 8L22 9L19 10L18 13L17 10L14 9L17 8Z"]
]
var sigils:Array[Texture2D]=[]
var counts:=PackedInt32Array()
var skill_icons=preload("res://skill_icons.gd").new()
const TALES=[
 "Na noite em que o último farol se apagou, uma aprendiz atravessou o vale levando uma brasa na palma da mão. Até hoje a chama se curva na direção de casa.",
 "Sob o lago imóvel ainda se ouvem os sinos da cidade submersa. Cada cristal guarda um instante daquela última badalada.",
 "O primeiro raio atravessou sete vitrais antes de tocar o chão. Os monges partiram o oitavo e guardaram a luz.",
 "No alto da torre, os sineiros aprenderam a chamar a tempestade. Nenhum deles voltou a ouvir a própria voz.",
 "Os guardiões da ponte fincaram os pés na pedra. Quando o exército chegou, o vale inteiro respirou com eles.",
 "Três viajantes juraram nunca deixar um companheiro para trás. A estrada desapareceu há séculos. O juramento ainda responde.",
 "Na primeira vigília, os feridos se reuniram sob o último raio do sol. Ao amanhecer, ninguém faltava.",
 "Os guardiões das criptas ouviram o chamado dos mortos e aprenderam a dar forma à sua fome."
]
var spells
var opened:=false
var confirming:=false
var choosing:=false
var history:=false
var category:=0
var page:=0
var selected:=0
var compare:=0
var notice:=""
var notice_time:=0.
var listing:Array[int]=[]
var genes:={}
var font_ui:=SystemFont.new()
var damage_font:=SystemFont.new()
var damage_hits:Array[Dictionary]=[]
const HIT_LIFETIME:=.88
const MERGE_TIME:=.23
var hover:=Vector2(-1,-1)
var focus_slot:=0
var vitals=ColorRect.new()
var gauges=ShaderMaterial.new()
var previous_level:=Vector3.ONE
var trailing_level:=Vector3.ONE
var hold:=Vector3.ZERO

func _ready():
	counts.resize(CATEGORIES.size())
	for sigil in SIGILS:
		var img=Image.new()
		img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 24 24"><path d="%s" stroke="#%s" fill="none" stroke-width="1.6" stroke-linejoin="round" stroke-linecap="round"/></svg>'%[sigil[1],sigil[0]])
		sigils.append(ImageTexture.create_from_image(img))
	process_mode=Node.PROCESS_MODE_ALWAYS
	pad_ui=not Input.get_connected_joypads().is_empty()
	vitals.name="Vitals"
	vitals.mouse_filter=Control.MOUSE_FILTER_IGNORE
	vitals.size=Vector2(510,106)
	gauges.shader=preload("res://vfx/vitals.gdshader")
	gauges.set_shader_parameter("insignia",HUD)
	vitals.material=gauges
	add_child(vitals)
	font_ui.font_names=PackedStringArray(["Georgia","Cambria","Times New Roman"])
	damage_font.font_names=font_ui.font_names
	damage_font.font_weight=700
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR

func update_vitals(delta:float):
	var hero=spells.hero
	var life=hero.body
	vitals.visible=not opened and not paused_menu and life.hp>0
	if life.hp<=0:
		hold=Vector3.ZERO
		previous_level=Vector3.ONE
		trailing_level=Vector3.ONE
	if not vitals.visible:return
	var charge=spells.charge/spells.max_charge if spells.casting and not spells.released else 0.
	var levels=Vector3(float(life.hp)/life.max_hp,charge,hero.stamina/hero.MAX_STAMINA).clamp(Vector3.ZERO,Vector3.ONE)
	for i in [0,2]:
		if levels[i]<previous_level[i]:hold[i]=.32 if i==0 else .15
		hold[i]=maxf(0.,hold[i]-delta)
		if hold[i]<=0.:trailing_level[i]=move_toward(trailing_level[i],levels[i],delta*1.25)
		trailing_level[i]=maxf(levels[i],trailing_level[i])
	previous_level=levels
	gauges.set_shader_parameter("level",levels)
	gauges.set_shader_parameter("trail",trailing_level)
	gauges.set_shader_parameter("divisions",hero.MAX_STAMINA/hero.ROLL_COST)

func _process(delta):
	update_vitals(delta)
	notice_time-=delta
	if not get_tree().paused:
		for i in range(damage_hits.size()-1,-1,-1):
			damage_hits[i].age+=delta
			if damage_hits[i].age>=HIT_LIFETIME:damage_hits.remove_at(i)
	if not opened:
		skill_icons.prepare_next(spells.codes)
		queue_redraw()
	else:
		var focus=[selected,category,element_filter,order,compare,choosing]
		if focus!=last_focus:
			last_focus=focus
			glow=1.
		if glow>0:
			glow=maxf(0.,glow-delta*4.)
			queue_redraw()

func gene(code):
	if not genes.has(code): genes[code]=DNA.decode(code)
	return genes[code]

func category_count():
	return CATEGORIES.size()-int(spells.arena_match)

func select_category(i:int):
	var next=posmod(i,category_count())
	if category!=next:
		if next==Tab.RECENT:
			saved_order=order
			order=Order.NEWEST
		elif category==Tab.RECENT:order=saved_order
	category=next
	selected=-1
	refresh()

func select_element(i:int):
	element_filter=posmod(i,ELEMENTS.size())
	selected=-1
	refresh()

func select_order(i:int):
	order=posmod(i,ORDERS.size())
	selected=-1
	refresh()

func category_rect(i:int)->Rect2:
	return Rect2(18,115+i*46,205,42)

func filter_rect(i:int)->Rect2:
	return Rect2(24,445+i*94,195,43)

func cast_time(g):
	return DNA.PREP[g.base]/g.speed

func refresh():
	listing.clear()
	counts.fill(0)
	var acquired=0
	for i in range(spells.codes.size()-1,-1,-1):
		var code=spells.codes[i]
		var g=gene(code)
		var collected=code not in spells.starters
		if collected:acquired+=1
		if element_filter==2:
			if g.get("status",{}).get("element","")!="água":continue
		elif element_filter and SCHOOL_FILTER[g.base]!=element_filter:continue
		var support=g.base==DNA.LIGHT or (g.base==5 and g.role==2)
		var tabs=[Tab.ALL,Tab.SUPPORT if support else Tab.ATTACK]
		if collected and acquired<=RECENT_LIMIT:tabs.append(Tab.RECENT)
		if code in spells.favorites:tabs.append(Tab.FAVORITES)
		if g.extra>=0:tabs.append(Tab.FUSIONS)
		for tab in tabs:counts[tab]+=1
		if category in tabs:listing.append(code)
	if order!=Order.NEWEST:
		listing.sort_custom(func(a,b):
			var x=gene(a)
			var y=gene(b)
			if order==Order.COOLDOWN and x.cooldown!=y.cooldown:return x.cooldown<y.cooldown
			if order==Order.CAST and cast_time(x)!=cast_time(y):return cast_time(x)<cast_time(y)
			return x.damage>y.damage if x.damage!=y.damage else a<b)
	if selected not in listing: selected=listing[0] if listing else -1
	page= maxi(0,listing.find(selected))/PAGE_SIZE
	queue_redraw()

func show_book(code:int,index:int):
	spells.hero.pad.cancel_b()
	opened=true
	if spells.hero.get_parent().has_node("Arena"): get_tree().paused=true
	selected=code
	compare=index
	category=0
	element_filter=0
	order=Order.DAMAGE
	axis_latched.clear()
	history=false
	choosing=false
	confirming=false
	spells.queued=-1
	spells.hero.wants_mouse=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	refresh()

func close_book():
	queue_redraw()
	if confirming or choosing:
		confirming=false
		choosing=false
		return
	opened=false
	get_tree().paused=false
	spells.hero.wants_mouse=true
	spells.hero._capture()

func favorite():
	if selected<0:return
	if selected in spells.favorites: spells.favorites.erase(selected)
	else: spells.favorites.append(selected)
	spells.save_book()
	refresh()

func choose_slot():
	choosing=selected>=0 and not spells.casting
	if choosing:history=false

func equip(i):
	if selected<0 or spells.casting:return
	var prev=spells.equipped.find(selected)
	if prev>=0 and prev!=i:
		spells.set_slot(prev,spells.equipped[i])
		var old_cd=spells.remaining[i]
		spells.remaining[i]=spells.remaining[prev]
		spells.remaining[prev]=old_cd
	spells.set_slot(i,selected)
	spells.save_book()
	compare=i
	focus_slot=i
	choosing=false

func turn(direction):
	var next=page+direction
	if next>=0 and next*PAGE_SIZE<listing.size():
		page=next
		selected=listing[page*PAGE_SIZE]

func _input(event):
	if (opened or paused_menu) and event is InputEventJoypadButton and event.pressed:
		menu_frame=Engine.get_physics_frames()
	if menu_input(event):
		get_viewport().set_input_as_handled()
		queue_redraw()
		return
	if not opened:return
	if event is InputEventMouseMotion:
		hover=event.position
		queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT: click(event.position)
		elif not choosing and not confirming:
			if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: turn(1)
			if event.button_index==MOUSE_BUTTON_WHEEL_UP: turn(-1)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k=event.keycode
		if k in [KEY_ESCAPE,KEY_TAB]: close_book()
		elif not confirming:
			if k>=KEY_1 and k<=KEY_5: equip(k-KEY_1)
			elif choosing:
				match k:
					KEY_LEFT:compare=posmod(compare-1,spells.slots.size())
					KEY_RIGHT:compare=(compare+1)%spells.slots.size()
					KEY_E,KEY_ENTER:equip(compare)
			else:
				match k:
					KEY_Q:select_element(element_filter-1)
					KEY_R:select_element(element_filter+1)
					KEY_O:select_order(order+1)
					KEY_C:compare=(compare+1)%spells.slots.size()
					KEY_F:favorite()
					KEY_E:choose_slot()
					KEY_H:history=not history
					KEY_UP:select_category(category-1)
					KEY_DOWN:select_category(category+1)
					KEY_LEFT:turn(-1)
					KEY_RIGHT:turn(1)
	else:return
	queue_redraw()
	get_viewport().set_input_as_handled()

func tile(i):
	return Rect2(256+(i%COLUMNS)*72,116+floori(float(i)/COLUMNS)*66,57,57)

func slot_rect(i):
	return Rect2(27+i*69,size.y-116,61,61)

func click(p:Vector2)->bool:
	if not opened:
		for i in spells.slots.size():
			if slot_rect(i).has_point(p):
				show_book(spells.equipped[i],i)
				return true
		return false
	queue_redraw()
	if confirming:
		if Rect2(383,390,232,48).has_point(p): confirming=false
		elif Rect2(649,390,244,48).has_point(p) and spells.reset_book():show_book(spells.equipped[0],0)
		return true
	for i in spells.slots.size():
		if equipped_rect(i).has_point(p):
			compare=i
			return true
	if choosing:
		if Rect2(797,608,207,55).has_point(p) or Rect2(25,654,130,48).has_point(p):equip(compare)
		elif Rect2(1017,608,220,55).has_point(p) or Rect2(292,653,140,50).has_point(p):choosing=false
		return true
	if Rect2(292,653,123,50).has_point(p):close_book()
	elif not spells.arena_match and Rect2(587,654,159,46).has_point(p) and not spells.casting:confirming=true
	elif Rect2(250,508,145,33).has_point(p):turn(-1)
	elif Rect2(586,508,160,33).has_point(p):turn(1)
	elif Rect2(797,608,207,55).has_point(p) or Rect2(25,654,122,48).has_point(p):
		choose_slot()
	elif Rect2(1017,608,220,55).has_point(p) or Rect2(148,654,140,48).has_point(p):favorite()
	elif Rect2(797,131,441,43).has_point(p):history=not history
	else:
		for i in 2:
			var area=filter_rect(i)
			if area.has_point(p):
				var step=-1 if p.x<area.get_center().x else 1
				if i==0:select_element(element_filter+step)
				else:select_order(order+step)
				return true
		for i in category_count():
			if category_rect(i).has_point(p):
				select_category(i)
				return true
		for i in mini(PAGE_SIZE,listing.size()-page*PAGE_SIZE):
			if tile(i).has_point(p):selected=listing[page*PAGE_SIZE+i]
	return true

func notify_loot(count):
	notice="+%d no grimório    ·    Tab para equipar"%count
	notice_time=3.5

func txt(x,y,value,px=18,color=INK,width=450,align=0,shadow=false):
	var at=Vector2(x,y)
	var s=str(value)
	while px>12 and font_ui.get_string_size(s,0,-1,px).x>width: px-=1
	if shadow:draw_string_outline(font_ui,at,s,align,width,px,5,Color("100b09cc"))
	draw_string(font_ui,at,s,align,width,px,color)

func region(src,dst,atlas=BOOK,tint=Color.WHITE):
	draw_texture_rect_region(atlas,dst,src,tint)

func line(x,y,w,c=EDGE):
	draw_line(Vector2(x,y),Vector2(x+w,y),c,1)

func frame(r,c=EDGE):
	draw_rect(r,c,false,1)
	for x in [r.position.x,r.end.x]:
		for y in [r.position.y,r.end.y]:
			var p=Vector2(x,y)
			var v=Vector2(1 if x==r.position.x else -1,1 if y==r.position.y else -1)
			draw_line(p+Vector2(12*v.x,0),p+Vector2(0,12*v.y),c,1,true)
			draw_circle(p+v*3,1.6,c)

func button(r,title,active=false):
	var lit=active or r.has_point(hover)
	draw_rect(r,Color("49341a") if lit else NIGHT)
	frame(r,GOLD if lit else EDGE)
	draw_rect(r.grow(-4),EDGE,false,1)
	txt(r.position.x,r.get_center().y+7,title,20,GOLD if lit else INK,r.size.x,1)

func icon(g,r,active=false):
	var tex=skill_icons.texture(g)
	if tex:draw_texture_rect(tex,r,false)
	draw_rect(r,GOLD if active else Color("574936"),false,2 if active else 1)
	if active:
		frame(r.grow(4),GOLD)

func _draw():
	if paused_menu:draw_pause()
	elif opened:draw_book()
	else:draw_hud()

func draw_categories():
	txt(32,100,"CATEGORIAS",14,DIM,125)
	txt(148,100,"LB / RB" if pad_ui else "↑ / ↓",14,DIM,62,2)
	for i in category_count():
		var r=category_rect(i)
		var active=i==category
		if active or (not pad_ui and r.has_point(hover)):
			draw_rect(r,Color("392e20") if active else Color("262018"))
		if active:draw_rect(Rect2(r.position,Vector2(3,r.size.y)),GOLD)
		txt(34,r.position.y+28,CATEGORIES[i],19,GOLD if active else INK,140)
		txt(172,r.position.y+27,counts[i],16,GOLD if active else DIM,37,2)
	line(32,402,176,Color("544632"))
	for i in 2:
		var r=filter_rect(i)
		var y=r.position.y
		var controls=["LT / RT","L3"] if pad_ui else ["Q / R","O"]
		txt(32,y-9,["ELEMENTO","ORDENAÇÃO"][i],14,DIM,123)
		txt(150,y-9,controls[i],14,DIM,60,2)
		if not pad_ui and r.has_point(hover):draw_rect(r,Color("262018"))
		txt(25,y+28,"‹",23,GOLD,20,1)
		txt(196,y+28,"›",23,GOLD,20,1)
		txt(46,y+28,ELEMENTS[element_filter] if i==0 else ORDERS[order],18,INK,149,1)
	var title="Todas as magias" if category==Tab.ALL else CATEGORIES[category]
	if category==Tab.RECENT:title="Últimas %d coletas"%RECENT_LIMIT
	txt(254,71,title,28,INK,300)
	if element_filter:
		draw_texture_rect(sigils[element_filter-1],Rect2(573,47,28,28),false)
		txt(612,69,ELEMENTS[element_filter],19,GOLD,135)
	line(254,91,490,Color("544632"))

func equipped_rect(i:int)->Rect2:
	return Rect2(395+i*73,554,56,56)

func slot_label(i:int)->String:
	return spells.hero.pad.LABELS[i] if pad_ui else str(i+1)

func draw_comparison():
	if choosing:draw_rect(Rect2(248,542,509,99),Color("30261b"))
	line(248,542,509,GOLD if choosing else Color("544632"))
	txt(259,575,"EQUIPADAS",17,GOLD,118,1)
	txt(259,599,("←  Escolher  →" if choosing else ("RS ↔  Comparar" if pad_ui else "C   Comparar")),16,INK,118,1)
	for i in spells.slots.size():
		var r=equipped_rect(i)
		var active=i==compare
		icon(spells.slots[i],r,active)
		if active:draw_rect(r,Color(1,.83,.49,.2*glow))
		elif not pad_ui and r.has_point(hover):frame(r.grow(2),INK)
		var tag=Rect2(r.position+Vector2(14,38),Vector2(28,19))
		draw_rect(tag,GOLD if active else NIGHT)
		frame(tag,GOLD if active else EDGE)
		txt(tag.position.x,tag.position.y+15,slot_label(i),15,NIGHT if active else INK,28,1)
	var prefix="Substituir " if choosing else ""
	if selected in spells.equipped and choosing:prefix="Trocar com "
	if selected==spells.equipped[compare]:prefix="Já equipada em "
	txt(255,635,prefix+slot_label(compare)+"   ·   "+spells.slots[compare].name.get_slice(" · ",0),17,GOLD,493,1)

func draw_book():
	draw_rect(Rect2(Vector2.ZERO,size),NIGHT)
	region(Rect2(45,33,118,88),Rect2(25,28,55,41))
	txt(86,59,"Grimório",29,INK,134)
	draw_rect(Rect2(775,20,485,621),Color("1e1a16"))
	draw_line(Vector2(231,36),Vector2(231,625),Color("544632"))
	line(30,645,1220,Color("544632"))
	draw_categories()
	draw_comparison()
	for i in mini(PAGE_SIZE,listing.size()-page*PAGE_SIZE):
		var code=listing[page*PAGE_SIZE+i]
		var r=tile(i)
		var item=gene(code)
		icon(item,r,code==selected)
		if code==selected and glow>0:
			draw_rect(r,Color(1,.83,.49,.18*glow))
			draw_rect(r.grow(4+glow*3),Color(1,.83,.49,glow*.65),false,1.5)
		if r.has_point(hover):draw_rect(r.grow(2),INK,false,1)
		if code in spells.favorites:region(Rect2(61,569,43,40),Rect2(r.position+Vector2(2,2),Vector2(16,16)))
		if code in spells.equipped:
			draw_rect(Rect2(r.position+Vector2(15,54),Vector2(27,3)),GOLD)
	if listing:
		if listing.size()>PAGE_SIZE:
			if page>0:txt(254,531,"‹  Anterior",16,DIM)
			txt(246,531,("RS ↕    %d / %d" if pad_ui else "%d / %d")%[page+1,ceili(float(listing.size())/PAGE_SIZE)],16,DIM,504,1)
			if (page+1)*PAGE_SIZE<listing.size():txt(600,531,"Próxima  ›",16,DIM,144,2)
		details(gene(selected))
	else:
		txt(245,300,"Nenhuma magia encontrada",22,INK,500,1)
		var hint="Troque o elemento ou a categoria"
		if not element_filter:
			if category==Tab.FAVORITES:hint="Use %s para favoritar uma magia"%("X" if pad_ui else "F")
			elif category==Tab.RECENT:hint="As próximas coletas aparecerão aqui"
		txt(245,337,hint,17,DIM,500,1)
	if choosing:
		txt(32,685,"A    Confirmar                       B    Cancelar" if pad_ui else "E    Confirmar                     Esc    Cancelar",17,GOLD,405)
		txt(445,685,"←   Escolher posição   →",17,INK,296,2)
		return
	for i in 3:
		var x=[33,158,303][i]
		draw_rect(Rect2(x,664,38,26),GOLD,false,1)
		txt(x,683,(["A","X","B"] if pad_ui else ["E","F","Esc"])[i],16,GOLD,38,1)
		txt(x+46,684,["Equipar","Remover ★" if selected in spells.favorites else "Favoritar","Voltar"][i],17)
	if not pad_ui and not spells.arena_match:txt(588,684,"Zerar grimório",15,DIM,150,2)
	if confirming: modal()

func modal():
	draw_rect(Rect2(Vector2.ZERO,size),Color("070502dc"))
	var bounds=Rect2(300,203,680,337)
	draw_rect(bounds,NIGHT)
	frame(bounds,GOLD)
	txt(320,267,"Zerar o grimório?",29,GOLD,640,1)
	txt(320,315,"As magias coletadas e os favoritos serão apagados.",19,INK,640,1)
	txt(320,345,"Nove magias serão sorteadas. Os orbes serão mantidos.",18,INK,640,1)
	button(Rect2(383,390,232,48),"Cancelar")
	button(Rect2(649,390,244,48),"Apagar e restaurar")

func paragraph(y,s,px=18,lines=3):
	draw_multiline_string(font_ui,Vector2(805,y),s,0,427,px,lines,INK)

# Nome, valor, formato, sentido da melhoria.
func attributes(g):
	var radius=g.radius if g.has("mechanics") else DNA.RADIUS[g.base]*g.area
	var rows=[
		["Dano por acerto",g.damage,"%d",1],
		["Raio",radius,"%.2f m",1],
		["Conjuração",cast_time(g),"%.2f s",-1],
		["Recarga",g.cooldown,"%.2f s",-1],
		["Carga máxima",g.channel,"%.1f s · 16×",-1]]
	if g.has("rite"):
		rows[4][2]="%.1f s · 2×"
		if g.get("aspect")==2:rows[0]=["Duração do vigor",g.duration,"%.2f s",1]
		elif g.rite==DNA.Rite.MIRACLE:rows[0]=["Cura por aliado",g.healing,"%d PV",1]
		elif g.rite==DNA.Rite.AEGIS:rows[0]=["Proteção",g.duration,"%.2f s",1]
	if g.base==5:
		rows[0]=["Ecos","3 a 15" if g.role==-1 else "1 a 5","%s",0]
		rows[1]=["Duração após agir","3 s" if g.role!=1 else "Até explodir","%s",0]
	return rows

func draw_stats(g):
	var current=attributes(spells.slots[compare])
	var candidate=attributes(g)
	for i in candidate.size():
		var row=candidate[i]
		var old=current[i]
		var y=345+i*29
		var value=(row[2]%row[1]).replace(".",",")
		var color=INK
		var marker=""
		if row[0]==old[0]:
			var before=(old[2]%old[1]).replace(".",",")
			txt(980,y,before,16,DIM,102,2)
			marker=""
			if row[3] and before!=value and row[2]==old[2]:
				var better=(row[1]-old[1])*row[3]>0
				color=Color("88e4a6") if better else Color("ff9382")
				marker="▲" if better else "▼"
		else:txt(980,y,"—",16,DIM,102,2)
		txt(806,y,row[0],17,INK,171)
		txt(1085,y,marker,14,color,32,1)
		txt(1118,y,value,17,color,111,2)


func details(g):
	var summon=g.base==5
	var kind="Invocação" if summon else "Ataque"
	var element="Ecos" if summon else ELEMENTS[SCHOOL_FILTER[g.base]]
	if g.base==DNA.LIGHT:kind="Suporte"
	if summon and g.role>=0:element=g.elements[g.role].capitalize()
	icon(g,Rect2(805,47,72,72))
	txt(898,77,g.name.get_slice(" · ",0),27,INK,334)
	txt(899,106,kind+"   ·   "+element,18,DIM,330)
	txt(805,160,"História" if history else "Descrição",20,GOLD,240)
	txt(1040,159,("Y" if pad_ui else "H")+("   Ver atributos" if history else "   Ver história"),16,DIM,188,2)
	line(805,172,424,Color("554736"))
	if history:
		paragraph(211,TALES[g.base],21,7)
		if g.extra>=0:paragraph(434,TALES[g.extra],18,6)
		txt(805,585,"DNA   %X"%g.code,15,DIM)
	else:
		var description=""
		var effects=[]
		if g.has("rite"):
			description=g.description
			effects.append(g.effect)
			if g.has("shape"):
				if g.reach>g.radius:effects.append("Alcance   ·   %.1f m"%g.reach)
				if g.pulses>1:effects.append("%d pulsos   ·   Intervalo de %.2f s"%[g.pulses,g.interval])
				if g.aspect in [4,5]:effects[0]+=" por %.2f s"%g.duration
		elif summon:
			description=["Convoca um trio de ecos. Cada estágio de carga traz mais um trio, até quinze aliados.","Um arcanista lança uma magia à distância.","O demolidor corre até o alvo e explode.","O curandeiro restaura a vida de quem o invocou."][g.role+1]
			if g.role<=0:effects.append("%s   ·   %d de dano"%[DNA.FORMS[g.payload.form][0],g.payload.damage])
			if g.role in [-1,1]:effects.append("Explosão   ·   %d de dano em %.1f m"%[g.damage,g.radius])
			if g.role in [-1,2]:effects.append("Cura   ·   %d PV"%g.healing)
		else:
			description=DNA.variant_text(g).get_slice("\n",0) if g.has("form") else DNA.EFFECTS[g.base]
			if g.has("form"):description+=" "+DNA.variant_text(g).get_slice("\n",1)
			else:description+=[" A carga aumenta a rajada e a explosão final."," A carga aumenta a rajada e a explosão final."," A carga aumenta o dano e a largura do feixe."," A carga repete a descarga no local escolhido."," A carga repete a onda ao seu redor."][g.base]
			effects.append(DNA.status_text(g.status))
		if g.extra>=0:
			effects.append("%s   ·   %d de dano (até 4×)"%[DNA.FORMS[g.partner.form][0] if g.has("partner") else DNA.NAMES[g.extra],g.bonus])
			if not summon:effects.append(DNA.status_text(g.partner.status if g.has("partner") else g.extra_status))
		if g.has("mechanics"):
			paragraph(202,description,17,3)
			txt(805,272,g.mechanics,16,DIM,426)
			effects.append(g.trigger_text)
		else:paragraph(202,description,16 if description.length()>118 else 18,4)
		txt(803,311,"Atributos",22,GOLD)
		txt(977,311,"Equipada · "+slot_label(compare),15,DIM,105,2)
		txt(1112,311,"Selecionada",15,GOLD,117,2)
		draw_stats(g)
		txt(803,505,"Efeitos",20,GOLD)
		for i in effects.size():
			var y=508+22*i if effects.size()>3 else 513+i*28
			txt(805,y+17,effects[i].replace(".",","),17,INK,425)
	if pad_ui:return
	if choosing:
		button(Rect2(797,608,207,55),"Equipar em "+slot_label(compare),true)
		button(Rect2(1017,608,220,55),"Cancelar")
		return
	button(Rect2(797,608,207,55),"Equipar" if not spells.casting else "Em conjuração")
	button(Rect2(1017,608,220,55),"Desfavoritar" if selected in spells.favorites else "Favoritar",selected in spells.favorites)

func damage_number(amount:int,enemy:Node3D):
	var id=enemy.get_instance_id()
	var point=enemy.global_position+Vector3.UP*1.55
	var side=1.
	for i in range(damage_hits.size()-1,-1,-1):
		var hit=damage_hits[i]
		if hit.id!=id:continue
		if hit.age<MERGE_TIME:
			hit.total+=amount
			hit.age=0.
			hit.point=point
			return
		side=-hit.side
		break
	damage_hits.append({"id":id,"point":point,"total":amount,"age":0.,"side":side})

func draw_damage(camera:Camera3D):
	var occupied:Array[Rect2]=[]
	for i in range(damage_hits.size()-1,-1,-1):
		var hit=damage_hits[i]
		if not camera.is_position_in_frustum(hit.point):continue
		var t:float=hit.age/HIT_LIFETIME
		var alpha=1.-smoothstep(.57,1.,t)
		var heavy=hit.total>=preload("res://hit_pose.gd").HEAVY_DAMAGE
		var px=roundi((34. if heavy else 27.)+6.*(1.-smoothstep(0.,.16,t)))
		var value=str(hit.total)
		var width=damage_font.get_string_size(value,0,-1,px).x
		var pos=camera.unproject_position(hit.point)
		var side:float=hit.side
		if pos.x>size.x-120.:side=-1.
		elif pos.x<120.:side=1.
		pos.x+=side*(40.+width*.5+22.*t)
		pos.y-=54.*(1.-pow(1.-t,2.))
		var box=Rect2(pos-Vector2(width*.5+4.,px*.5),Vector2(width+8.,px+5.))
		for other in occupied:
			if box.intersects(other):box.position.y=other.position.y-box.size.y-3.
		occupied.append(box)
		var at=(box.position+Vector2(4,px*.85)).round()
		var ink=Color("ffcf64") if heavy else Color("fff8e7")
		ink.a=alpha
		draw_string_outline(damage_font,at,value,0,-1,px,7,Color(.09,.035,.015,alpha*.94))
		draw_string(damage_font,at,value,0,-1,px,ink)

func draw_hud():
	var hero=spells.hero
	var life=hero.body
	var center=size*.5
	if life.hp<=0:
		draw_rect(Rect2(Vector2.ZERO,size),Color("240c17aa"))
		txt(0,145,"Você caiu",32,INK,size.x,1,true)
		txt(0,184,"Retorno em %d s"%ceili(hero.respawn_in),22,GOLD,size.x,1,true)
		return
	draw_damage(hero.camera)
	if life.impact>0:draw_rect(Rect2(Vector2.ZERO,size),Color(1,.04,.03,life.impact*.35))
	var charging=spells.casting and not spells.released
	var amount=spells.charge/spells.max_charge if charging else 0.
	txt(32,109,"Proteção  %.1f s"%life.shield if life.shield>0 else life.effect_text,17,INK,620,0,true)
	if spells.reduced_effects:txt(32,135,"F3  ·  Efeitos leves",15,INK,230,0,true)
	var arena=hero.get_parent().get_node_or_null("Arena")
	if arena and not hero.get_parent().get_meta("dungeon",false):
		var count=arena.allies.size()+int(life.hp>0)
		txt(size.x-282,46,"Seu time   %d / 3"%count,18,Color("8edfff"),127,2,true)
		txt(size.x-141,46,"Rivais   %d / %d"%[arena.enemies.size(),arena.SPAWNS.size()],18,Color("ffa590"),114,2,true)
		for ally in arena.allies:
			var y=51+ally.number*24
			txt(size.x-273,y,"Aliado %02d"%ally.number,15,INK,84,0,true)
			draw_rect(Rect2(size.x-180,y-10,150,8),NIGHT)
			draw_rect(Rect2(size.x-179,y-9,148.*ally.body.hp/ally.body.max_hp,6),Color("55bcf2"))
	if hero.pad.has_target():
		var target=hero.pad.target.body.global_position
		var rig=hero.pad.target.rig
		var chest=rig.find_bone("spine_03") if rig is Skeleton3D else -1
		if chest>=0:target=rig.to_global(rig.get_bone_global_pose(chest).origin)
		if not hero.camera.is_position_behind(target):
			var pos=hero.camera.unproject_position(target)
			draw_circle(pos,5.5,Color("0b172956"),true,-1,true)
			for i in range(8,2,-1):
				draw_circle(pos,i,Color(.43,.78,1.,.035+.025*(8-i)),true,-1,true)
			draw_circle(pos,2.3,Color("f4ffff"),true,-1,true)
			if not spells.locked:txt(0,49,"Fora de alcance",16,INK,size.x,1,true)
	elif Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			draw_line(center+dir*5,center+dir*14,Color("150e09ad"),4,true)
			draw_line(center+dir*5,center+dir*14,Color("74ffbd") if spells.locked else INK,2,true)
	else:txt(0,166,"Clique em uma magia para inspecionar ou no cenário para voltar",18,INK,size.x,1,true)
	if spells.slot>=0:focus_slot=spells.slot
	if spells.instant_ready:
		txt(31,size.y-165,"Esquiva perfeita  ·  Magia instantânea",19,Color("ffe092"),434,0,true)
	var title=spells.NAMES[focus_slot]
	if charging:
		title+=("  ×%.2f"%(DNA.rite_scale(spells.power))) if spells.current.has("rite") else "  ×%d"%spells.power
		if spells.current.base==5:title+="    %d ecos"%(DNA.summon_count(spells.power)*(3 if spells.current.role==-1 else 1))
	txt(31,size.y-132,title,21,INK,430,0,true)
	for i in spells.slots.size():
		var r=slot_rect(i)
		icon(spells.slots[i],r,i==focus_slot)
		if spells.instant_ready and spells.remaining[i]<=0.:
			draw_rect(r.grow(2),Color("ffdc83"),false,2.)
		var cd=spells.remaining[i]
		if cd>0:
			draw_rect(r,Color("080609b0"))
			draw_arc(r.get_center(),27,-PI/2,-PI/2+TAU*cd/spells.DELAYS[i],48,GOLD,2,true)
			txt(r.position.x,r.position.y+37,"%.1f"%cd,19,INK,61,1,true)
		elif charging and spells.slot==i:
			draw_arc(r.get_center(),35,-PI/2,-PI/2+TAU*amount,64,GOLD,3,true)
		txt(r.position.x,r.end.y+24,hero.pad.LABELS[i] if pad_ui else i+1,18,INK,61,1,true)
	draw_rect(Rect2(1085,635,173,43),Color("140e09ba"))
	line(1085,635,173)
	line(1085,678,173)
	region(Rect2(46,38,112,62),Rect2(1094,643,43,26))
	txt(1144,663,("View   ·   %d" if pad_ui else "Tab   ·   %d")%spells.codes.size(),18,INK,106,0,true)
	var flight_key="X" if pad_ui else "G"
	var hint="X   Voar" if pad_ui else "E   Decolar      F   Alternar voo"
	if hero.flight.flying:
		var controls="A / L3   Altura     B   Acelerar" if pad_ui else "Espaço/E   Subir     Ctrl/Q   Descer     Shift   Acelerar"
		if hero.flight.exhausted:controls="Solte B para acelerar de novo" if pad_ui else "Solte Shift para acelerar de novo"
		hint=flight_key+"   Cair     "+controls
	txt(460,size.y-45,hint,17,INK,590,1,true)
	if notice_time>0:txt(0,132,notice.replace("Tab","View") if pad_ui else notice,20,GOLD,size.x,1,true)

var menu_frame=-2

func gameplay_ready():
	return not opened and not paused_menu and Engine.get_physics_frames()>menu_frame+1

const PAUSE_ITEMS=["Continuar","Grimório","Sair do jogo"]
const MATCH_ITEMS=["Continuar","Grimório","Voltar ao menu","Sair do jogo"]
var leaving_match=false
const EXIT_ITEMS=["Cancelar","Confirmar saída"]
var exit_prompt=false
var paused_menu=false
var menu_index=0
var pad_ui=false
var menu_stick_ready=true
var previous_mouse=true

func pause_toggle():
	exit_prompt=false
	paused_menu=not paused_menu
	if paused_menu:
		menu_index=0
		previous_mouse=spells.hero.wants_mouse
		spells.hero.pad.cancel_b()
		spells.hero.wants_mouse=false
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		get_tree().paused=true
	else:
		get_tree().paused=opened
		spells.hero.wants_mouse=previous_mouse
		spells.hero._capture()
	queue_redraw()

func pause_items():
	if exit_prompt:return ["Cancelar","Voltar ao menu"] if leaving_match else EXIT_ITEMS
	return MATCH_ITEMS if spells.arena_match else PAUSE_ITEMS

func pause_rect(i):
	return Rect2(435,139+46*i,410,41)

func pause_back():
	if exit_prompt:
		exit_prompt=false
		menu_index=2 if leaving_match else pause_items().size()-1
	else:pause_toggle()

func pause_select():
	if exit_prompt:
		if menu_index==1 and leaving_match:
			get_tree().paused=false
			get_tree().change_scene_to_file.call_deferred("res://menu.tscn")
		elif menu_index==1:get_tree().quit()
		else:pause_back()
		return
	if menu_index>=2:
		leaving_match=spells.arena_match and menu_index==2
		exit_prompt=true
		menu_index=0
		return
	if menu_index==0:pause_toggle()
	elif menu_index==1 and spells.hero.body.hp>0:
		paused_menu=false
		show_book(-1,0)
		get_tree().paused=true

func draw_pause():
	draw_rect(Rect2(Vector2.ZERO,size),Color("0a0805bc"))
	var bounds=Rect2(346,73,588,574)
	draw_rect(bounds,NIGHT)
	frame(bounds,GOLD)
	txt(360,126,("Voltar ao menu?" if leaving_match else "Sair do jogo?") if exit_prompt else "Jogo pausado",34,GOLD,560,1)
	for i in pause_items().size():
		button(pause_rect(i),pause_items()[i],i==menu_index)
	if exit_prompt and spells.arena_match:txt(360,273,"A coleção desta partida será perdida.",18,INK,560,1)
	line(390,326,500)
	var labels=["Analógicos","R3","Direito com alvo","RB   LB   RT   LT   Y","B + direção","A","Coleta automática"]
	var actions=["Movimento e câmera","Travar ou soltar a mira","Trocar de inimigo","Magias 1 a 5   ·   Segure para carregar","Rolar (20 de stamina) ou segurar para correr","Pular","Passe sobre os orbes"]
	for i in labels.size():
		txt(380,355+31*i,labels[i],16,GOLD,176)
		txt(561,355+31*i,actions[i],17,INK,338,2)
	line(390,569,500)
	txt(360,612,"A   Selecionar        B   Voltar        Start   Continuar",17,DIM,560,1)

func navigate_pad(key):
	var dx=int(key==JOY_BUTTON_DPAD_RIGHT)-int(key==JOY_BUTTON_DPAD_LEFT)
	var dy=int(key==JOY_BUTTON_DPAD_DOWN)-int(key==JOY_BUTTON_DPAD_UP)
	if paused_menu:
		if dy:menu_index=posmod(menu_index+dy,pause_items().size())
		if key==JOY_BUTTON_A:pause_select()
		if key==JOY_BUTTON_B:pause_back()
		return
	if key in [JOY_BUTTON_B,JOY_BUTTON_BACK]:
		close_book()
	elif choosing:
		compare=posmod(compare+dx,spells.slots.size())
		if key==JOY_BUTTON_A:equip(compare)
	elif not confirming:
		if (dx or dy) and listing:
			var idx=clampi(listing.find(selected)+dx+COLUMNS*dy,0,listing.size()-1)
			if listing:
				selected=listing[idx]
				page=idx/PAGE_SIZE
		match key:
			JOY_BUTTON_A:choose_slot()
			JOY_BUTTON_LEFT_STICK:select_order(order+1)
			JOY_BUTTON_X:favorite()
			JOY_BUTTON_Y:history=not history
			JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER:
				select_category(category+(1 if key==JOY_BUTTON_RIGHT_SHOULDER else -1))

func menu_input(event):
	if event is InputEventJoypadMotion:
		if absf(event.axis_value)>.35:pad_ui=true
		if event.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT,JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y]:
			if absf(event.axis_value)<.28:axis_latched.erase(event.axis)
			elif opened and (not choosing or event.axis==JOY_AXIS_RIGHT_X) and not confirming and absf(event.axis_value)>.65 and not axis_latched.has(event.axis):
				axis_latched[event.axis]=true
				if event.axis==JOY_AXIS_RIGHT_Y:
					turn(int(signf(event.axis_value)))
				elif event.axis==JOY_AXIS_RIGHT_X:
					compare=posmod(compare+int(signf(event.axis_value)),spells.slots.size())
				else:select_element(element_filter+(1 if event.axis==JOY_AXIS_TRIGGER_RIGHT else -1))
		if (opened or paused_menu) and event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
			var axis=Input.get_vector("left","right","forward","back")
			if axis.length()<.25:menu_stick_ready=true
			elif menu_stick_ready and axis.length()>.58:
				menu_stick_ready=false
				if absf(axis.x)>absf(axis.y):navigate_pad(JOY_BUTTON_DPAD_RIGHT if axis.x>0 else JOY_BUTTON_DPAD_LEFT)
				else:navigate_pad(JOY_BUTTON_DPAD_DOWN if axis.y>0 else JOY_BUTTON_DPAD_UP)
		return opened or paused_menu
	if event is InputEventJoypadButton and event.pressed:
		pad_ui=true
		hover=Vector2(-1,-1)
		if event.button_index==JOY_BUTTON_START:
			if opened:close_book()
			else:pause_toggle()
		elif opened or paused_menu:navigate_pad(event.button_index)
		elif event.button_index==JOY_BUTTON_BACK and spells.hero.body.hp>0:show_book(-1,0)
		else:return false
		return true
	if event is InputEventKey or event is InputEventMouseButton:pad_ui=false
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_P and not opened:
		pause_toggle()
		return true
	if not paused_menu:return false
	if event is InputEventMouseMotion:hover=event.position
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:pause_back()
			KEY_UP,KEY_DOWN:menu_index=posmod(menu_index+(1 if event.keycode==KEY_DOWN else -1),pause_items().size())
			KEY_ENTER:pause_select()
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for i in pause_items().size():
			if pause_rect(i).has_point(event.position):
				menu_index=i
				pause_select()
	return true
