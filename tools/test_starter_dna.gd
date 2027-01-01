extends SceneTree
const DNA=preload("res://skill_dna.gd")
var fails=0
func check(ok,label):
	if not ok:
		print("FAIL ",label)
		fails+=1
func _initialize():call_deferred("run")
func run():
	var rng=RandomNumberGenerator.new()
	rng.seed=4738
	var forms={}
	for k in 100:
		var pack=DNA.roll_starters(rng,[])
		for i in 9:
			var g=DNA.decode(pack[i])
			check(g.base==[0,1,2,3,4,6,6,7,7][i] and g.extra==-1 and not g.has("partner"),"escola")
			if i<5:
				forms[[g.form,g.trait_id]]=true
				check(g==DNA.decode(pack[i]) and g.radius>0 and g.damage>0,"atributos")
			else:check(g.has("shape"),"rito")
		check(DNA.decode(pack[5]).aspect==0 and DNA.decode(pack[6]).aspect==1,"suporte")
	check(forms.size()==30,"15 formas com 2 comportamentos")
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var s=w.get_node("Hero").spells
	check(s.codes==s.starters and s.equipped==s.starters.slice(0,5),"novo grimório")
	var path="user://starter_%s.cfg"%Time.get_ticks_usec()
	var cfg=ConfigFile.new()
	var found=DNA.SOLO+100
	cfg.set_value("book","codes",DNA.ORIGINALS+DNA.STARTER_RITES+[found])
	cfg.set_value("book","equipped",[DNA.RITES,found,DNA.RITES+3,2,4])
	cfg.set_value("book","favorites",[found,DNA.RITES,4])
	cfg.save(path)
	s.save_path=path
	s.load_book()
	var first=s.starters.duplicate()
	check(s.equipped==[first[5],found,first[8],first[2],first[4]],"slots")
	check(s.favorites==[found,first[5],first[4]],"favoritos")
	s.load_book()
	check(s.starters==first and s.codes.size()==10 and s.slots[1].code==found,"persistência")
	check(s.reset_book() and s.starters!=first and s.starters==s.codes and s.equipped==s.codes.slice(0,5),"novo sorteio")
	check(FileAccess.file_exists(path+".antes-dna"),"backup")
	s.save_path=""
	for name in [path,path+".antes-dna"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(name))
	print("100 grimórios, ",forms.size()," pares de forma e comportamento nas cinco escolas. Falhas ",fails)
	quit(fails)
