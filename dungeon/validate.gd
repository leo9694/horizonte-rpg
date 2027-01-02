extends SceneTree
func _initialize():
	var bad=0
	for k in range(1,101):
		var g=preload("layout.gd").new().build(k)
		if k==1:print(g.rooms.size()," salas, ",g.links.size()," conexões")
		var duplicate_map=preload("layout.gd").new().build(k)
		if hash(g.sectors)!=hash(duplicate_map.sectors):g.errors.append("determinismo")
		for pair in [["Segredo",3],["Tesouro",4],["Descanso",2],["Miniboss",2]]:
			if g.rooms.filter(func(r):return r.name==pair[0]).size()!=pair[1]:g.errors.append(pair)
		if g.links.filter(func(e):return e.kind=="shortcut").size()!=4:g.errors.append("atalhos")
		if g.errors:
			if bad<4:print(k,g.errors)
			bad+=1
	var settings={"decorate":true,"density":1.,"humidity":0.,"damage":0.}
	var builder=preload("builder.gd")
	var g=preload("layout.gd").new().build(1)
	for sector in [g.rooms[0],g.rooms[18],g.rooms[28],g.links[0]]:
		var first=builder.new().build(sector,settings,1)
		var repeated=builder.new().build(sector,settings,1)
		if hash(first.arrays)!=hash(repeated.arrays):bad+=1
		var plain=builder.new().build(sector,settings.merged({"decorate":false},true),1)
		if hash(first.arrays[0])!=hash(plain.arrays[0]):bad+=1
	print("Seeds ou verificações de geometria inválidas ",bad)
	quit(bad)
