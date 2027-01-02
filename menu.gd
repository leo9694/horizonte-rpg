extends Control

const ARENA = preload("res://arena_match.tscn")
const HERONS=preload("res://heron_match.tscn")
const GOLD=Color("d7b66b")
const PAPER=Color("fff1ce")
const OPTIONS=[Rect2(394,392,492,62),Rect2(394,466,492,62),Rect2(394,540,492,62),Rect2(508,612,264,42)]
var font=SystemFont.new()
var selected=0
var stick_ready=true
var loading=false
var pad=false

func _ready():
	preload("res://skill_icons.gd").prepare()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	font.font_names=PackedStringArray(["Georgia","Cambria","Times New Roman"])
	pad=not Input.get_connected_joypads().is_empty()

func _input(e):
	if loading:return
	var move=0
	var accept=false
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		pad=false
		for i in OPTIONS.size():
			if OPTIONS[i].has_point(e.position):
				selected=i
				accept=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed
	elif e is InputEventKey and e.pressed and not e.echo:
		pad=false
		if e.keycode in [KEY_UP,KEY_W]:move=-1
		elif e.keycode in [KEY_DOWN,KEY_S,KEY_TAB]:move=1
		accept=e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	elif e is InputEventJoypadButton and e.pressed:
		pad=true
		if e.button_index==JOY_BUTTON_DPAD_UP:move=-1
		elif e.button_index==JOY_BUTTON_DPAD_DOWN:move=1
		accept=e.button_index in [JOY_BUTTON_A,JOY_BUTTON_START]
	elif e is InputEventJoypadMotion and e.axis==JOY_AXIS_LEFT_Y:
		if absf(e.axis_value)<.25:stick_ready=true
		elif stick_ready and absf(e.axis_value)>.6:
			stick_ready=false
			pad=true
			move=1 if e.axis_value>0 else -1
	else:return
	selected=posmod(selected+move,OPTIONS.size())
	queue_redraw()
	if accept:
		get_viewport().set_input_as_handled()
		if selected==3:get_tree().quit()
		else:
			loading=true
			if selected in [1,2] and DisplayServer.get_name()!="headless":
				queue_redraw()
				await RenderingServer.frame_post_draw
			if selected==2:get_tree().change_scene_to_file("res://dungeon/vale.tscn")
			else:get_tree().change_scene_to_packed(HERONS if selected==1 else ARENA)

func label(y,title,px,tint):
	draw_string_outline(font,Vector2(0,y),title,HORIZONTAL_ALIGNMENT_CENTER,1280,px,5,Color("070809ac"))
	draw_string(font,Vector2(0,y),title,HORIZONTAL_ALIGNMENT_CENTER,1280,px,tint)

func diamond(p,r,tint):
	draw_colored_polygon([p+Vector2.UP*r,p+Vector2.RIGHT*r*.64,p+Vector2.DOWN*r,p+Vector2.LEFT*r*.64],tint)

func spire(x,y,w,h,color):
	draw_rect(Rect2(x-w*.5,y-h,w,h),color)
	draw_rect(Rect2(x-w*.63,y-h,w*1.26,8),color)
	draw_colored_polygon([Vector2(x-w*.66,y-h),Vector2(x,y-h-w*1.92),Vector2(x+w*.66,y-h)],color)
	for j in 3:
		draw_rect(Rect2(x-1.2,y-h+13+j*17,2.4,7),Color("e3ba673e"))

func _draw():
	var rng=RandomNumberGenerator.new()
	rng.seed=982
	var sun=Vector2(640,164)
	for y in range(0,720,3):
		var color=Color("080f1c").lerp(Color("465568"),smoothstep(0.,350.,y))
		draw_rect(Rect2(0,y,1280,3),color)
	for i in 420:
		var p=Vector2(rng.randf_range(0,1280),rng.randf_range(0,340))
		draw_circle(p,rng.randf_range(.4,1.35),Color(1.,.88,.65,rng.randf_range(.15,.75)))
	for i in range(100,0,-1):
		draw_circle(sun,83+i*3.3,Color(.95,.56,.18,.015*exp(-i*.026)))
	for r in [117,123,176,258,265]:
		draw_arc(sun,r,0,TAU,192,Color("efc27845"),1,true)
	for i in 120:
		var axis=Vector2.from_angle(i*TAU/120.)
		draw_line(sun+axis*85,sun+axis*(141 if i%5==0 else 108),Color("f8cc7b77"),1,true)
		if i%10==0:diamond(sun+axis*123,5,GOLD)
	draw_circle(sun,82,Color("ffe6a1"),true,-1,true)
	draw_circle(sun-Vector2(0,3),80,Color("121722"),true,-1,true)
	draw_arc(sun,65,0,TAU,128,Color("c9a45c70"),1,true)
	var hud=preload("res://ui/hud.png")
	var crest=PackedVector2Array()
	var uvs=PackedVector2Array()
	for i in 80:
		var d=Vector2.from_angle(TAU*i/80.)
		crest.append(sun+51.*d)
		uvs.append((Vector2(58,49)+d*35.5)/hud.get_size())
	draw_colored_polygon(crest,Color.WHITE,uvs,hud)
	draw_arc(sun,51,0,TAU,96,GOLD,1.5,true)
	for layer in 5:
		var points=PackedVector2Array([Vector2(0,720)])
		var shade=Color("303948").lerp(Color("080a10"),layer*.24)
		for x in range(0,1301,10):
			var hill=sin(x*.021+layer*5.)*20+sin(x*.043+layer)*9+sin(x*.009+layer*2.)*27
			var y=225+layer*64+hill+rng.randf_range(-9.,9.)+160*(1.-absf(x-640.)/640.)
			points.append(Vector2(x,y))
		points.append(Vector2(1300,720))
		draw_colored_polygon(points,shade)
		if layer==1 or layer==3:
			for side in [-1,1]:
				var x=640+side*(335+layer*48)
				for j in 7:
					spire(x+side*j*28,510,25+rng.randf()*19,170+rng.randf()*110-abs(j-3)*22,shade)
	for y in range(275,720,3):
		draw_rect(Rect2(0,y,1280,3),Color(.025,.025,.039,smoothstep(270.,680.,y)*.94))
	for x in [22,1258]:draw_line(Vector2(x,22),Vector2(x,698),Color("a9905666"))
	for y in [22,698]:
		draw_line(Vector2(22,y),Vector2(1258,y),Color("a9905666"))
		for x in [22,1258]:diamond(Vector2(x,y),7,GOLD)
	label(324,"H O R I Z O N T E",72,PAPER)
	label(370,"E S C O L H A   O   D E S T I N O",17,GOLD)
	for side in [-1,1]:
		draw_line(Vector2(640+side*143,363),Vector2(640+side*252,363),Color("ad915c"))
		diamond(Vector2(640+side*134,363),5,GOLD)
	for i in OPTIONS.size():
		var r=OPTIONS[i]
		var active=i==selected
		var tint=GOLD if active else Color("877653")
		draw_rect(r,Color("31271bed") if active else Color("0d0d12d9"))
		draw_rect(r,tint,false,1)
		if active:
			draw_rect(r.grow(-5),Color("b68e4c99"),false,1)
			for side in [-1,1]:diamond(r.get_center()+Vector2(side*(r.size.x*.5+11),0),8,GOLD)
	for i in 3:
		var y=OPTIONS[i].get_center().y
		label(y+9,["Arena Plana  3×3","Arena das Garças  3×3","Catacumbas do Vale Perdido"][i],27,PAPER if i==selected else Color("c3b89f"))
	label(641,"Sair do jogo",20,PAPER if selected==3 else Color("c3b89f"))
	if loading:label(682,"Preparando o cenário…",18,GOLD)
	else:
		var tip="A   Selecionar       ·       Direcional   Navegar" if pad else "Enter   Selecionar       ·       ↑ ↓   Navegar"
		if selected==2:tip+="       ·       F8   Mapa e ferramentas"
		label(682,tip,16,GOLD)
