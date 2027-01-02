extends RefCounted
const DNA = preload("res://skill_dna.gd")
const BASE = preload("../sentinel.gd")
const REFERENCE = 1
const SCALE = 5.
const LIFE = 15
const SOCKETS = [Vector3(-1.46,1.48,0),Vector3(-1.17,.38,-.03),Vector3(1.46,1.48,0)]
const FORMS = [0,8,4]
const RANGE = 48.
const CAST_RATE = 4.
const MOVE_RATE = 4.
# Fração de vida, velocidade base e intervalo entre salvas.
const PHASES = [[1.,3.6,4.1], [.70,4.4,3.45], [.35,5.3,2.8]]
static func height():
	return BASE.stature()*SCALE

static func gene(key,index,form=-1):
	assert(form>=-1 and form<9)
	var rng=RandomNumberGenerator.new()
	rng.seed=hash([key,"Varkhoss",index])
	if form<0:
		form=FORMS[index] if key==1 and index<FORMS.size() else [rng.randi_range(0,2),rng.randi_range(6,8),rng.randi_range(3,5)][index%3]
	while true:
		var g=DNA.decode(DNA.SOLO | rng.randi_range(0,0x3fffffff))
		if g.form==form:return g

static func phase(hp,maximum):
	var ratio=float(hp)/maximum
	return 2 if ratio<PHASES[2][0] else (1 if ratio<=PHASES[1][0] else 0)
