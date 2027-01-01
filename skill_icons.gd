extends RefCounted

const DNA=preload("res://skill_dna.gd")
const ATLAS=preload("res://ui/arcana.png")
const DEFAULT_FORM=[1,4,6,11,13,15,15,19]
const MAX_ICONS=192
const SIZE=80
var cache:Dictionary={}
var prepared_count:=0
static var plates:Array[Image]=[]

static func form_id(g:Dictionary)->int:
	if g.has("shape"):return 15+g.shape
	if g.has("rite"):return [15,18,19,20][g.rite]
	return g.get("form",DEFAULT_FORM[g.base])

static func prepare():
	if not plates.is_empty():return
	var sheet=ATLAS.get_image()
	var side=sheet.get_width()/6
	for i in 24:
		var plate=sheet.get_region(Rect2i(i%6*side+3,i/6*side+3,side-6,side-6))
		plate.resize(112,112,Image.INTERPOLATE_LANCZOS)
		plates.append(plate)

# Prepara no máximo uma aquisição por quadro, fora do menu.
func prepare_next(codes:Array[int]):
	prepared_count=mini(prepared_count,codes.size())
	if prepared_count>=codes.size():return
	var code=codes[prepared_count]
	prepared_count+=1
	if not cache.has(code):texture(DNA.decode(code))

func texture(g:Dictionary)->Texture2D:
	if cache.has(g.code):return cache[g.code]
	prepare()
	var img=paint(g)
	img.generate_mipmaps()
	if cache.size()>=MAX_ICONS:cache.erase(cache.keys()[0])
	var tex=ImageTexture.create_from_image(img)
	cache[g.code]=tex
	return tex

# A forma define o motivo principal. O efeito deixa uma segunda exposição de luz.
static func paint(g:Dictionary)->Image:
	var rng=RandomNumberGenerator.new()
	rng.seed=g.code
	var id=form_id(g)
	var style:int=g.get("pattern",0)
	var path:int=g.get("path_id",0)
	var hit:int=g.get("hit_mode",0)
	var aspect:int=g.get("aspect",g.get("rite",0))
	var detail:int={"burn":1,"pool":18,"echo":18,"burst":2,"focus":6,"chain":11}.get(g.get("trait_id",""),[6,11,18][hit])
	if g.base==DNA.LIGHT:
		detail=[15,23,11][aspect]
	elif g.base==DNA.DARK:
		detail=[22,20,19][clampi(aspect-3,0,2)]
	elif g.extra>=0:
		detail=form_id(g.partner) if g.has("partner") else DEFAULT_FORM[g.extra]
	var image=Image.create(SIZE,SIZE,false,Image.FORMAT_RGB8)
	var tilt=rng.randf_range(-.36,.36) if id<12 else rng.randf_range(-.19,.19)
	var mirror=-1. if g.get("bend",rng.randf()-.5)<0. else 1.
	var tint=Color.from_hsv(fposmod(g.color.h+rng.randf_range(-.07,.07),1.),rng.randf_range(.17,.49),.98)
	if g.base==DNA.DARK:tint=[Color("b9b3d7"),Color("bcd3dd"),Color("e3d9c6")][clampi(aspect-3,0,2)]
	if g.base==DNA.LIGHT:tint=[Color("fff1bf"),Color("efc188"),Color("e4f2ff")][aspect]
	# O efeito, a trajetória e o ritmo também alteram a silhueta em miniatura.
	var rhythm:int=g.get("rhythm",0)
	var motif=(path+2*hit+rhythm+rng.randi_range(0,4))%5
	var angle=tilt+path*.69+style*.43
	var edge_color=tint
	if g.base==DNA.DARK:edge_color=tint*.56
	elif g.base!=DNA.LIGHT:edge_color=Color.from_hsv(g.color.h,.66,1.)
	var offset=Vector2.from_angle(angle)*.13
	var zoom=rng.randf_range(.88,1.1)
	var center=Vector2(.5,.5)
	var triple=style>0 and (id<15 or id==19)
	if motif==1 or (id>=15 and style==2):
		# Anel de runas, mantendo a cor da escola.
		layer(image,18,center,1.13,angle*.4,mirror,edge_color,.86,false,true)
		zoom=.76
	elif motif==2:
		layer(image,22,center,1.28,angle,mirror,edge_color,.96)
		zoom=.68
	elif motif==3:
		layer(image,detail,center-offset,1.1,angle,mirror,edge_color,.51,false,true)
		zoom=.84
	elif motif==4:
		layer(image,6,center,1.36,angle,mirror,edge_color,.46,false,true)
		zoom=.83
	if triple:
		var gap:float=g.get("spread",1.)*.27
		var d=mirror
		for i in 3:
			var side=i-1
			var pos=Vector2(side*gap,-.19+abs(side)*.29)
			var rot=side*.45
			if style==2:
				pos.y=-pos.y
				rot=-rot
			if rhythm==1:
				pos=Vector2(side*.29,side*.24*d)
			elif rhythm==2:
				pos=Vector2.from_angle(i*TAU/3.+angle)*.264
			if id in [9,10,11]:pos.y*=-1.
			var size=.60 if side==0 else .46
			if rhythm==1:size+=side*.12
			layer(image,id,center+pos,size,tilt+rot,mirror,tint,1.18)
	elif g.base==DNA.LIGHT:
		# O símbolo de suporte ganha o primeiro plano. A forma permanece ao fundo.
		layer(image,id,center+Vector2(0,.12 if style==1 else -.12),zoom,tilt,mirror,tint,.91)
		var level=[.52,.72,.56][style]
		var y=[.66,.39,.54][style]
		layer(image,detail,Vector2(.5,y),level,0.,mirror,tint,1.34,true)
	elif id>=20 and style==1:
		for side in [-1,1]:
			layer(image,id,center+Vector2(side*.21,side*.13),.68,side*.26,side,tint,1.1)
	else:
		var drift=offset if motif>=3 else Vector2.ZERO
		var spin=tilt if id>=12 else tilt+mirror*(path-1.5)*.27
		layer(image,id,center+drift,zoom,spin,mirror,tint,1.19,g.base==DNA.DARK)
	if g.extra>=0:
		layer(image,detail,Vector2(.69,.68),.66,-tilt,-mirror,g.accent,1.,true)
	elif g.base!=DNA.LIGHT and motif!=3:
		layer(image,detail,center-offset,.96,angle,mirror,tint,.16 if g.base==DNA.DARK else .23+.07*hit)
	return image

# Montagem apenas na primeira exibição. A queda nas bordas evita recortes entre camadas.
static func layer(out:Image,id:int,center:Vector2,scale:float,angle:float,flip:float,tint:Color,power:float,cover:=false,toned:=false):
	var plate=plates[id]
	var stride=112./(SIZE*scale)
	var dx=Vector2(cos(angle)*flip,-sin(angle))*stride
	var dy=Vector2(sin(angle)*flip,cos(angle))*stride
	var origin=Vector2(56,56)-dx*(center.x*SIZE-.5)-dy*(center.y*SIZE-.5)
	var start=(center*SIZE-Vector2.ONE*SIZE*scale*.69).floor().max(Vector2.ZERO)
	var end=(center*SIZE+Vector2.ONE*SIZE*scale*.69).ceil().min(Vector2.ONE*SIZE)
	for y in range(int(start.y),int(end.y)):
		var uv=origin+dy*y+dx*start.x
		for x in range(int(start.x),int(end.x)):
			var p=uv
			uv+=dx
			var edge=maxf(absf(p.x-56.),absf(p.y-56.))
			if edge>=56.:continue
			var fade=1.-smoothstep(42.,56.,edge)
			var pigment=plate.get_pixel(int(p.x),int(p.y))
			if toned:pigment=Color.WHITE*pigment.get_luminance()*1.55
			var c=pigment*tint*power
			var b=out.get_pixel(x,y)
			if cover:
				fade=1.-smoothstep(25.,55.,p.distance_to(Vector2(56,56)))
				b*=1.-fade*.9
				if id==11:
					c=Color("fff9bf")*c.get_luminance()*1.45
			out.set_pixel(x,y,b+c*fade)
