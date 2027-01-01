extends RefCounted

# Toda escolha que afeta a partida vem do código. Partículas podem variar à parte.
const SHOTS=[
	["Disparo único","Leque triplo","Três tiros convergentes"],
	["Disparo único","Leque triplo","Três tiros convergentes"],
	["Feixe direto","Varredura tripla","Feixes convergentes"],
	["Coluna única","Três quedas em linha","Triângulo de quedas"],
	["Onda central","Ondas em avanço","Ondas laterais"]
]
const PATHS=["Reta","Arco alto","Serpentina","Espiral"]
const HITS=["+35% de dano contra alvos abaixo de 40% de vida","Onda extra após 0,32 s","Raio 25% maior, dano 10% menor"]
const SUPPORT=["+35% de potência em aliados abaixo de meia vida","Salta com meia força para outro aliado próximo","Raio 30% maior, potência 10% menor"]
const RHYTHM=["Simultâneo","Em sequência","Ritmo crescente"]

static func apply(g:Dictionary,code:int)->Dictionary:
	var rng=RandomNumberGenerator.new()
	rng.seed=code
	g.code=code
	g.pattern=rng.randi_range(0,2)
	g.path_id=rng.randi_range(0,3)
	g.hit_mode=rng.randi_range(0,2)
	g.rhythm=rng.randi_range(0,2)
	g.spread=rng.randf_range(.75,1.17)
	g.bend=rng.randf_range(.75,1.65)*(-1. if rng.randi()%2 else 1.)
	g.gap=rng.randf_range(.09,.16)
	var light=g.base==6
	var note=""
	if g.base<5:
		note=SHOTS[g.base][g.pattern]
		if g.base<2:note+=" · "+PATHS[g.path_id]
		if g.pattern!=0:note+=" · "+RHYTHM[g.rhythm]
		if g.pattern==0 and g.base in [3,4]:
			note+=" · "+["Carga expansiva","Carga decrescente","Carga alternada"][g.path_id%3]
	elif light:
		note=["Selo amplo","Selo concentrado","Selo pulsante"][g.pattern]
		if g.shape==1:note+=" · "+PATHS[g.path_id]
	elif g.shape==4:
		note=["Caveira única","Leque triplo","Caveiras convergentes"][g.pattern]+" · "+PATHS[g.path_id]
	elif g.shape==5:
		note=["Golpe amplo","Corte de ida e volta","Giro completo"][g.pattern]
	else:
		note=["Zona expansiva","Zona em avanço","Zonas alternadas"][g.pattern]
	g.mechanics=note
	g.trigger_text=(SUPPORT if light else HITS)[g.hit_mode]
	if g.has("shape"):
		g.description=g.description.get_slice(". ",0).trim_suffix(".")+"."
		if g.shape==4 and g.homing:g.description+=" Persegue o alvo travado."
	if g.hit_mode==2:
		g.radius*=1.3 if light else 1.25
		g.area*=1.3 if light else 1.25
		if not light:g.damage=maxi(1,roundi(g.damage*.9))
		if light:
			g.healing=roundi(g.healing*.9)
			g.duration*=.9
	if g.has("shape") and g.shape!=4:
		if g.pattern==0:g.radius*=1.12
		if light and g.pattern==1:
			g.radius*=.78
			g.healing=roundi(g.healing*1.25)
			g.duration*=1.25
		if (light and g.pattern==2) or (g.shape==5 and g.pattern==1) or g.shape in [6,7]:
			if g.pulses==1:
				g.pulses=2
				g.damage=roundi(g.damage*.55)
				g.healing=roundi(g.healing*.55)
				if g.aspect==1:g.duration*=.55
			g.interval=snappedf(g.interval*[.78,1.,1.17][g.rhythm],.01)
		if g.shape==5 and g.pattern==2:g.damage=roundi(g.damage*.83)
	if g.has("shape"):
		if g.shape in [0,3,5]:g.reach=g.radius
		if g.shape==4 and g.pattern!=0:g.damage=maxi(1,roundi(g.damage/3.))
		if g.shape in [6,7]:g.description=["Mãos emergem onde você mira.","Uma névoa cobre o ponto da mira."][int(g.shape==7)]
		if g.shape==5 and g.pattern==2:g.description="A foice varre a área inteira ao seu redor."
	elif g.pattern!=0:
		g.damage=maxi(1,roundi(g.damage/3.))
	if light:g.damage=0
	return g

static func delay(g:Dictionary,i:int,count:int)->float:
	if i==0:return 0.
	if g.rhythm==0:return 0. if count<=3 else .055
	return g.gap if g.rhythm==1 else g.gap*lerpf(1.5,.4,float(i)/count)

# Os desvios se anulam no destino e não deslocam a origem do disparo.
static func offset(g:Dictionary,dir:Vector3,t:float,range_m:float,lane:float)->Vector3:
	if t<=0. or t>=1.:return Vector3.ZERO
	var side=dir.cross(Vector3.UP).normalized()
	var height=sin(PI*t)*minf(1.,range_m/7.)
	var result=side*lane*height*1.8*g.spread
	match g.path_id:
		1:result+=Vector3.UP*height*absf(g.bend)*1.65
		2:result+=side*height*sin(TAU*t)*g.bend
		3:result+=(side*cos(TAU*t)*g.bend+Vector3.UP*(1.+sin(TAU*t))*.48)*height
	return result

static func flight(g:Dictionary,start:Vector3,end:Vector3,t:float,lane:float)->Vector3:
	return start.lerp(end,t)+offset(g,start.direction_to(end),t,start.distance_to(end),lane)

static func lane_at(i:int,count:int)->float:
	if i==count-1:return 0.
	return -1. if i%2==0 else 1.

static func radius_scale(g:Dictionary,i:int,count:int)->float:
	var t=float(i)/maxi(1,count-1)
	if count==1:return 1.
	match g.path_id%3:
		0:return .86+.38*t
		1:return 1.24-.38*t
		_:return .85 if i%2 else 1.15



# Um mesmo cálculo posiciona a prévia do inimigo e as detonações.
static func zone_center(g:Dictionary,origin:Vector3,aim:Vector3,i:int,count:int)->Vector3:
	var forward=origin.direction_to(aim).slide(Vector3.UP).normalized()
	if forward.is_zero_approx():forward=Vector3.FORWARD
	var right=forward.cross(Vector3.UP)
	var lane=lane_at(i,count)
	var at=aim if g.base==3 else origin
	at.y=.06
	if g.base==3:
		if g.pattern==1:at+=forward*lane*g.radius*g.spread*1.12
		if g.pattern==2:at+=right.rotated(Vector3.UP,i*TAU/3.)*g.radius*g.spread*.79
	else:
		if g.pattern==1:at+=forward*g.radius*g.spread*1.45*i/maxi(1,count-1)
		if g.pattern==2:at+=right*lane*g.radius*g.spread*.72
	return at
