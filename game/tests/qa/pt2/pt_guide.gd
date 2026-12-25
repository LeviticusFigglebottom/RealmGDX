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
	if part == "mage":
		if not await boot_mage():
			quit(1)
			return
	elif not await p.boot_clicks("", 1):
		quit(1)
		return
	print("[guide] arrival %s at %s, card '%s'" % [p.clock_str(), str(p.body_state()), p.goal()])
	if part == "keys":
		await keys()
	elif part == "mage":
		await magic("a mage from New Journey")
	elif part == "staff":
		p.v.action_equip_weapon_in_slot(4, "spell_staff")      # HARNESS: a blade who came by a staff
		await p.idle(0.5)
		await magic("a blade with a staff")
	elif part == "stall":
		await stall_and_rack()
	elif part == "more":
		await more()
	else:
		await places()
	print("[guide] errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)


## New Journey page by page with its Next button, "staff" chosen where the pages offer it.
func boot_mage() -> bool:
	var tmp := OS.get_user_data_dir().path_join("qa3_" + p.tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = preload("res://tests/slice_ws2/test_flagon_door.gd").make_launcher(self, tmp, p.tag)
	for _i in 4:
		await process_frame
	var menu := la.menu_node
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	for _i in 4:
		await process_frame
	(menu.find_child("SeedSpin", true, false) as SpinBox).value = 1
	var chose := false
	for page in 14:
		for _i in 20:
			await process_frame
		var bs: Array = menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree())
		print("[mage] page %d: %s" % [page, " / ".join(bs.map(func(b: Button) -> String: return b.text.replace("\n", " ").left(26) if b.text != "" else String(b.name).left(26))).left(420)])
		if not chose:
			for b: Button in bs:
				if String(b.name) == "Pregen_witch":
					b.pressed.emit()
					chose = true
					print("[mage] chose '%s' (%s)" % [b.text, b.name])
					break
			for _i in 5:
				await process_frame
		var nx := menu.find_child("WizardNextButton", true, false) as Button
		if nx == null or not nx.is_visible_in_tree() or nx.disabled:
			var last := menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled and b.text.containsn("begin"))
			print("[mage] the last page's buttons: %s" % str(last.map(func(b: Button) -> String: return "%s '%s'" % [b.name, b.text])))
			if last.is_empty():
				break
			nx = last[-1]
		nx.pressed.emit()
		for _i in 40:
			await process_frame
		if la.active_world is LivingValley:
			break
	for _i in 30:
		await physics_frame
	p.v = la.active_world as LivingValley
	p.j = {"ok": p.v != null, "launcher": la, "v": p.v, "tmp": tmp}
	if p.v == null:
		return false
	p.t0_tick = p.tick()
	await p.frames(90)
	print("[mage] in the valley, a staff chosen: %s" % chose)
	return true


func readied() -> String:
	return String(p.v._valley_spells().element_of(0))


func magic(who: String) -> void:
	await p.teleport(Vector3(6, 0, 30))
	for _q in 6:
		if p.v._active_archetype() == "spell_staff":
			break
		await p.key("Q")
		await p.idle(0.6)
	print("[magic] %s: in hand %s, readied %s" % [who, p.v._active_archetype(), readied()])
	for kc: int in [KEY_5, KEY_6, KEY_7, KEY_TAB, KEY_TAB]:
		var n0 := p.toasts.size()
		var a := readied()
		p.raw_key(kc, true)
		await p.idle(0.1)
		p.raw_key(kc, false)
		await p.idle(0.6)
		print("[magic] %s: readied %s -> %s, in hand %s, panel '%s', said %s" % [OS.get_keycode_string(kc as Key), a, readied(), p.v._active_archetype(), p.panel(), str(said_since(n0))])
		await p.close_all()
	var n1 := p.toasts.size()
	var shots := p.v.player_projectiles_root.get_child_count()
	await p.key("G")
	for _k in 40:
		await p.idle(0.03)
		if p.v.player_projectiles_root.get_child_count() != shots:
			break
	print("[magic] G: projectiles %d -> %d, said %s" % [shots, p.v.player_projectiles_root.get_child_count(), str(said_since(n1))])


## What the first pass left open: panels my eyes missed (F7, F1), dodge and shove seen as they happen, the grain's button as it reads,
## the two places the first walk did not reach, the rack and the forge.
func more() -> void:
	await p.teleport(Vector3(6, 0, 30))
	await p.idle(0.8)
	var sp: Variant = (p.j.launcher as RealmLauncher).realm_travel_signpost
	await p.key("F7")
	await p.idle(0.8)
	print("[more] F7: waypost open %s: %s" % [str(sp != null and bool(sp.get("_overlay_open"))), visible_text(sp as Node)])
	await p.key("ESC")
	await p.idle(0.5)
	print("[more] Esc: waypost open %s, panel '%s'" % [str(sp != null and bool(sp.get("_overlay_open"))), p.panel()])
	await p.close_all()
	await p.key("F1")
	await p.idle(0.5)
	print("[more] F1: help visible %s: %s" % [p.v.hud.is_help_visible(), visible_text(p.v.hud.controls_help)])
	await p.key("F1")
	var from := p.v.player_actor.global_position
	p.raw_key(KEY_ALT, true)
	await p.idle(0.1)
	p.raw_key(KEY_ALT, false)
	await p.idle(0.8)
	print("[more] Alt: moved %.1f m" % from.distance_to(p.v.player_actor.global_position))
	for spot: Array in [["herbalist", null], ["flagon", null], ["rack", null], ["forge", Vector3(25.0, 0, 12.0)]]:
		var at := Vector3.ZERO
		match String(spot[0]):
			"herbalist":
				for r: Dictionary in ValleyEconomyBinding.of(p.v).rehost_points(from):
					if String(r.id) == "herbalist_glade":
						at = r.pos
			"flagon":
				at = FlagonDoor.of(p.v).entry()["door"]
			"rack":
				for k: String in ["armory_rack", "smith_rack", "weapon_rack"]:
					var st: Dictionary = p.v.combat_encounters.get_target_status(k)
					if st.has("pos"):
						at = st.pos
			_:
				at = spot[1]
		var seen := {}
		for k2 in 8:
			var dir := Vector3(sin(k2 * TAU / 8.0), 0, cos(k2 * TAU / 8.0))
			await p.teleport(at + dir * 6.0)
			await p.idle(0.2)
			var left := await p.walk_keys(at, 0.9, 4.0)
			await p.idle(0.3)
			seen["%d deg" % (k2 * 45)] = "%.1f m '%s'" % [left, p.hud_prompt()]
		print("[more] %s at %s: %s" % [spot[0], str(at.snappedf(0.1)), JSON.stringify(seen)])
	for o: Dictionary in p.v._deeds_presenter().observers():
		if ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) == 0:
			continue
		await p.go(o.pos, 1.8)
		if p.hud_prompt().containsn("trade"):
			await p.key("E")
			await p.idle(1.0)
			print("[more] the stall: %s" % visible_text(p.v.hud_orchestrator.interaction_card))
			await p.close_all()
			break


func stall_and_rack() -> void:
	await p.key("F1")
	await p.idle(0.5)
	print("[f1] %s" % visible_text(p.v.hud.controls_help))
	await p.key("F1")
	p.v.player_actor.hp = 40.0
	await p.key("I")
	await p.idle(0.6)
	await p.close_all()
	var h0 := p.v.player_actor.hp
	var nt := p.toasts.size()
	await p.key("EQUAL")
	await p.idle(1.0)
	print("[=] health %.0f -> %.0f, said %s" % [h0, p.v.player_actor.hp, str(said_since(nt))])
	for round_n in 3:
		for o: Dictionary in p.v._deeds_presenter().observers():
			if ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) == 0:
				continue
			await p.go(o.pos, 1.8)
			if p.hud_prompt().containsn("trade"):
				await p.key("E")
				await p.idle(1.0)
				print("[stall] %s" % visible_text(p.v.hud_orchestrator.interaction_card))
				await p.close_all()
				round_n = 9
				break
		if round_n == 9:
			break
	for c: Vector3 in [Vector3(22, 0, 16), Vector3(25, 0, 12), Vector3(19, 0, 12), Vector3(28, 0, 14), Vector3(28, 0, 8), Vector3(16, 0, 14)]:
		await p.teleport(c)
		await p.idle(0.2)
		var ce := p.v.combat_encounters.get_nearest_interactable(p.v.player_actor.global_position, Vector3.ZERO, 14.0)
		if String(ce.get("prompt", "")).containsn("rack"):
			await p.go(ce.pos, 1.3)
			p.look_at(ce.pos)
			await p.idle(0.4)
			print("[rack] HUD '%s'" % p.hud_prompt())
			var n0 := p.toasts.size()
			await p.key("E")
			await p.idle(1.0)
			print("[rack] page open %s: %s, said %s" % [str(p.v._exchange_open()), await all_text(p.v.valley_gear), str(said_since(n0))])
			await p.close_all()
			return
	print("[rack] not found")


func visible_text(n: Node) -> String:
	var out: Array = []
	if n != null:
		_words(n, out)
	return " | ".join(out).left(900)


func _words(n: Node, out: Array) -> void:
	if (n is CanvasItem and not (n as CanvasItem).visible) or (n is CanvasLayer and not (n as CanvasLayer).visible):
		return
	var t := ""
	if n is Label:
		t = (n as Label).text
	elif n is RichTextLabel:
		t = (n as RichTextLabel).get_parsed_text()
	elif n is Button:
		t = (n as Button).text
	if t.strip_edges() != "":
		out.append(t.strip_edges().replace("\n", " "))
	for c: Node in n.get_children():
		_words(c, out)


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


## The rack's whole list: every row picked once, its name, kind and price as they stand on the page.
func all_text(n: Node) -> String:
	var out: Array = []
	for i in 60:
		var rows: Array = n.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not ["Close", "Buy", "Sell", "For sale", "Your pack"].has(b.text))
		if i >= rows.size():
			break
		(rows[i] as Button).pressed.emit()
		for _i in 4:
			await process_frame
		out.append(visible_text(n).get_slice("Your pack | ", 1).left(80))
	return "\n    ".join(out)
