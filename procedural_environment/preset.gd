extends Resource
@export var title="Solar Sanctuary"
@export var world_seed:int=1707
@export_enum("LOW","MEDIUM","HIGH") var quality:int=1
@export_range(200,240) var stand_degrees=221
@export_range(0.,2.) var wind=1.
@export var overrides:Dictionary={}
@export var locks:Dictionary={}
const PARTS=["floor","mosaic","arches","herons","mountains","falls","garden","paint"]

func key(part):
	return locks.get(part,overrides.get(part,hash([world_seed,part])))

func random(part):
	var rng=RandomNumberGenerator.new()
	rng.seed=key(part)
	return rng

func renew(part=""):
	var rng=RandomNumberGenerator.new()
	rng.randomize()
	if part.is_empty():
		world_seed=rng.randi()
		overrides.clear()
	elif not locks.has(part):overrides[part]=rng.randi()

func lock(part):
	if locks.has(part):locks.erase(part)
	else:locks[part]=key(part)
