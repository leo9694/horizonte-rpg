extends SceneTree
const DNA=preload("res://skill_dna.gd")
var fails:=0
func _initialize():call_deferred("run")
func check(ok,label):
	print("OK " if ok else "FAIL ",label)
	if not ok:fails+=1
func run():
	var w=load("res://world.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	var s=w.get_node("Hero/Spells")
	var path="user://paused_%d.cfg"%Time.get_ticks_usec()
	var cfg=ConfigFile.new()
	var summon=DNA.SUMMON+8
	var extra=DNA.SOLO+7
	cfg.set_value("book","codes",[0,1,2,3,4,DNA.INVOCATION,summon,extra])
	cfg.set_value("book","equipped",[0,summon,2,3,4,extra])
	cfg.set_value("book","favorites",[summon,2])
	cfg.set_value("book","drops",[DNA.SUMMON_FUSION+12])
	cfg.set_value("book","loot",[{"code":summon,"remaining":23.}])
	cfg.save(path)
	s.save_path=path
	var migrated=[]
	for i in 2:
		s.load_book()
		if i==0:migrated=s.starters.duplicate()
		check(s.starters==migrated,"DNA persistente")
		check(s.equipped==[migrated[0],extra,migrated[2],migrated[3],migrated[4]] and s.slots.size()==5,"barra")
		check(s.codes==migrated.slice(0,5)+[extra]+migrated.slice(5) and s.favorites==[migrated[2]],"coleção")
		check(s.loot.is_empty() and s.unclaimed.is_empty(),"orbes")
		s.bar.show_book(s.codes.back(),0)
		check(s.bar.listing.size()==10 and extra in s.bar.listing,"grimório")
		s.bar.close_book()
		s.save_book()
	var saved=ConfigFile.new()
	saved.load(path)
	check(saved.get_value("book","codes").count(summon)==1 and summon in saved.get_value("book","favorites"),"dados guardados")
	check(saved.get_value("book","drops")==[DNA.SUMMON_FUSION+12] and saved.get_value("book","loot")[0].remaining==23.,"orbes guardados")
	s.save_path=""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".antes-dna"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var rng=RandomNumberGenerator.new()
	var valid=true
	for i in 10000:
		if DNA.roll_code(rng,i%2==0)>=DNA.INVOCATION:valid=false
	check(valid,"10 mil sorteios")
	quit(fails)
