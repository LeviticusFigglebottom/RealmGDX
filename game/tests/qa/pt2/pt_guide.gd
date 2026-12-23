extends SceneTree
## QA: HOW_TO_PLAY.txt goes out in the zip; does each of its lines hold? New Journey by clicks (seed 1), then:
##   part=places  each place the guide names: set down 7 m off (HARNESS), the last metres by W, the HUD's words, E, what opens
##   part=keys    each key of the guide's list: pressed in the valley, what opened, was said or changed; then Esc
## Run: ... --script res://tests/qa/pt2/pt_guide.gd -- part=keys
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var part := "keys"
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			part = s.trim_prefix("part=")
	p = PT.new(self, "guide_" + part)
	if not await p.boot_clicks("", 1):
		quit(1)
		return
	print("[guide] arrival %s at %s, card '%s'" % [p.clock_str(), str(p.body_state()), p.goal()])
	if part == "keys":
		await keys()
	else:
		await places()
	print("[guide] errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)


func said_since(n0: int) -> Array:
	return p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text))


# ---------------------------------------------------------------- places

func places() -> void:
	var spots: Array = []
	var eco := ValleyEconomyBinding.of(p.v)
	for r: Dictionary in eco.rehost_points(p.v.player_actor.global_position):
		spots.append([String(r.id), r.pos])
	for k: String in ["smithy_yard", "anvil", "watermill", "mill", "shrine", "tavern_door", "barrow_mouth", "dungeon_portal"]:
		if p.v.world.anchors.has(k):
			spots.append([k, p.v.world.world_pos(Vector3(p.v.world.anchors[k]))])
	spots.append(["notice board", ValleyDeeds.NOTICE_BOARD_POS])
	spots.append(["granary", ValleyDeeds.GRANARY_POS])
	print("[guide] anchors: %s" % str(p.v.world.anchors.keys()))
	print("[guide] %d places: %s" % [spots.size(), str(spots.map(func(s: Array) -> String: return "%s %s" % [s[0], str((s[1] as Vector3).snappedf(0.1))]))])
	for s: Array in spots:
		var at: Vector3 = s[1]
		var said := ""
		var how := ""
		for side: Vector3 in [Vector3(0, 0, 7), Vector3(7, 0, 0), Vector3(-7, 0, 0), Vector3(0, 0, -7)]:
			await p.teleport(at + side)
			await p.idle(0.3)
			var left := await p.walk_keys(at, 0.9, 5.0)
			p.look_at(at)
			await p.idle(0.4)
			said = p.hud_prompt()
			how = "from %s, %.1f m left" % [str(side), left]
			if said != "":
				break
		var n0 := p.toasts.size()
		var t0 := p.tick()
		var opened := ""
		if said != "" and not said.containsn("mount"):
			await p.key("E")
			await p.idle(0.8)
			opened = "%s | %s" % [p.panel(), p.card_text().left(260)]
		print("[place] %s | HUD '%s' (%s) | E: %s | said %s | %+d min" % [s[0], said, how, opened, str(said_since(n0)).left(260), p.tick() - t0])
		if p.v._in_dungeon:
			await p.key("E")
			await p.idle(2.0)
		if await p.close_all() == 99:
			print("[place] %s: Esc does not close it, panel '%s'" % [s[0], p.panel()])


# ---------------------------------------------------------------- keys

func snap() -> Dictionary:
	var a := p.v.player_actor
	var d := {"weapon": p.v._active_archetype(), "view": str(p.v.player_ctrl.view), "y": snappedf(a.global_position.y, 0.2), "panel": p.panel(), "modal": p.v._is_any_modal_open()}
	for k: String in ["crouched", "is_crouching", "crouching", "sitting", "is_sitting", "seated", "stance", "combat_style", "blocking", "dodging", "yielding", "state"]:
		var x: Variant = a.get(StringName(k))
		if x != null and typeof(x) in [TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_STRING_NAME]:
			d["actor." + k] = str(x)
	var orb: Variant = p.v.get(&"spell_caster")
	if orb != null:
		for k2: String in ["selected", "spell_index", "current", "substance"]:
			var y: Variant = (orb as Object).get(StringName(k2))
			if y != null:
				d["spell." + k2] = str(y)
	return d


func changed(a: Dictionary, b: Dictionary) -> String:
	var out: Array = []
	for k: String in b:
		if str(a.get(k)) != str(b[k]):
			out.append("%s %s->%s" % [k, str(a.get(k)), str(b[k])])
	return ", ".join(out)


## `kc`: a physical key; held `hold` seconds. What is different while it is held, after it, and what was said.
func press_and_look(line: String, kc: int, hold := 0.0) -> void:
	var n0 := p.toasts.size()
	var before := snap()
	p.raw_key(kc, true)
	await p.idle(maxf(hold, 0.05))
	var during := snap()
	p.raw_key(kc, false)
	await p.idle(0.7)
	var after := snap()
	var shows := p.screen_text(170).replace("\n", " ") if String(after.panel) != "" else ""
	print("[key] %s | %s | %s | said %s | %s" % [line, "nothing" if changed(before, during) == "" and changed(before, after) == "" else "seen",
		"held: %s; after: %s" % [changed(before, during), changed(before, after)], str(said_since(n0)).left(240), shows])
	if String(after.panel) != "" or bool(after.modal):
		if await p.close_all() == 99:
			print("[key] %s: Esc does not close it, panel '%s'" % [line, p.panel()])
		await p.idle(0.3)


func keys() -> void:
	await p.teleport(Vector3(6, 0, 30))
	await p.idle(1.0)
	await press_and_look("C crouch", KEY_C, 0.6)
	await press_and_look("C again", KEY_C, 0.1)
	await press_and_look("Ctrl crouch", KEY_CTRL, 0.6)
	await press_and_look("X sit", KEY_X)
	await p.idle(1.5)
	await press_and_look("X stand", KEY_X)
	await p.idle(1.5)
	await press_and_look("V view", KEY_V)
	await press_and_look("V back", KEY_V)
	await press_and_look("Space jump", KEY_SPACE, 0.25)
	await press_and_look("Alt dodge", KEY_ALT, 0.1)
	await press_and_look("F shove", KEY_F, 0.1)
	await press_and_look("Q next weapon", KEY_Q)
	for n in 4:
		await press_and_look("%d weapon slot" % (n + 1), KEY_1 + n)
	await press_and_look("B style", KEY_B)
	await press_and_look("R stance", KEY_R)
	for n2: int in [KEY_8, KEY_9, KEY_0]:
		await press_and_look("%s stance" % OS.get_keycode_string(n2 as Key), n2)
	await press_and_look("Y held: yield", KEY_Y, 1.6)
	for want in 6:                                      # the staff in hand
		if p.v._active_archetype() == "spell_staff":
			break
		await p.key("Q")
		await p.idle(0.6)
	print("[key] weapon in hand for magic: %s" % p.v._active_archetype())
	for n3: int in [KEY_5, KEY_6, KEY_7]:
		await press_and_look("%s substance" % OS.get_keycode_string(n3 as Key), n3)
	await press_and_look("G cast", KEY_G, 0.1)
	await press_and_look("Tab (guide: next substance AND photo mode)", KEY_TAB)
	await press_and_look("T take", KEY_T)
	await press_and_look("N rest in the valley", KEY_N)
	await press_and_look("H whistle", KEY_H)
	for row: Array in [["J journal", KEY_J], ["I inventory", KEY_I], ["M map", KEY_M], ["; market", KEY_SEMICOLON], ["' crafting", KEY_APOSTROPHE], ["L chronicle", KEY_L],
			["K character", KEY_K], ["P companions", KEY_P], ["O council", KEY_O], ["U standing", KEY_U], ["F11 book", KEY_F11], ["F8 worldline", KEY_F8], ["F7 waypost", KEY_F7],
			["F1 help (not in the guide's list)", KEY_F1], ["\\ ledger (not in the guide)", KEY_BACKSLASH], ["Z companion order (not in the guide)", KEY_Z], ["= quick item (not in the guide)", KEY_EQUAL], ["Esc pause", KEY_ESCAPE]]:
		await press_and_look(row[0], row[1])
	p.raw_key(KEY_J, true)                              # [ ] and Q E turn the pages while a book is open
	await p.idle(0.1)
	p.raw_key(KEY_J, false)
	await p.idle(0.6)
	for kc: int in [KEY_BRACKETRIGHT, KEY_BRACKETLEFT, KEY_E, KEY_Q]:
		var b := p.panel()
		var t := p.screen_text(80)
		p.raw_key(kc, true)
		await p.idle(0.1)
		p.raw_key(kc, false)
		await p.idle(0.6)
		print("[key] %s in a book | %s -> %s%s" % [OS.get_keycode_string(kc as Key), b, p.panel(), "" if t == p.screen_text(80) else " (the page's text changed)"])
	await p.close_all()
	print("[key] F5 %s" % await p.save_key())
	print("[key] F9 %s" % await p.load_key())
