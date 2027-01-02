extends CanvasLayer

const RADIUS = 88.0
const CENTER = Vector2(100, 100)
const SCALE = 0.95
const GOLD = Color("edcb83")
const INK = Color("120f1b")
@onready var world = get_parent()
var panel = Control.new()
var mask = Node2D.new()
var plan = Node2D.new()
var rim = Node2D.new()
var pointer = Node2D.new()
var overview = Control.new()
var full_plan = Node2D.new()
var marker = Node2D.new()
var generation = -1
var secrets = {}
var bounds: Rect2

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	add_child(panel)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.size = CENTER * 2
	panel.position = Vector2(get_viewport().get_visible_rect().size.x - 220, 15)
	panel.draw.connect(draw_background)
	panel.add_child(mask)
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	mask.draw.connect(func(): mask.draw_circle(CENTER, RADIUS, Color.WHITE))
	mask.add_child(plan)
	plan.draw.connect(draw_plan.bind(plan, SCALE))
	panel.add_child(rim)
	rim.draw.connect(draw_rim)
	panel.add_child(pointer)
	pointer.draw.connect(draw_pointer.bind(pointer))
	add_child(overview)
	overview.hide()
	overview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overview.draw.connect(draw_overview)
	overview.resized.connect(fit_overview)
	overview.add_child(full_plan)
	full_plan.draw.connect(draw_plan.bind(full_plan, FULL_SCALE))
	overview.add_child(marker)
	marker.draw.connect(draw_pointer.bind(marker))

func _input(event):
	if not visible or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode == KEY_M or (overview.visible and event.keycode == KEY_ESCAPE):
		overview.visible = not overview.visible
		panel.visible = not overview.visible
		get_viewport().set_input_as_handled()

const FULL_SCALE = 2.5

func fit_overview():
	if not bounds.has_area(): return
	var available = overview.size - Vector2(80, 156)
	var span = bounds.size / SCALE + Vector2(44, world.map.find_room(18).radius + 24)
	var zoom = minf(available.x / span.x, available.y / span.y)
	full_plan.scale = Vector2.ONE * zoom / FULL_SCALE
	full_plan.position = overview.size * .5 - bounds.get_center() * zoom / SCALE + Vector2.DOWN * (span.y - bounds.size.y / SCALE - 44) * zoom * .5
	overview.queue_redraw()

func draw_overview():
	var size = overview.size
	var font = ThemeDB.fallback_font
	overview.draw_rect(Rect2(Vector2.ZERO, size), Color("0c0917e6"))
	overview.draw_string(font, Vector2(0, 40), "Catacumbas do Vale Perdido", HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, GOLD)
	for y in [56, size.y - 56]:
		overview.draw_line(Vector2(size.x*.2,y), Vector2(size.x*.8,y), Color(GOLD,.55), 1)
	overview.draw_string(font, Vector2(0, size.y - 22), "M  /  Esc    Fechar mapa", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, GOLD)

func flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z) * SCALE

func _process(_delta):
	var hero = world.hero
	var bar = hero.spells.bar
	visible = bar.visible and not bar.opened and not bar.paused_menu and not get_tree().paused and hero.body.hp > 0
	if not visible:
		overview.hide()
		panel.show()
		return
	if generation != world.epoch:
		generation = world.epoch
		secrets.clear()
		bounds = Rect2(flat(world.map.rooms[0].pos), Vector2.ZERO)
		for room in world.map.rooms:
			bounds = bounds.expand(flat(room.pos))
			if room.name == "Segredo": secrets[room.id] = room
		fit_overview()
		plan.queue_redraw()
		full_plan.queue_redraw()
	var pos = flat(hero.global_position)
	for id in secrets.keys():
		var room = secrets[id]
		if pos.distance_to(flat(room.pos)) <= room.radius * SCALE:
			secrets.erase(id)
			plan.queue_redraw()
			full_plan.queue_redraw()
	# Aproxima o desenho do centro nas extremidades, sem perder o marcador.
	var focus = pos.clamp(bounds.position + Vector2.ONE * 32, bounds.end - Vector2.ONE * 32)
	plan.position = CENTER - pos + (pos - focus).limit_length(60)
	pointer.position = plan.position + pos
	pointer.rotation = -hero.camera_rig.rotation.y
	if overview.visible:
		marker.position = full_plan.transform * (pos * FULL_SCALE / SCALE)
		marker.rotation = pointer.rotation

func draw_background():
	panel.draw_circle(CENTER, RADIUS + 6, Color("0c09179c"), true, -1, true)
	for i in 3:
		panel.draw_arc(CENTER, 24.0 * (i + 1), 0, TAU, 80, Color("fff1cc1a"), 1, true)

func draw_plan(target: Node2D, zoom: float):
	# O desenho é reutilizado pelo renderizador enquanto apenas a posição muda.
	for edge in world.map.links:
		if secrets.has(edge.a) or secrets.has(edge.b): continue
		var path = PackedVector2Array()
		for p in edge.points: path.append(Vector2(p.x, p.z) * zoom)
		var width = edge.width * zoom
		var tint = Color("c4b59ca6")
		if edge.kind == "wood": tint = Color("dfac66ce")
		elif edge.kind == "shortcut": tint = Color("bb99d8b0")
		target.draw_polyline(path, Color("221927a6"), width + 2, true)
		target.draw_polyline(path, tint, width, true)
	for room in world.map.rooms:
		if secrets.has(room.id): continue
		var p = Vector2(room.pos.x, room.pos.z) * zoom
		var r = room.radius * zoom
		var tint = Color("d9b586").lerp(Color("55c5de"), room.wet)
		target.draw_circle(p, r, Color(tint, .52), true, -1, true)
		target.draw_arc(p, r, 0, TAU, 40, Color(tint.lightened(.28), .89), 1.4, true)
		if room.name == "Descanso":
			target.draw_line(p - Vector2(4,0), p + Vector2(4,0), Color("97ffe0"), 2.5)
			target.draw_line(p - Vector2(0,4), p + Vector2(0,4), Color("97ffe0"), 2.5)
		elif room.type == "BossRoom" or room.name in ["Tesouro", "Miniboss"]:
			if room.type == "BossRoom" and world.get_node("Arena").boss_defeated:
				target.draw_arc(p, 8, 0, TAU, 24, Color("87e8a7"), 2, true)
				continue
			var color = GOLD if room.name == "Tesouro" else Color("ff8d70")
			target.draw_colored_polygon([p+Vector2.UP*6,p+Vector2.RIGHT*4,p+Vector2.DOWN*6,p+Vector2.LEFT*4], color)
			if room.id == 18: target.draw_arc(p, 10, 0, TAU, 24, color, 1.5, true)

func draw_rim():
	for r in [RADIUS, RADIUS+5]:
		rim.draw_arc(CENTER, r, 0, TAU, 128, Color(GOLD,.82), 1.15, true)
	for i in 48:
		var d = Vector2.from_angle(i * TAU / 48)
		rim.draw_line(CENTER+d*89,CENTER+d*(94 if i%3==0 else 91),GOLD,1,true)
	var north = CENTER + Vector2.UP*89
	rim.draw_circle(north, 10, INK, true, -1, true)
	rim.draw_arc(north,10,0,TAU,32,GOLD,1,true)
	rim.draw_string(ThemeDB.fallback_font,north+Vector2(-10,5),"N",HORIZONTAL_ALIGNMENT_CENTER,20,13,GOLD)

func draw_pointer(target: Node2D):
	target.draw_circle(Vector2.ZERO, 10, Color("14132588"), true, -1, true)
	var arrow = PackedVector2Array([Vector2(0,-10),Vector2(7,7),Vector2(0,4),Vector2(-7,7)])
	target.draw_colored_polygon(arrow, Color("fff7d0"))
	arrow.append(arrow[0])
	target.draw_polyline(arrow, INK, 1.4, true)
