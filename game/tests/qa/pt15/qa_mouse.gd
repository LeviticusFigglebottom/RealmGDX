extends "res://tests/qa/pt2/pt_look.gd"
## QA AUDIT_14: a newcomer with a MOUSE and no manual, in a window. Every press is an InputEventMouseMotion to the middle of what is drawn and an
## InputEventMouseButton there, through Input.parse_input_event; nothing of a page is ever called. A press while the pointer is caught
## (Input.mouse_mode captured) is NOT made and is written down as [no pointer]: a player has nothing to click with then.
## Between pictures the 3D world is not drawn (Viewport.disable_3d), so that the walk takes minutes and not hours.
## out=<folder> seed=N part=all|title
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --resolution 1600x900 --fixed-fps 60 --path game --script res://tests/qa/pt15/qa_mouse.gd -- out=...
## llvmpipe / NOT GPU-verified.
const TradeRowT := preload("res://ui/items/trade_row.gd")
var no_pointer := 0
var three_d := false              # between pictures the world is not drawn (the pages are): a software renderer takes seconds for it


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	process_frame.connect(func() -> void:                    # the wall's hour: a timer would count the fixed frames
		if Time.get_ticks_msec() > 3600000:
			print("[mouse] watchdog")
			quit(2))
	_run.call_deferred()


func o_(t: String) -> void:
	print("[mouse] %s | %s" % [p.clock_str() if p != null and p.v != null else "title", t])


func shot(name: String) -> void:
	var t := Time.get_ticks_msec()
	root.disable_3d = false
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	n += 1
	var f := out.path_join("%02d_%s.jpg" % [n, name])
	root.get_texture().get_image().save_jpg(f, 0.85)
	print("[pic] %s" % f.get_file())
	root.disable_3d = not three_d
	print("[pic]    %d ms" % (Time.get_ticks_msec() - t))


func wait_(frames_n: int) -> void:
	for _i in frames_n:
		await process_frame


## Every text on the screen now.
func seen() -> String:
	var o: Array = []
	for c: Node in root.find_children("*", "Control", true, false):
		if not (c as Control).is_visible_in_tree():
			continue
		var t := ""
		if c is Label or c is Button:
			t = String(c.get("text"))
		elif c is RichTextLabel:
			t = (c as RichTextLabel).get_parsed_text()
		t = t.strip_edges().replace("\n", " ")
		if t.length() > 1 and not o.has(t):
			o.append(t)
	return " | ".join(o).left(1500)


func buttons() -> Array:
	return root.find_children("*", "BaseButton", true, false).filter(func(b: BaseButton) -> bool: return b.is_visible_in_tree() and not b.disabled)


func words(b: BaseButton) -> String:
	var t := String(b.get("text")) if b is Button else ""
	if t.strip_edges() == "":
		for l: Node in b.find_children("*", "Label", true, false):
			t += " " + (l as Label).text
	return t.strip_edges().replace("\n", " ") if t.strip_edges() != "" else "<%s>" % b.name


## A real click in the middle of `c`. False: no pointer, or it is not where it can be clicked.
func click(c: Control, right := false) -> bool:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		no_pointer += 1
		o_("[no pointer] he wants to press '%s' and the pointer is caught   <<<<<" % (words(c) if c is BaseButton else String(c.name)))
		await shot("no_pointer")
		return false
	await wheel_to(c)
	var at := c.get_viewport().get_screen_transform() * (c.get_global_transform_with_canvas() * (c.size * 0.5))
	var win := Vector2(root.size)
	if at.x < 0 or at.y < 0 or at.x > win.x or at.y > win.y:
		o_("'%s' is off the screen at %s   <<<<<" % [String(c.name), str(at)])
		return false
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	Input.parse_input_event(m)
	await wait_(3)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await wait_(3)
	await wait_(12)
	return true


## What lies outside its scrolled page is brought in by the wheel over that page, as anybody does it.
func wheel_to(c: Control) -> void:
	var sc: Node = c.get_parent()
	while sc != null and not (sc is ScrollContainer):
		sc = sc.get_parent()
	if sc == null:
		return
	var box := sc as ScrollContainer
	for k in 40:
		var mid := c.get_global_rect().get_center().y
		var r := box.get_global_rect()
		if mid > r.position.y + 6.0 and mid < r.end.y - 6.0:
			if k > 0:
				o_("   (the wheel, %d notches, to '%s')" % [k, words(c) if c is BaseButton else String(c.name)])
			return
		var over := box.get_viewport().get_screen_transform() * (box.get_global_transform_with_canvas() * (box.size * 0.5))
		for down: bool in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_WHEEL_DOWN if mid >= r.end.y - 6.0 else MOUSE_BUTTON_WHEEL_UP
			e.pressed = down
			e.position = over
			e.global_position = over
			e.factor = 1.0
			Input.parse_input_event(e)
			await wait_(2)
		await wait_(4)
	o_("   (the wheel does not bring '%s' into the page   <<<<<)" % (words(c) if c is BaseButton else String(c.name)))


## A stall at ten in the morning, by the mouse from the first press to "Leave": buy, sell, the wares, a thing of them, out; then he walks.
func trade() -> void:
	await wait_(200)
	if ValleyOrientation.is_asking(p.v):
		await press("I know these roads")
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, int(fposmod(10.0 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS
	await wait_(180)
	await p.close_all()
	for who: String in ([] if Array(OS.get_cmdline_user_args()).has("only=bed") else ["vela", "dain", "maelis"]):
		for o: Dictionary in p.v._deeds_presenter().observers():
			if not str(o).to_lower().contains(who):
				continue
			await p.go(o.pos, 1.6, true)
			p.look_at(o.pos)
			await wait_(40)
			if not p.hud_prompt().containsn("trade"):
				o_("at %s: '%s'" % [who, p.hud_prompt()])
				break
			await p.key("E")
			await wait_(60)
			o_("%s's stall: pointer %s; %s" % [who, "free" if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED else "CAUGHT   <<<<<", seen()])
			await shot("stall_" + who)
			for want: String in ["Buy a measure", "Look over"]:
				if find_b(want) == null:
					o_("   nothing to press for '%s'" % want)
					continue
				var pu := p.purse()
				var it := str(p.items())
				await press(want)
				await wait_(40)
				o_("   '%s': purse %d -> %d, his things %s; %s" % [want, pu, p.purse(), "changed" if str(p.items()) != it else "as before", seen().left(500)])
			await shot("wares_" + who)
			var pu2 := p.purse()
			for b: BaseButton in buttons():
				if words(b).containsn("copper") and not words(b).containsn("sell"):
					await click(b)
					await wait_(40)
					o_("   of the wares he clicks '%s': purse %d -> %d; %s" % [words(b) if is_instance_valid(b) else "(gone)", pu2, p.purse(), seen().left(500)])
					break
			await shot("bought_" + who)
			await counter(who)
			await shut()
			var f := p.v.player_actor.global_position
			await p.walk_keys(f + Vector3(4, 0, 4), 0.5, 3.0)
			o_("   out: panel '%s', pointer caught again %s, he walks %.1f m" % [p.panel(), Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, f.distance_to(p.v.player_actor.global_position)])
			break
	if Array(OS.get_cmdline_user_args()).has("bed"):
		await bed()
	o_("END. pointer caught %d times; errors %d %s" % [no_pointer, p.trap.count, str(p.trap.lines).left(1500)])
	quit(0)


## The one window to buy and sell, by the mouse alone: a ware of his is laid on the counter and the deal made; then a thing of one's own.
func counter(who: String) -> void:
	for mine: bool in [false, true]:
		var lines: Array = root.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is TradeRowT and (c as Control).is_visible_in_tree() and String(c.get(&"place")).begins_with("mine") == mine)
		o_("   %s: %d lines: %s" % ["his own things" if mine else who + "'s wares", lines.size(), str(lines.map(func(c: Control) -> String: return "%s %s%s" % [c.get(&"words"), c.get(&"price"), " (not taken)" if c.get(&"quiet") else ""])).left(1500)])
		var pick: Control = null
		for c: Control in lines:
			if not c.get(&"quiet") and int(c.get(&"price")) > 0 and (mine or int(c.get(&"price")) <= p.purse()) and not (mine and bool(c.get(&"worn"))):
				if pick == null or int(c.get(&"price")) < int(pick.get(&"price")):
					pick = c
		if pick == null:
			o_("   nothing to lay on the counter")
			continue
		var t := "%s %s" % [pick.get(&"words"), pick.get(&"price")]
		await click(pick)
		await wait_(20)
		o_("   a click on '%s': %s" % [t, seen().right(700)])
		await shot("counter_%s_%s" % [who, "mine" if mine else "his"])
		var pu := p.purse()
		await press("ActButton")
		await wait_(30)
		o_("   the deal: purse %d -> %d; he has %s" % [pu, p.purse(), str(p.items()).left(500)])


## The bed at the bar by the mouse: in at the door, E at the bar, and a click on the room.
func bed() -> void:
	ValleyOrientation.pass_minutes(p.v, int(fposmod(20.0 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS
	await wait_(200)
	await p.close_all()
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await p.go(door + od * 2.0, 0.6, true)
	await p.walk_keys(door - od * 1.8, 0.4, 8.0)
	await p.walk_keys(FlagonDoor.of(p.v).rest_point(Vector3.ZERO), 0.5, 10.0)
	p.look_at(FlagonHall.of(p.v).at("bed"))
	await wait_(60)
	o_("at the bar: '%s'" % p.hud_prompt())
	await p.key("E")
	await wait_(80)
	o_("its page: pointer %s; %s" % ["free" if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED else "CAUGHT   <<<<<", seen().left(900)])
	await shot("bed_page")
	var pu := p.purse()
	if await press("I need a bed"):
		await wait_(60)
		o_("   Marta: %s" % seen().left(600))
		await press("I'll take it")
		await wait_(900)
		o_("slept: %s, purse %d -> %d; %s" % [p.clock_str(), pu, p.purse(), seen().left(500)])
		await shot("morning")
		return
	if await press("sleep until"):
		await wait_(700)
		o_("slept: %s, purse %d -> %d; %s" % [p.clock_str(), pu, p.purse(), seen().left(500)])
		await shot("morning")


func find_b(part_: String) -> BaseButton:
	for b: BaseButton in buttons():
		if words(b).containsn(part_) or String(b.name).containsn(part_):
			return b
	return null


func press(part_: String) -> bool:
	var b := find_b(part_)
	if b == null:
		o_("no button '%s' on the screen; there are %s" % [part_, str(buttons().map(words)).left(700)])
		return false
	var w := words(b)
	var was := seen()
	if not await click(b):
		return false
	o_("clicked '%s': %s" % [w, "the screen changed" if seen() != was else "NOTHING CHANGED   <<<<<"])
	return true


func page(k: String, name: String) -> void:
	await p.key(k)
	await wait_(60)
	o_("%s: panel '%s', pointer %s: %s" % [name, p.panel(), "free" if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED else "CAUGHT   <<<<<", seen()])
	await shot(name)


## Away with the page by the mouse: whatever says close, back, leave or X; else Esc, and that is written down.
func shut() -> void:
	for w: String in ["close", "leave", "farewell", "back", "×", "✕"]:
		if p.panel() == "" and not p.v._is_any_modal_open():
			return
		var b := find_b(w)
		if b != null:
			await press(w)
			await wait_(30)
	if p.panel() != "" or p.v._is_any_modal_open():
		o_("the page '%s' has nothing to shut it by the mouse   <<<<<; Esc" % p.panel())
		await p.close_all()


func _run() -> void:
	var seed_v := 1
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
		elif s.begins_with("seed="):
			seed_v = int(s.trim_prefix("seed="))
	DirAccess.make_dir_recursive_absolute(out)
	root.scaling_3d_scale = 0.6
	root.disable_3d = true
	p = PT.new(self, "mouse")
	var tmp := OS.get_user_data_dir().path_join("mouse15")
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = FD.make_launcher(self, tmp, "mouse")
	RoomsSwitch.new_journeys = RoomsSwitch.NEW_JOURNEYS
	FlagonDoor.one_verb = true
	await wait_(40)
	await shot("title")
	o_(seen())
	await press("NewGameButton")
	await wait_(30)
	await shot("new_journey")
	o_(seen())
	var spin := la.menu_node.find_child("SeedSpin", true, false) as SpinBox
	if spin != null:
		spin.value = seed_v                          # HARNESS: the world every run plays
	await press("WizardQuickBeginButton")
	var tb := Time.get_ticks_msec()
	while Time.get_ticks_msec() - tb < 600000:
		await process_frame
		if la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done:
			break
	p.v = la.active_world as LivingValley
	p.j = {"ok": p.v != null, "launcher": la, "v": p.v, "tmp": tmp}
	if p.v == null:
		o_("NO VALLEY: %s" % seen())
		await shot("no_valley")
		quit(1)
		return
	o_("the world stands %d s after the click" % ((Time.get_ticks_msec() - tb) / 1000))
	p.t0_tick = p.tick()
	while la.is_veiled() or la.loading_veil().visible:
		await process_frame
	await wait_(240)
	o_("arrival, pointer mode %d: %s" % [Input.mouse_mode, seen()])
	await shot("arrival")
	if Array(OS.get_cmdline_user_args()).has("part=trade"):
		await trade()
		return
	# the question of the arrival, by the mouse
	var bs := buttons()
	o_("buttons on the arrival's card: %s" % str(bs.map(words)))
	if not bs.is_empty():
		await click(bs[0])
		o_("after the click: %s" % seen())
	if p.v._is_any_modal_open() or ValleyOrientation.is_asking(p.v):
		o_("the question still stands: Enter")
		await p.key("ENTER")
	await wait_(120)
	await shot("first_steps")
	for k: Array in [["I", "pack"], ["J", "journal"], ["M", "map"], ["K", "character"]]:
		await page(k[0], k[1])
		await shut()
	# a talk with the nearest, each row by the mouse
	var id := ""
	for t in 5:
		var best := INF
		var at := Vector3.INF
		for o: Dictionary in p.v._deeds_presenter().observers():
			var d := p.v.player_actor.global_position.distance_to(o.pos)
			if d < best:
				best = d
				at = o.pos
				id = str(o.id)
		if at == Vector3.INF:
			break
		await p.go(at, 1.5, true)
		for o: Dictionary in p.v._deeds_presenter().observers():
			if str(o.id) == id:
				p.look_at(o.pos)
		await wait_(40)
		if p.hud_prompt().containsn("speak") or p.hud_prompt().containsn("talk"):
			break
	o_("before %s: '%s'" % [id, p.hud_prompt()])
	await shot("before_a_talk")
	await page("E", "talk")
	for t2 in 4:
		var rows := buttons().filter(func(b: BaseButton) -> bool: return words(b).length() > 6 and not ["farewell", "leave", "threat", "bribe", "steal"].any(func(w: String) -> bool: return words(b).containsn(w)))
		if rows.is_empty():
			break
		var b2 := rows[mini(t2, rows.size() - 1)] as BaseButton
		var w2 := words(b2)
		await click(b2)
		await wait_(40)
		o_("   row '%s': %s" % [w2, seen()])
		await shot("talk_row")
	await shut()
	# a stall: trade by the mouse
	ValleyOrientation.pass_minutes(p.v, int(fposmod(10.0 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS: ten in the morning
	await wait_(180)
	await p.close_all()
	var stalls: Array = p.v._deeds_presenter().observers().filter(func(o: Dictionary) -> bool: return ["dain", "merchant", "trader", "keeper", "smith"].any(func(w: String) -> bool: return str(o).containsn(w)))
	o_("who may sell: %s" % str(stalls.map(func(o: Dictionary) -> String: return str(o.id))))
	for o2: Dictionary in stalls.slice(0, 4):
		await p.go(o2.pos, 1.6, true)
		p.look_at(o2.pos)
		await wait_(40)
		o_("at %s: '%s'" % [str(o2.id), p.hud_prompt()])
		if p.hud_prompt().containsn("trade") or p.hud_prompt().containsn("buy") or p.hud_prompt().containsn("stall"):
			await page("E", "trade")
			var pu := p.purse()
			for w3: String in ["buy", "+", "sell"]:
				if find_b(w3) != null:
					await press(w3)
					await wait_(30)
					o_("   purse %d -> %d: %s" % [pu, p.purse(), seen()])
					await shot("trade_%s" % w3.replace("+", "more"))
			await shut()
			break
	# the arms put away, from behind and from the side; then the lens indoors
	await wait_(600)
	for side: Array in [["stands_behind", 0.0], ["stands_side", PI * 0.5]]:
		p.v.player_ctrl.cam_yaw += float(side[1])
		await wait_(40)
		await shot(side[0])
	var e := FlagonDoor.of(p.v).entry()
	await p.go((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 2.0, 0.5, true)
	await shot("the_flagon")
	await p.walk_keys((e["door"] as Vector3) - (e["out_dir"] as Vector3) * 2.0, 0.5, 10.0)
	await wait_(60)
	for q in 4:
		p.v.player_ctrl.cam_yaw += PI * 0.5
		await wait_(40)
		await shot("indoors_%d" % q)
	await p.key("ESC")
	await wait_(40)
	o_("Esc: %s" % seen())
	await shot("pause")
	o_("END. pointer caught %d times; errors %d %s" % [no_pointer, p.trap.count, str(p.trap.lines).left(1500)])
	quit(0)
