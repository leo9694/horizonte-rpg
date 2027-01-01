extends SceneTree
const DNA=preload("res://skill_dna.gd")
const ICONS=preload("res://skill_icons.gd")
func _initialize():call_deferred("run")
func run():
	var visual=DisplayServer.get_name()!="headless"
	if visual:
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(1120,630)
	change_scene_to_file("res://arena_match.tscn")
	await scene_changed
	await physics_frame
	var s=current_scene.get_node("Arena").hero.spells
	var b=s.bar
	if visual:
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../.engine/tabs_icons_hud.png")
	b.show_book(-1,0)
	b.pad_ui=true
	var rng=RandomNumberGenerator.new()
	rng.seed=7153
	var forms={}
	var seen={}
	var icons=ICONS.new()
	var first=DNA.decode(s.codes[0])
	var original=icons.texture(first).get_image().get_data()
	assert(icons.texture(first)==icons.texture(first))
	for i in 512:
		var code=DNA.roll_drop(rng)
		var g=DNA.decode(code)
		var tex=icons.texture(g)
		var pixels=tex.get_image().get_data()
		var key=hash(pixels)
		assert(not seen.has(key))
		seen[key]=true
		forms[ICONS.form_id(g)]=true
		if i<180:s.codes.append(code)
	assert(forms.size()==23 and icons.cache.size()<=ICONS.MAX_ICONS)
	assert(original==icons.texture(first).get_image().get_data())
	for code in [0,1,2,3,4,DNA.SOLO+4,DNA.HYBRID+3,DNA.RITES+1]:
		assert(icons.texture(DNA.decode(code))!=null)
	print("OK ",seen.size()," ícones distintos em ",forms.size()," formas, cache e regeneração")
	if visual:
		for i in [0,1,7,8]:
			b.select_element(i)
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://../.engine/tabs_icons%d.png"%i)
	quit()
