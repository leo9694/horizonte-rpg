extends Control
const GOLD=Color("ffda95")
const DARK=Color("130e20ea")
var bot
func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(_dt):
	var bar=bot.hero.spells.bar
	visible=bar.visible and not bar.paused_menu and not bar.opened and not get_tree().paused
	if visible:queue_redraw()

func label_at(x,y,text,width,font_size,tint=GOLD):
	var font=ThemeDB.fallback_font
	draw_string_outline(font,Vector2(x,y),text,1,width,font_size,5,Color("10091d"))
	draw_string(font,Vector2(x,y),text,1,width,font_size,tint)

func _draw():
	var x=size.x*.55
	var w=minf(size.x*.393,530.)
	if bot.state==bot.State.Intro:
		label_at(x-w*.5,56,"Varkhoss   ·   Rei das Três Maldições",w,21)
		label_at(x-w*.5,84,"Enter    Pular apresentação",w,15)
	elif bot.state==bot.State.Battle:
		label_at(x-w*.5,31,"Varkhoss   ·   Rei das Três Maldições   ·   Nv. %d"%bot.level,w,18)
		var origin=Vector2(x-w*.5,40)
		draw_rect(Rect2(origin,Vector2(w,19)),DARK)
		draw_rect(Rect2(origin+Vector2.ONE*2,Vector2((w-4)*bot.body.hp/bot.body.max_hp,15)),Color("b32351"))
		draw_rect(Rect2(origin,Vector2(w,19)),GOLD,false,1.5)
		for i in [1,2]:
			var p=origin+Vector2.RIGHT*w*bot.D.PHASES[i][0]
			draw_line(p,p+Vector2.DOWN*19,GOLD,2)
		label_at(x-w*.5,55,"%d / %d   ·   Fase %d"%[bot.body.hp,bot.body.max_hp,bot.ai.phase+1],w,13,Color.WHITE)
		for i in bot.rig.arms.size():
			var arm=bot.rig.arms[i]
			label_at(x-w*.5+i*w/3.,79,arm.spell.short+("  %.1f"%arm.cooldown if arm.cooldown>0 else ""),w/3.,15,arm.spell.color.lightened(.27))
	elif bot.state==bot.State.Dying:
		label_at(x-w*.5,58,"Varkhoss derrotado",w,23)
