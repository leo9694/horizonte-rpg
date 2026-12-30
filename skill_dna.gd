extends RefCounted

const NAMES = ["Chama","Gelo","Feixe","Trovão","Pulso","Invocação"]
const COLORS = [Color("ff762d"),Color("52dfff"),Color("c296ff"),Color("ffe17a"),Color("42efb9"),Color("e89cff")]
const DELAYS = [1.5,1.5,3.0,3.5,4.0,6.0]
const DAMAGE = [35,40,60,75,50]
const RADIUS = [1.3,1.3,1.05,2.8,6.,3.]
const PREP = [0.4,0.4,0.84,0.65,0.37,0.65]
const EFFECTS = ["Projétil de fogo que explode no impacto.","Lança um cristal veloz que se fragmenta.","Atravessa alvos em linha reta.","Invoca um raio no ponto da mira.","Emite uma onda ao redor do personagem."]
const SUFFIX = ["Solar","Glacial","Astral","Elétrico","Ressonante"]
const SHORT = ["Sol","Neve","Luz","Raio","Eco"]

# Códigos de 0 a 4 são reservados às originais. Os demais reproduzem todos os genes.
static func legacy(code:int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed=code
	var base:=code if code<5 else rng.randi_range(0,4)
	var g:={"code":code,"base":base,"extra":-1,"name":NAMES[base],"short":NAMES[base],
		"color":COLORS[base],"accent":COLORS[base],"damage":DAMAGE[base],"bonus":0,
		"cooldown":DELAYS[base],"channel":4.0,"speed":1.38,"area":1.0}
	if code<5: return g
	var extra:=(base+rng.randi_range(1,4))%5
	g.extra=extra
	g.name=NAMES[base]+" "+("Elétrica" if base==0 and extra==3 else SUFFIX[extra])+" · %04X"%(code&65535)
	g.short=NAMES[base]+"·"+SHORT[extra]
	var hue:=fposmod(COLORS[base].lerp(COLORS[extra],rng.randf_range(.28,.72)).h+rng.randf_range(-.23,.23),1.)
	g.color=Color.from_hsv(hue,rng.randf_range(.55,.91),1.)
	g.accent=Color.from_hsv(fposmod(hue+rng.randf_range(.14,.39),1.),.68,1.)
	g.channel=rng.randi_range(5,10)*.4
	g.cooldown=rng.randi_range(10,48)*.1
	g.speed=rng.randf_range(1.05,2.2)
	g.area=rng.randi_range(80,145)*.01
	g.damage=roundi(DAMAGE[base]*rng.randf_range(.75,1.55))
	g.bonus=roundi(DAMAGE[extra]*rng.randf_range(.24,.64))
	return g

static func describe(g:Dictionary) -> String:
	if g.base==5: return summon_text(g)
	if g.has("partner"):
		var other:Dictionary=g.partner
		return "\n".join([FORMS[g.form][0]+"   ·   "+TRAITS[g.trait_id]+"   ·   %d de dano"%g.damage,
			status_text(g.status),FORMS[other.form][0]+"   ·   "+TRAITS[other.trait_id]+"   ·   %d de dano"%other.damage,
			status_text(other.status),"Preparo %.2f s    •    Recarga %.1f s    •    Carga %.1f s"%[PREP[g.base]/g.speed,g.cooldown,g.channel],
			"Principal até 16×   •   Secundária até 4×",
			"DNA %X   /   %X + %X"%[g.code,g.parent_code,other.code]])
	if g.has("form"): return variant_text(g)
	var text:String=EFFECTS[g.base]
	if g.extra>=0:
		text+="\n+ %s (%d de dano)  ·  %s"%[NAMES[g.extra],g.bonus,EFFECTS[g.extra]]
	text+="\n"+status_text(g.status)
	if g.extra>=0: text+="\n"+status_text(g.extra_status)
	text+="\nDano por acerto   %d     •     Raio base   %.2f m"%[g.damage,RADIUS[g.base]*g.area]
	text+="\nPreparo   %.2f s     •     Recarga   %.1f s"%[PREP[g.base]/g.speed,g.cooldown]
	text+="\nCanalização   %.1f s     •     Dobra a cada %.1f s"%[g.channel,g.channel/4.]
	text+="\n"+("Aumenta a largura e o dano do feixe." if g.base==2 else "Até 16 ataques com carga máxima.")
	if g.extra>=0: text+="\nEfeito secundário até 4×   •   DNA %08X"%g.code
	return text



# Os códigos anteriores a esta versão continuam reproduzindo exatamente a coleção antiga.
const SOLO=0x80000000
const FUSION=0xC0000000
const PAIRS=[[3,4],[2,4],[1,3],[0,2],[0,1]]
# Nome, atalho, cor, peso, efeitos permitidos e forma do ataque.
const FORMS=[
	["Orbe de lava","Lava","ff6326",1.30,["pool","burst"],"Rocha incandescente que se rompe no impacto."],
	["Brasa errante","Brasa","ffae37",.77,["burn","burst"],"Uma brasa rápida espalha fagulhas."],
	["Bomba de cinzas","Cinzas","cf916a",1.08,["pool","burn"],"Um núcleo de carvão dispersa cinzas quentes."],
	["Gota de água","Água","28c6fc",.78,["burst","echo"],"Gota veloz que estoura em respingos."],
	["Lança de geada","Geada","91edff",.92,["focus","burst"],"Lança pontiaguda que se parte em estilhaços."],
	["Bola de neve","Neve","def5ff",1.04,["burst","echo"],"Uma massa de neve se desfaz no impacto."],
	["Raio de luz","Luz","ffe792",.86,["focus","chain"],"Um prisma concentra luz numa linha perfurante."],
	["Jato de água","Jato","338fff",1.02,["focus","echo"],"Jato contínuo de alta pressão em linha reta."],
	["Arco de plasma","Plasma","ed75ff",1.23,["chain","burn"],"Um arco de gás ionizado atravessa o alvo."],
	["Queda de meteorito","Meteoro","ff7639",1.38,["pool","burst"],"Uma rocha em chamas cai no ponto da mira."],
	["Chuva de granizo","Granizo","86d6fa",.94,["burst","echo"],"Um grupo de cristais cai sobre a área."],
	["Descarga elétrica","Faísca","b8a2ff",1.07,["chain","focus"],"Uma descarga ramificada cai do céu."],
	["Onda de lama","Lama","bd824d",1.19,["pool","echo"],"Uma onda espessa cobre o chão ao seu redor."],
	["Maré alta","Maré","22ddc9",.96,["echo","burst"],"Uma frente de água se expande ao seu redor."],
	["Abalo sísmico","Abalo","e4aa6c",1.32,["echo","focus"],"Uma coroa de rochas emerge do chão."]
]
const TRAITS={"pool":"Zona persistente","burn":"Combustão","burst":"Dispersão","echo":"Reverberação","focus":"Concentração","chain":"Salto"}
static func original_gene(code:int) -> Dictionary:
	if code<SOLO: return legacy(code)
	var rng:=RandomNumberGenerator.new()
	rng.seed=code
	var base:=rng.randi_range(0,4)
	var g:=legacy(base)
	g.code=code
	var weight:float
	if code>=FUSION:
		var extra:int=PAIRS[base][rng.randi_range(0,1)]
		g.extra=extra
		g.name=NAMES[base]+" "+("Elétrica" if base==0 and extra==3 else SUFFIX[extra])
		g.short=NAMES[base]+"·"+SHORT[extra]
		g.color=COLORS[base].lerp(COLORS[extra],.22)
		g.accent=COLORS[extra]
		weight=1.12+.16*DAMAGE[extra]/75.
	else:
		g.form=base*3+rng.randi_range(0,2)
		var f:Array=FORMS[g.form]
		g.name=f[0]
		g.short=f[1]
		var hue:=Color(f[2])
		g.color=Color.from_hsv(fposmod(hue.h+rng.randf_range(-.016,.016),1.),clampf(hue.s*rng.randf_range(.91,1.08),0.,1.),hue.v)
		g.accent=g.color.lightened(.4)
		g.trait_id=f[4][rng.randi_range(0,1)]
		weight=f[3]
	g.name+=" · %04X"%(code&65535)
	# A massa favorece o impacto. Espalhar a mesma energia reduz o dano por alvo.
	var strength:=rng.randf_range(.88,1.22)
	g.area=snappedf(rng.randf_range(.83,1.28),.01)
	var cost:float=weight*strength*(.65+.35*g.area)
	g.damage=roundi(DAMAGE[base]*weight*strength/sqrt(g.area))
	g.cooldown=snappedf(clampf(DELAYS[base]*cost,1.,6.5),.1)
	g.channel=clampi(roundi(cost*7.4),5,10)*.4
	g.speed=1.55/clampf(cost,.72,1.55)
	if g.extra>=0:
		g.bonus=roundi(DAMAGE[g.extra]*rng.randf_range(.28,.52))
	else:
		g.velocity=(26./weight)*rng.randf_range(.92,1.08)
		g.radius=RADIUS[base]*g.area
		g.repeats=rng.randi_range(2,4) if g.trait_id in ["pool","burn"] else 1
		g.interval=rng.randi_range(4,7)*.1
		g.secondary=roundi(g.damage*rng.randf_range(.32,.58)/g.repeats)
		g.zone=g.radius
		match g.trait_id:
			"focus": g.zone*=rng.randf_range(.34,.56)
			"burst": g.zone*=rng.randf_range(1.35,1.72)
			"chain": g.zone=rng.randf_range(4.,7.)
		g.zone=snappedf(g.zone,.01)
		g.facets=rng.randi_range(5,9)
	return g

static func variant_text(g:Dictionary) -> String:
	var detail:=""
	match g.trait_id:
		"pool": detail="No solo, %d pulsos de %d de dano a cada %.1f s."%[g.repeats,g.secondary,g.interval]
		"burn": detail="O alvo queima por %d ciclos de %d de dano a cada %.1f s."%[g.repeats,g.secondary,g.interval]
		"burst": detail="Fragmentos causam mais %d de dano em %.2f m."%[g.secondary,g.zone]
		"echo": detail="Após %.1f s, a onda se repete com %d de dano."%[g.interval,g.secondary]
		"focus": detail="Mais %d de dano a até %.2f m do centro ou eixo."%[g.secondary,g.zone]
		"chain": detail="Salta para outro alvo a até %.2f m e causa %d de dano."%[g.zone,g.secondary]
	var stats="Dano   %d    •    Raio   %.2f m"%[g.damage,g.radius]
	if g.base<2: stats+="    •    Velocidade   %.1f m/s"%g.velocity
	return "\n".join([FORMS[g.form][5],TRAITS[g.trait_id]+"   ·   "+detail,status_text(g.status),stats,
		"Preparo   %.2f s     •     Recarga   %.1f s"%[PREP[g.base]/g.speed,g.cooldown],
		"Canalização   %.1f s     •     Dobra a cada %.1f s"%[g.channel,g.channel/4.],
		"Até 16×   •   Efeito especial uma vez por disparo",
		"DNA %08X"%g.code])



# Tag de 33 bits para que as fusões anteriores permaneçam reproduzíveis.
const HYBRID=0x100000000
const AFFINITY=[
	[2,9,14],[2,8,9],[0,1,14],[4,7,13],[3,5,10],[4,10,13],
	[4,8,11],[3,11,13],[1,6,11],[0,1,14],[4,5,13],[6,7,8],
	[3,13,14],[3,7,12],[0,9,12]]
const ELEMENTS=["lava","fogo","cinza","água","gelo","neve","luz","água","plasma","meteoro","granizo","choque","lama","água","terra"]
const BASE_ELEMENTS=["fogo","gelo","luz","choque","pulso"]
# Potência mínima e máxima, duração em décimos de segundo.
const EFFECT_RANGES={
	"lama":[38,72,24,54],"neve":[24,50,16,35],"cinza":[18,39,23,43],
	"gelo":[12,36,12,30],"granizo":[10,24,8,21],
	"fogo":[4,10,25,50],"lava":[6,13,30,55],"meteoro":[6,12,20,45],
	"água":[14,42,4,10],"pulso":[10,27,3,8],
	"luz":[15,38,22,49],"plasma":[12,30,18,36],
	"choque":[44,83,9,24],"terra":[55,89,10,25]}

static func make_status(element:String,code:int) -> Dictionary:
	var rng:=RandomNumberGenerator.new()
	rng.seed=code*31+ELEMENTS.find(element)+137
	var r:Array=EFFECT_RANGES[element]
	var intensity:=rng.randi_range(r[0],r[1])
	var duration:=rng.randi_range(r[2],r[3])
	if element in ["fogo","lava","meteoro"]: duration=5*roundi(duration/5.)
	return {"element":element,"intensity":intensity,"duration":duration*.1}

static func status_text(s:Dictionary) -> String:
	var v:int=s.intensity
	var summary:String
	match s.element:
		"gelo","granizo": summary="Congela e aumenta o dano recebido em %d%%"%v
		"lava": summary="Queima %d a cada 0,5 s e reduz velocidade em 25%%"%v
		"meteoro": summary="Queima %d a cada 0,5 s e expõe a +10%% de dano"%v
		"cinza": summary="Lentidão de %d%% e +10%% de dano recebido"%v
		"plasma": summary="Expõe a +%d%% de dano e reduz velocidade em 20%%"%v
		"fogo": summary="Queima por %d de dano a cada 0,5 s"%v
		"água","pulso": summary="Empurra %.1f m"%(v*.1)
		"luz": summary="Expõe o alvo a +%d%% de dano"%v
		"choque": summary="Choque reduz a velocidade em %d%%"%v
		"terra": summary="Abalo reduz a velocidade em %d%%"%v
		_: summary="Reduz a velocidade em %d%%"%v
	return "%s   ·   %.1f s"%[summary,s.duration]

static func decode(code:int) -> Dictionary:
	if code>=INVOCATION: return summon_gene(code)
	if code>=HYBRID: return fuse(code)
	var g:=original_gene(code)
	var element:String=ELEMENTS[g.form] if g.has("form") else BASE_ELEMENTS[g.base]
	g.status=make_status(element,code)
	if g.extra>=0: g.extra_status=make_status(BASE_ELEMENTS[g.extra],code+1)
	return g

static func fuse(code:int) -> Dictionary:
	var rng:=RandomNumberGenerator.new()
	rng.seed=code
	var first:=decode(SOLO|rng.randi_range(0,0x3fffffff))
	var second:Dictionary
	# Os dois pais têm DNA de variantes reais. Somente pares compatíveis.
	while true:
		second=decode(SOLO|rng.randi_range(0,0x3fffffff))
		if second.form in AFFINITY[first.form] and second.status.element!=first.status.element: break
	first.parent_code=first.code
	first.code=code
	first.extra=second.base
	first.accent=second.color
	first.name=first.short+" + "+second.short+" · %04X"%(code&65535)
	first.short=first.short.left(5)+"+"+second.short.left(5)
	first.cooldown=snappedf(minf(7.,first.cooldown+second.cooldown*.32),.1)
	first.channel=clampi(roundi((first.channel*.7+second.channel*.3)/.4),5,10)*.4
	first.speed=first.speed*.75+second.speed*.25
	var ratio:=rng.randf_range(.42,.68)
	second.damage=maxi(1,roundi(second.damage*ratio))
	second.secondary=maxi(1,roundi(second.secondary*ratio))
	first.bonus=second.damage
	first.partner=second
	return first


# Faixas separadas preservam os códigos antigos, inclusive as primeiras fusões.
const INVOCATION=0x140000000
const SUMMON=0x180000000
const SUMMON_FUSION=0x1C0000000
const ORIGINALS=[0,1,2,3,4,INVOCATION]
const ROLES=["Arcanista","Demolidor","Curandeiro"]
const DEMOLITION_ELEMENTS=["fogo","lava","meteoro","choque","plasma","terra","granizo"]
const HEAL_ELEMENTS=["vida","água","luz","neve"]

static func summon_count(power:int) -> int:
	match power:
		16:return 5
		8:return 4
		4:return 3
		2:return 2
		_:return 1

static func element_color(element:String) -> Color:
	if element=="vida": return Color("40f59d")
	return Color(FORMS[ELEMENTS.find(element)][2])


static func roll_code(rng:RandomNumberGenerator,hybrid:bool) -> int:
	var tag:=HYBRID if hybrid else SOLO
	if rng.randi_range(0,5)==5: tag=SUMMON_FUSION if hybrid else SUMMON
	return tag|rng.randi_range(0,0x3fffffff)

static func summon_gene(code:int) -> Dictionary:
	var rng:=RandomNumberGenerator.new()
	rng.seed=code
	var original:=code==INVOCATION
	var role:=-1 if original else rng.randi_range(0,2)
	var g:={"code":code,"base":5,"role":role,"extra":-1,"name":NAMES[5],"short":NAMES[5],
		"color":COLORS[5],"accent":Color("81beff"),"damage":32,"bonus":0,"healing":36,
		"cooldown":DELAYS[5],"channel":4.,"speed":1.38,"area":1.,"radius":3.,"velocity":10.}
	if not original:
		var strength:=rng.randf_range(.85,1.32)
		g.short=ROLES[role]
		g.area=snappedf(rng.randf_range(.84,1.25),.01)
		g.radius=snappedf(3.*g.area,.1)
		g.velocity=snappedf(rng.randf_range(9.,13.),.1)
		g.damage=roundi(76.*strength/g.area) if role==1 else 0
		g.healing=roundi(66.*strength) if role==2 else 0
		g.cooldown=snappedf([3.4,3.9,5.2][role]*strength,.1)
		g.channel=clampi(roundi(strength*7.),5,10)*.4
		g.speed=1.4/strength
	if role<=0:
		var spell:Dictionary
		while true:
			spell=decode(SOLO|rng.randi_range(0,0x3fffffff))
			if spell.base<4 and (not original or spell.form==6): break
		if original:
			spell.damage=24
			spell.secondary=6
		else:
			g.damage=spell.damage
			g.accent=spell.color
			g.cooldown=snappedf(g.cooldown+spell.cooldown*.3,.1)
		g.payload=spell
	if code>=SUMMON_FUSION:
		var partner:=decode(SOLO|rng.randi_range(0,0x3fffffff))
		partner.damage=maxi(1,roundi(partner.damage*.55))
		partner.secondary=maxi(1,roundi(partner.secondary*.55))
		g.partner=partner
		g.extra=partner.base
		g.bonus=partner.damage
		g.accent=partner.color
		g.short=g.short.left(5)+"+"+partner.short.left(5)
		g.cooldown=snappedf(g.cooldown+partner.cooldown*.32,.1)
	# Sorteio ao final para manter os atributos dos códigos já salvos.
	g.elements=["luz","fogo","vida"]
	if role<=0:g.elements[0]=g.payload.status.element
	if not original:
		if role==1:g.elements[1]=DEMOLITION_ELEMENTS[rng.randi_range(0,DEMOLITION_ELEMENTS.size()-1)]
		if role==2:g.elements[2]=HEAL_ELEMENTS[rng.randi_range(0,HEAL_ELEMENTS.size()-1)]
		g.color=element_color(g.elements[role])
		g.name=ROLES[role]
		g.name+=" · "+(g.payload.short if role==0 else g.elements[role].capitalize())
		if g.has("partner"):g.name+=" + "+g.partner.short
		g.name+=" · %04X"%(code&65535)
	return g

static func summon_text(g:Dictionary) -> String:
	var lines:PackedStringArray=[]
	if g.role==-1: lines.append("Invoca 3 a 15 miniaturas. Cada estágio acrescenta um trio.")
	if g.role<=0:
		lines.append("Arcanista  ·  %s  ·  %d de dano base"%[FORMS[g.payload.form][0],g.payload.damage])
		if g.role==0: lines.append(status_text(g.payload.status))
	if g.role in [-1,1]: lines.append("Demolidor  ·  Corre a %.1f m/s e explode  ·  %d de dano em %.1f m"%[g.velocity,g.damage,g.radius])
	if g.role in [-1,2]: lines.append("Curandeiro  ·  Restaura %d PV de quem invocou."%g.healing)
	if g.has("partner"):lines.append("Fusão  ·  %s  ·  %d de dano base (até ×4)"%[FORMS[g.partner.form][0],g.bonus])
	if g.role!=-1:lines.append("1 a 5 miniaturas. Cada estágio acrescenta uma.")
	lines.append("Os ecos somem 3 s após agir. O demolidor some ao explodir.")
	lines.append("Preparo %.2f s   •   Recarga %.1f s   •   Carga %.1f s (×16 no total)"%[PREP[5]/g.speed,g.cooldown,g.channel])
	if g.role!=-1:lines.append("DNA %X"%g.code)
	return "\n".join(lines)
