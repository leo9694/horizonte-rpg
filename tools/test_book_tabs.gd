extends SceneTree
const DNA=preload("res://skill_dna.gd")
func _initialize():call_deferred("run")
func shot(label):
	if DisplayServer.get_name()=="headless":return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../.engine/tabs_"+label+".png")
func run():
	if DisplayServer.get_name()!="headless":
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(960,540)
	change_scene_to_file("res://arena_match.tscn")
	await scene_changed
	await physics_frame
	var s=current_scene.get_node("Arena").hero.spells
	var b=s.bar
	b.show_book(-1,0)
	b.pad_ui=true
	await shot("start")
	assert(b.category_count()==5 and b.listing.size()==5)
	b.navigate_pad(JOY_BUTTON_LEFT_SHOULDER)
	assert(b.category==4 and b.selected==-1)
	await shot("empty")
	for i in 80:s.codes.append(DNA.SOLO+i)
	for i in 16:s.codes.append(DNA.RITE_DNA+i)
	b.navigate_pad(JOY_BUTTON_RIGHT_SHOULDER)
	assert(b.category==0 and b.listing.size()==s.codes.size())
	assert(b.counts[1]+b.counts[2]==s.codes.size())
	await shot("all")
	var page_axis=InputEventJoypadMotion.new()
	page_axis.axis=JOY_AXIS_RIGHT_Y
	for direction in [1.,0.,-1.,0.]:
		page_axis.axis_value=direction
		b.menu_input(page_axis)
		if direction:assert(b.page==(1 if direction>0 else 0))
	b.turn(1)
	for i in range(1,9):
		b.click(b.filter_rect(0).get_center()+Vector2.RIGHT*68)
		assert(b.element_filter==i)
		var tab=2 if i==7 else 1
		b.click(b.category_rect(tab).get_center())
		assert(b.category==tab and b.page==0 and b.listing.size()==b.counts[tab] and b.listing.size()>0)
		var prev=999999
		for code in b.listing:
			var g=b.gene(code)
			assert(g.damage<=prev)
			prev=g.damage
			assert((g.damage==0)==(tab==2))
			if i==2:assert(g.status.element=="água")
			else:assert(g.base==[-1,0,-1,1,2,3,4,6,7][i])
		if i==2:await shot("water")
	b.favorite()
	b.select_category(3)
	assert(b.listing.size()==1)
	b.favorite()
	assert(b.selected==-1 and b.counts[3]==0)
	b.select_element(0)
	b.select_category(4)
	assert(b.listing.size()==20 and b.listing.front()==s.codes.back())
	b.select_category(0)
	assert(b.order==0)
	b.select_order(3)
	b.pad_ui=true
	for i in range(4):
		b.navigate_pad(JOY_BUTTON_LEFT_STICK)
		assert(b.order==i)
		for n in range(1,b.listing.size()):
			var x=b.gene(b.listing[n-1])
			var y=b.gene(b.listing[n])
			match i:
				0:assert(x.damage>=y.damage)
				1:assert(x.cooldown<=y.cooldown)
				2:assert(b.cast_time(x)<=b.cast_time(y))
				3:assert(s.codes.find(x.code)>s.codes.find(y.code))
	b.select_order(1)
	for axis in [JOY_AXIS_TRIGGER_RIGHT,JOY_AXIS_RIGHT_X]:
		for val in [.7,.99,0.]:
			var e=InputEventJoypadMotion.new()
			e.axis=axis
			e.axis_value=val
			b.menu_input(e)
	assert(b.element_filter==1 and b.compare==1)
	b.navigate_pad(JOY_BUTTON_RIGHT_SHOULDER)
	await shot("fire")
	var before=s.equipped.duplicate()
	b.select_category(0)
	b.select_element(0)
	b.selected=DNA.SOLO+10
	b.navigate_pad(JOY_BUTTON_A)
	assert(b.choosing and b.compare==1)
	for i in 5:
		b.navigate_pad(JOY_BUTTON_DPAD_RIGHT)
		assert(b.compare==(2+i)%5 and b.selected==DNA.SOLO+10)
	b.navigate_pad(JOY_BUTTON_B)
	assert(b.opened and not b.choosing and s.equipped==before)
	b.navigate_pad(JOY_BUTTON_A)
	b.navigate_pad(JOY_BUTTON_DPAD_LEFT)
	b.navigate_pad(JOY_BUTTON_DPAD_LEFT)
	assert(b.compare==4)
	await shot("equip")
	b.navigate_pad(JOY_BUTTON_A)
	assert(not b.choosing and s.equipped[4]==DNA.SOLO+10 and s.equipped.slice(0,4)==before.slice(0,4))
	b.navigate_pad(JOY_BUTTON_A)
	b.navigate_pad(JOY_BUTTON_DPAD_RIGHT)
	b.navigate_pad(JOY_BUTTON_A)
	assert(s.equipped[0]==DNA.SOLO+10 and s.equipped[4]==before[0])
	b.click(b.equipped_rect(2).get_center())
	assert(b.compare==2)
	print("OK cinco posições, cancelamento, substituição e troca")
	print("OK filtros combinados, ordenação, comparação, favoritos e controle")
	quit()
