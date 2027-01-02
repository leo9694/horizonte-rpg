extends "../bone_smith.gd"
const D=preload("definition.gd")
var cache={}
var violet=Color("812899e8")

func _init():
	detail=1
	ivory=Color("ffdcab")
	trim=Color("e69b51a0")
	steel=Color("514159a0")
	cloth=Color("531464e8")
	jewel=Color("48faff16")
	rng.seed=713

func piece(parent,key,p=Vector3.ZERO):
	var node=MeshInstance3D.new()
	node.name=key
	if not cache.has(key):
		batches.clear()
		frame=Transform3D.IDENTITY
		call(key)
		cache[key]=batch().mesh()
	node.mesh=cache[key]
	node.material_override=material()
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position=p
	return node

func cranium():
	contour(Vector3.ZERO,[[-.36,.28,.32,.11,.32],[-.21,.49,.5,0,.24],[.09,.59,.59,-.04,.07],[.32,.54,.54,-.08,0],[.51,.38,.4,-.12,.06],[.6,.01,.01,-.12,.2]],ivory)
	ball(Vector3(0,-.37,.38),.36,.165,.25,VOID)
	for side in [-1,1]:
		var p=Vector3(.24*side,-.066,.503)
		var rim=[]
		var widths=[]
		for i in 21:
			var a=i*TAU/20
			var x=cos(a)*.197
			rim.append(p+Vector3(x*side,sin(a)*.15+x*.28,.065-x*.41))
			widths.append(.037+.024*maxf(0.,sin(a)))
		batch().sweep(rim,widths,ivory.darkened(.21),8)
		for j in 20:batch().tri(p+Z*.058,rim[j],rim[j+1],VOID)
		batch().sweep([p-X*side*.21+Z*.14+U*.07,p+U*.175+Z*.095,p+X*side*.264+U*.3],[.05,.105,.024],ivory,10)
		batch().sweep([p+X*side*.19,p+X*side*.17-U*.18,p-X*side*.06-U*.23],[.079,.098,.053],ivory,10)
		var crack=p+U*.19+Z*.055
		for i in 4:
			var end=crack+Vector3(rnd(-.062,.062)*side,.046,-.019)
			line(crack,end,.01,LEATHER)
			crack=end
	ball(Vector3(0,-.273,.47),.3,.122,.177,ivory,0,16)
	batch().tri(Vector3(0,-.08,.672),Vector3(.089,-.27,.669),Vector3(-.089,-.27,.669),VOID)
	teeth(-.374)

func teeth(y):
	for j in range(-4,5):
		var a=j*.28
		ball(Vector3(.32*sin(a),y,.443+.167*cos(a)),.043,.071 if abs(j)!=2 else .098,.049,tint(ivory),0,8)

func jaw():
	contour(Vector3.ZERO,[[-.63,.12,.08,.46,0],[-.58,.27,.145,.437,.18],[-.48,.324,.176,.43,.02],[-.46,.01,.01,.43,.3]],ivory)
	teeth(-.463)
	for s in [-1,1]:
		batch().sweep([Vector3(s*.22,-.55,.44),Vector3(s*.4,-.43,.17),Vector3(s*.42,-.16,.056)],[.1,.079,.12],ivory.darkened(.19),9)

func eyes():
	for s in [-1,1]:
		var p=Vector3(s*.24,-.06,.583)
		ball(p,.082,.065,.043,jewel)
		ball(p+Z*.037,.028,.024,.012,Color("deffff18"))

func crown():
	turned(Vector3.ZERO,[[0,.58],[.064,.658],[.11,.61],[.242,.636],[.26,.667]],trim,24)
	for j in 12:
		var p=radial(PI+j*TAU/12,.61)
		var h=.56 if j%3==0 else (.24 if j in [2,7] else .4)
		var tip=p*1.23+U*h
		batch().rod(p+U*.168,tip,.176,.021,tint(trim),5)
		if j%3==0:
			ball(tip,.064,.083,.064,trim)
			ball(p*1.146+U*.216,.082,.132,.082,jewel)

func spine():
	for i in 8:
		var p=U*(i*.21-.12)
		turned(p,[[0,.196],[.082,.266],[.175,.194],[.185,.12]],ivory.darkened(.18),10)
		batch().rod(p,p-Z*.4,.126,.027,ivory)

func chest():
	for s in [-1,1]:
		for j in 5:
			var p=U*(1.34-j*.253)
			var w=1.14-j*.072
			batch().sweep([p,p+Vector3(s*w*.74,.13,-.37),p+Vector3(w*s,.09,.04),p+Vector3(s*w*.74,-.17,.5),p+Vector3(s*.12,.075,.59)],[.121,.113,.098,.079,.081],tint(ivory),10)
		line(U*1.24,U*1.56+X*1.5*s,.182,ivory)
	line(U*.46+Z*.55,U*1.57+Z*.57,.109,ivory.darkened(.23))
	line(U*.36,U*.38-X*1.24,.212,ivory)
	line(U*1.1-X*.52,U*.38-X*1.24,.143,ivory)
	for j in 7:
		turned(U*(1.43+j*.183),[[0,.227],[.06,.287],[.21,.229]],ivory.darkened(.15))
	# A nuca penetra a base do crânio mesmo com o queixo erguido.
	line(U*2.,U*2.96,.202,ivory.darkened(.22))
	for j in 4:
		frame=Transform3D(Basis(Z,.17 if j%2 else -.21),U*(1.48+j*.14))
		contour(Vector3.ZERO,[[-.21,1.56-j*.247,.78,-.045,.29],[.02,1.64-j*.26,.83,-.04,0],[.135,1.29-j*.23,.63,-.035,.21]],violet if j%2 else cloth)
	frame=Transform3D.IDENTITY

func mantle():
	for j in 17:
		var a=(j-8)*.183
		var p=radial(a,1.28)+U*1.52
		var q=radial(a,1.54)-U*rnd(.2,1.54)
		var d=radial(a,.194).cross(U)
		batch().quad(p-d,p+d,q+d,q-d,tint(cloth))
		batch().tri(q-d,q+d,q-U*rnd(.24,.84),violet)

func belt():
	turned(Vector3.ZERO,[[-.34,.93],[-.23,.97],[.14,.82],[.24,.86]],steel,24)
	for y in [-.32,.18]:ring(U*y,.99 if y<0 else .91,.16,trim)
	var p=Z*.958
	ball(p,.34,.309,.162,trim)
	batch().tri(p+Z*.166,p+Vector3(.066,-.146,.16),p+Vector3(-.066,-.146,.16),VOID)
	for s in [-1,1]:ball(p+Vector3(.135*s,.018,.136),.097,.101,.047,VOID)
	for j in 5:line(p+X*(j-2)*.068-U*.185,p+X*(j-2)*.068-U*.37,.04,trim)

func skirt():
	for j in 23:
		var a=j*TAU/23
		var p=radial(a,.87)-U*.22
		var d=p.cross(U).normalized()*.171
		var q=radial(a,1.32)-U*rnd(.65,1.13)
		var tip=q*1.13-U*(.42+absf(cos(a))*.75)
		var dye=violet if j%3 else cloth
		batch().quad(p-d,p+d,q+d,q-d,tint(dye))
		batch().tri(q-d,q+d,tip,dye.darkened(.17))
		batch().tri(q-d,q,tip+Z*.04,dye.lightened(.07))

func pauldron():
	ball(Vector3.ZERO,.698,.487,.708,steel.darkened(.27))
	contour(Vector3.ZERO,[[-.49,.63,.63,0,.2],[-.33,.856,.827,0,.09],[.18,.806,.8,0,.02],[.46,.56,.604,0,.08],[.552,.01,.01,0,.2]],steel)
	for y in [-.39,.16]:
		turned(U*y,[[0,.843],[.057,.89],[.13,.825]],trim,20)
	for j in 8:
		var p=radial(j*PI/4,.833)
		var d=p.cross(U)*.187
		for s in [-1,1]:
			line(p-U*.21,p+d*s,.03,trim)
			line(p+U*.13,p+d*s,.03,trim)

func bone():
	turned(Vector3.ZERO,[[-.08,.069],[0,.227],[.13,.212],[.39,.132],[1.12,.151],[1.39,.208],[1.51,.108]],ivory)
	ball(U*1.42,.242,.23,.223,ivory.darkened(.15))

func scars(r,y):
	for j in 12:
		var p=radial(j*TAU/12,r)+U*y
		var d=radial(j*TAU/12,.1).cross(U)
		line(p-d,p+d+U*.093,.009,steel.lightened(.23))
		line(p-d-U*.023,p+d*.5+U*.047,.011,VOID)
		ball(p+U*.154,.022,.022,.022,trim,0,5)

func cuff():
	scars(.389,.421)
	bone()
	turned(Vector3.ZERO,[[.15,.29],[.23,.436],[.41,.396],[1.21,.264],[1.33,.321]],steel,14)
	for y in [.23,1.24]:
		var r=.438 if y<1 else .341
		turned(U*y,[[0,r],[.055,r+.035],[.13,r]],trim,16)

func palm():
	ball(Z*.146,.246,.092,.28,ivory,0,12)
	for i in 5:line(Vector3.ZERO,Vector3(.101*(i-2),0,.357-absf(i-2)*.037),.049,ivory)

func finger():
	for i in 3:
		var p=Vector3(0,i*i*.02,i*.116)
		var q=Vector3(0,(i+1)*(i+1)*.02,(i+1)*.116)
		batch().rod(p,q,.049,.031,ivory,7)
		ball(p,.054,.049,.054,ivory.darkened(.12),0,6)

func greave():
	scars(.42,.49)
	ball(Vector3.ZERO,.348,.272,.316,ivory.darkened(.21))
	bone()
	turned(Vector3.ZERO,[[.05,.45],[.37,.45],[1.14,.321],[1.44,.47]],steel,14)
	for y in [.05,.37,1.33]:turned(U*y,[[0,.45],[.072,.501],[.14,.46]],trim,16)

func boot():
	for s in [-1,1]:
		line(Vector3(.44*s,.19,.41),Vector3(.4*s,.38,-.11),.039,trim)
	contour(Vector3.ZERO,[[0,.49,.876,.29,0],[.12,.49,.88,.29,.3],[.32,.46,.78,.26,.01],[.49,.43,.54,.085,.03],[.68,.32,.34,0,.24]],steel)
	contour(Vector3.ZERO,[[.04,.508,.883,.29,.31],[.128,.508,.882,.29,.01]],trim)
	for j in 3:ball(Vector3(0,.355+j*.048,.69-j*.174),.446,.116,.174,steel)
