extends RefCounted
## QA play 2: shared driver for the three players (trader, lord, chaos-maker). Not a test: preload it.
##
##   const QP := preload("res://tests/qa2/qa_play_common.gd")
##   var p := QP.new(self, "trader")
##   await p.boot("trade")                    # Title -> New Journey -> "A Merchant's Life" -> Begin Journey (buttons)
##   await p.survey()                         # every use point the interact key can reach in town, with its prompt
##   await p.visit("counting", ["loan"])      # walk there, press E, read what opened, click a choice, Esc out
##
## Honest about what is a player command and what is not:
##   - Title, New Journey, the way to begin and Begin Journey are Button.pressed emits (a click on that button).
##   - Walking is LifeJourney's: the body is stood on the ground one physics frame at a time along a straight line
##     at a run (7 m/s), and its facing is set; the move keys and the mouse are not used. Doors and walls are not
##     checked: the body passes through them.
##   - E, Esc, quick save/load and the panel keys go through LivingValley._unhandled_input as InputEventActions.
##   - A card's choice is a Button.pressed emit (a click).
##   - The survey stands the body on a grid over the town to learn where every prompt is (a map the player would
##     build by walking about; it is not a player act and is logged as such).
## Every stop is logged with the clock, the place, the prompt, what was pressed, and what changed.

const LJ := preload("res://tests/life/life_journey.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const ZF := preload("res://tests/z/test_z_belorgard_fit.gd")      # side_answers: the systems that read E themselves
const RUN_MPS := 7.0
const BOUNDS := Rect2(-90.0, -90.0, 180.0, 175.0)
const GRID_M := 2.5

var tree: SceneTree
var tag := ""
var launcher: RealmLauncher = null
var v: LivingValley = null
var points := {}            # target id -> {id, kind, prompt, stand: Vector3, at: Vector3, yaw}
var timeline: Array = []    # one row a stop
var buckets := {}           # ten-minute bucket -> counts
var toast_lines: Array = [] # every toast line seen, in order {min, text}
var _toasts_shown0 := 0
var _seen_words := {}
var _seen_panels := {}
var _seen_prompts := {}
var keys_pressed := 0
var stuck := 0
var boot_info := {}
var start_tick := 0
var notes: Array = []       # findings the driver itself notices (dead ends, no-ops)


func _init(p_tree: SceneTree, p_tag: String) -> void:
	tree = p_tree
	tag = p_tag


func frames(n: int) -> void:
	for _i in n:
		await tree.process_frame


func tick() -> int:
	return int(v.session._current_chronicle_tick())


## The Chronicle steps an hour at a time (LivingClock.DEFAULT_STEP_MINUTES); the sky clock gives the minute within it.
func fine_tick() -> int:
	var t := tick()
	if v.atmosphere_rig != null:
		var sky := int(floor(v.atmosphere_rig.get_hour() * 60.0 + 0.0001))
		t += clampi(posmod(sky - posmod(t, 1440), 1440), 0, 59)
	return t


func clock() -> String:
	var t := fine_tick()
	var el := t - start_tick
	return "d%d %02d:%02d (+%dh%02d)" % [int(t / 1440), int(posmod(t, 1440) / 60), posmod(t, 60), int(el / 60), posmod(el, 60)]


func purse() -> int:
	return int(v.session.surfaces.coin_of(v.local_slot))


# ---------------------------------------------------------------- boot

## Title -> New Journey -> a way to begin -> Begin Journey, by the buttons a player clicks.
func boot(experience_id: String, seed_val := 11, crown := "") -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("qa_play_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	launcher = FD.make_launcher(tree, tmp, tag)
	await frames(4)
	var menu := launcher.menu_node
	var ng := menu.find_child("NewGameButton", true, false) as Button
	var info := {"new_game_button": ng != null}
	if ng != null:
		ng.pressed.emit()
	else:
		menu.start_new_game_flow(1)
	await frames(3)
	var row := menu.find_child("ExperienceRow", true, false)
	var labels: Array = []
	if row != null:
		for b: Node in row.get_children():
			if b is Button:
				labels.append((b as Button).text)
	info["ways"] = labels
	var spin := menu.find_child("SeedSpin", true, false)
	if spin != null and spin is SpinBox:
		(spin as SpinBox).value = seed_val          # the player types a seed (reproducible runs)
		info["seed_typed"] = seed_val
	await frames(2)
	var eb := menu.find_child("Experience_" + experience_id, true, false) as Button
	info["experience_button"] = eb != null
	if eb != null:
		eb.pressed.emit()
	await frames(2)
	if crown != "":                       # "Rule a Realm" offers up to three crowns: that card, clicked
		var cb: Button = null
		var t_count := Time.get_ticks_msec()
		while cb == null and Time.get_ticks_msec() - t_count < 60000:
			await frames(1)
			cb = menu.find_child("Crown_" + crown, true, false) as Button
		info["crown_button"] = cb != null
		if cb != null:
			cb.pressed.emit()
			await frames(2)
			var chosen := menu.find_child("Crown_" + crown, true, false) as Button
			info["crown_card"] = " / ".join(chosen.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)) if chosen != null else ""
	var pitch := menu.find_child("ExperiencePitch", true, false) as Label
	info["pitch"] = pitch.text if pitch != null else ""
	info["experience_id"] = String(menu.get(&"experience_id"))
	var qb := menu.find_child("WizardQuickBeginButton", true, false) as Button
	info["begin_button"] = qb != null and qb.visible
	var t_boot := Time.get_ticks_msec()
	if qb != null:
		qb.pressed.emit()
	await frames(8)
	for _i in 30:
		await tree.physics_frame
	info["boot_ms"] = Time.get_ticks_msec() - t_boot
	var status := menu.find_child("WizardStatusLabel", true, false) as Label
	info["status"] = status.text if status != null else ""
	v = launcher.active_world as LivingValley
	info["ok"] = v != null and v.session != null
	boot_info = info
	if not bool(info["ok"]):
		return info
	start_tick = tick()
	_toasts_shown0 = int(v.hud.toasts_shown)
	var me := 0
	for pl in v.session.chronicle.call(&"players"):
		if int((pl as Dictionary).get("slot", -1)) == 0:
			me = int((pl as Dictionary).get("person", 0))
	info["person"] = me
	info["journey"] = str(v.session.journey.get("experience", {}))
	info["purse"] = purse()
	info["who"] = _who(me)
	info["start"] = clock()
	print("[%s] BOOT %s" % [tag, JSON.stringify(info)])
	return info


func _who(pid: int) -> String:
	var ch: Object = v.session.chronicle
	if ch != null and ch.has_method(&"get_notables"):
		for n: Variant in ch.call(&"get_notables", 0):
			if int((n as Dictionary).get("id", 0)) == pid:
				return "%s (%s)" % [String((n as Dictionary).get("name", "")), String((n as Dictionary).get("role", ""))]
	return "person %d" % pid


# ---------------------------------------------------------------- survey

## Stands on a grid over the town and asks the key's own pick at four facings: every use point and its prompt.
func survey(label := "") -> Dictionary:
	var keep := v.player_actor.global_position
	var x := BOUNDS.position.x
	var n := 0
	var t0 := Time.get_ticks_msec()
	while x <= BOUNDS.end.x:
		var z := BOUNDS.position.y
		while z <= BOUNDS.end.y:
			LJ.stand(v, Vector3(x, 0.0, z))
			for sid: String in ZF.side_answers(v):
				if not points.has(sid):
					var hp := ""
					if v.hud.has_method(&"_resolve_parent_proximity_prompt"):
						hp = String(v.hud._resolve_parent_proximity_prompt(v, v.player_actor.global_position))
					points[sid] = {"id": sid, "kind": "side", "prompt": hp, "stand": Vector3(x, 0.0, z), "at": Vector3(x, 0.0, z), "yaw": 0.0, "d": 0.0}
			for yaw: float in [0.0, PI * 0.5, PI, PI * 1.5]:
				v.player_actor.face_yaw = yaw
				var t := v.interact_target()
				if t.is_empty():
					continue
				var id := String(t.get("id", ""))
				var at: Vector3 = t.get("pos", Vector3.ZERO)
				var d := Vector2(at.x - x, at.z - z).length()
				if not points.has(id) or d < float(points[id]["d"]):
					var pr := v.interact_prompt()
					points[id] = {"id": id, "kind": String(t.get("kind", "")), "prompt": pr, "stand": Vector3(x, 0.0, z), "at": at, "yaw": yaw, "d": d}
			n += 1
			z += GRID_M
		x += GRID_M
	# Beyond the grid: every grounded prop and land place the valley put down (a player finds them on the map).
	var far: Array = []
	var gp := ValleyGroundedProps.of(v)
	if gp != null:
		for pid: Variant in gp.placed:
			var rec: Dictionary = gp.placed[pid]
			far.append(rec.get("use", rec.get("pos", Vector3.ZERO)))
	var vl := ValleyLand.of(v)
	if vl != null:
		for lid: Variant in vl.places:
			far.append((vl.places[lid] as Dictionary)["pos"])
	for at: Variant in far:
		if not (at is Vector3):
			continue
		for dx: float in [-1.5, 0.0, 1.5]:
			for dz: float in [-1.5, 0.0, 1.5]:
				var sx := (at as Vector3).x + dx
				var sz := (at as Vector3).z + dz
				LJ.stand(v, Vector3(sx, 0.0, sz))
				for yaw: float in [0.0, PI * 0.5, PI, PI * 1.5]:
					v.player_actor.face_yaw = yaw
					var t := v.interact_target()
					if t.is_empty():
						continue
					var id := String(t.get("id", ""))
					var tp: Vector3 = t.get("pos", Vector3.ZERO)
					var d := Vector2(tp.x - sx, tp.z - sz).length()
					if not points.has(id) or d < float(points[id]["d"]):
						points[id] = {"id": id, "kind": String(t.get("kind", "")), "prompt": v.interact_prompt(), "stand": Vector3(sx, 0.0, sz), "at": tp, "yaw": yaw, "d": d}
	LJ.stand(v, keep)
	await frames(2)
	var by_kind := {}
	for id: String in points:
		var k := String(points[id]["kind"])
		by_kind[k] = int(by_kind.get(k, 0)) + 1
	print("[%s] SURVEY %s: %d spots, %d use points in %d ms; by kind %s" % [tag, label, n, points.size(), Time.get_ticks_msec() - t0, str(by_kind)])
	var ids: Array = points.keys()
	ids.sort()
	for id: String in ids:
		var p: Dictionary = points[id]
		print("   %-44s %-12s at (%.0f,%.0f)  %s" % [id.left(44), String(p.kind), (p.at as Vector3).x, (p.at as Vector3).z, String(p.prompt)])
	return by_kind


## Use points whose id or prompt holds any of the words (case-insensitive).
func find(words: Array) -> Array:
	var out: Array = []
	for id: String in points:
		var p: Dictionary = points[id]
		var hay := (id + " " + String(p.prompt)).to_lower()
		for w: String in words:
			if hay.contains(w.to_lower()):
				out.append(p)
				break
	return out


# ---------------------------------------------------------------- moving

## Round 2 (AUDIT1_ORDERS rule 1): walk by keys first, W held with the camera turned toward the goal and Shift for a
## run; only where the keys stop making progress for 3 s (a wall, a fence, a crowd) does the old stand-along-a-line
## carry the body the rest, and that is counted in `walk_stats` and logged with what blocked it.
var load_ms: Array = []
var walk_stats := {"keys": 0, "keys_m": 0.0, "stepped": 0, "stepped_m": 0.0}
var stuck_spots: Array = []
var not_player_acts := 0     # Round 3: every fallback that is not a player act (Esc by code, a card closed by code)


func run_to(to: Vector3, stop_short := 0.0) -> float:
	var start_p := v.player_actor.global_position
	var total := Vector2(to.x - start_p.x, to.z - start_p.z).length()
	var t0 := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var best := INF
	var best_t := t0
	var left := total
	while true:
		var p := v.player_actor.global_position
		left = Vector2(to.x - p.x, to.z - p.z).length()
		if left <= maxf(stop_short, 1.0) or v._is_any_modal_open() or Time.get_ticks_msec() - t0 > 120000:
			break
		var dv := Vector2(to.x - p.x, to.z - p.z)
		if v.player_ctrl != null:
			v.player_ctrl.cam_yaw = atan2(-dv.x, -dv.y)
		LJ.face(v, to)
		await tree.physics_frame
		if left < best - 0.3:
			best = left
			best_t = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - best_t > 3000:
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await frames(2)
	walk_stats["keys"] += 1
	walk_stats["keys_m"] += maxf(0.0, total - left)
	if left <= maxf(stop_short, 1.0) + 0.5 or v._is_any_modal_open():
		return total
	stuck += 1
	var here := v.player_actor.global_position
	stuck_spots.append({"min": int(fine_tick() - start_tick), "pos": "(%.1f,%.1f,%.1f)" % [here.x, here.y, here.z], "to": "(%.1f,%.1f)" % [to.x, to.z], "left_m": snappedf(left, 0.1)})
	print("[%s]   STUCK by keys %.0f m short at %s heading (%.0f,%.0f): stepping the rest" % [tag, left, stuck_spots[-1]["pos"], to.x, to.z])
	walk_stats["stepped"] += 1
	walk_stats["stepped_m"] += left
	return await _step_line(to, stop_short) + (total - left)


func _step_line(to: Vector3, stop_short := 0.0) -> float:
	var from := v.player_actor.global_position
	var flat := Vector2(to.x - from.x, to.z - from.z)
	var d := maxf(0.0, flat.length() - stop_short)
	var dir := flat.normalized() if flat.length() > 0.001 else Vector2.ZERO
	var n := maxi(1, ceili(d / (RUN_MPS / float(Engine.physics_ticks_per_second))))
	for i in range(1, n + 1):
		var f := d * float(i) / n
		LJ.stand(v, Vector3(from.x + dir.x * f, 0.0, from.z + dir.y * f), to)
		await tree.physics_frame
	return d


## Walk to the spot the survey found for this use point and face it as the survey did.
func go_to_point(p: Dictionary) -> bool:
	await run_to(p.stand)
	v.player_actor.face_yaw = float(p.yaw)
	await frames(2)
	if String(p.kind) == "side":
		return ZF.side_answers(v).has(String(p.id))
	if String(v.interact_target().get("id", "")) == String(p.id):
		return true
	# The use point may move (a person) or the hour changes what is in reach: try the four facings and a step closer.
	for step: float in [0.0, 0.8, 1.6]:
		var at: Vector3 = p.at
		var here := v.player_actor.global_position
		var toward := (Vector3(at.x, 0.0, at.z) - Vector3(here.x, 0.0, here.z))
		if toward.length() > 0.5 and step > 0.0:
			LJ.stand(v, here + toward.normalized() * step)
		for yaw: float in [0.0, PI * 0.5, PI, PI * 1.5]:
			v.player_actor.face_yaw = yaw
			if String(v.interact_target().get("id", "")) == String(p.id):
				return true
		LJ.face(v, at)
		if String(v.interact_target().get("id", "")) == String(p.id):
			return true
	return false


# ---------------------------------------------------------------- keys and panels

## One key press and release through Input (the viewport routes it to every handler, as a real key would).
func press(action: StringName) -> void:
	keys_pressed += 1
	_bucket()["keys"] = int(_bucket().get("keys", 0)) + 1
	Input.parse_input_event(LJ.action_event(action, true))
	await frames(2)
	Input.parse_input_event(LJ.action_event(action, false))
	await frames(2)


## The open interaction card: the HUD's own, or a system's own card (a presenter not bound to the HUD).
func card() -> Control:
	var c: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if c != null and bool(c.call(&"is_open")):
		return c
	for n: Node in tree.root.find_children("*", "Control", true, false):
		var sc: Script = n.get_script()
		if sc != null and sc.resource_path.ends_with("ui/interaction_card.gd") and (n as Control).is_visible_in_tree():
			return n as Control
	return c


func card_open() -> bool:
	var c := card()
	return c != null and bool(c.call(&"is_open"))


## What the open card says: title, body, notice, facts and its choices (id, text, enabled, hint).
func read_card() -> Dictionary:
	if not card_open():
		return {}
	var c := card()
	var spec: Dictionary = c.get(&"_spec")
	var ch: Array = []
	for i in 16:
		var b: Button = c.call(&"choice_button_at", i) as Button
		if b == null:
			break
		ch.append({"id": String(b.get_meta(&"choice_id", "")), "text": b.text, "on": not b.disabled, "hint": b.tooltip_text})
	var note: Dictionary = spec.get("notice", {})
	return {"title": String(spec.get("title", "")), "body": String(spec.get("body", "")).left(400),
		"notice": (String(note.get("title", "")) + ": " + String(note.get("text", ""))).left(300), "choices": ch}


## Visible text on the screens that are not the HUD's resting state (talk panel, exchange, screens).
func visible_text(root: Node, out: Array, depth := 0) -> void:
	if depth > 40 or out.size() > 60:
		return
	for c: Node in root.get_children():
		if c is CanvasItem and not (c as CanvasItem).visible:
			continue
		if c is Label and (c as Label).text.strip_edges() != "":
			out.append((c as Label).text.strip_edges().left(160))
		elif c is RichTextLabel and (c as RichTextLabel).get_parsed_text().strip_edges() != "":
			out.append((c as RichTextLabel).get_parsed_text().strip_edges().left(160))
		elif c is Button and (c as Button).text.strip_edges() != "":
			out.append("[" + (c as Button).text.strip_edges().left(80) + "]" + (" (off)" if (c as Button).disabled else ""))
		visible_text(c, out, depth + 1)


func modal_state() -> String:
	var o := v.hud_orchestrator
	var parts: Array = []
	if card_open():
		parts.append("card")
	if o != null:
		if o.is_dialogue_open(): parts.append("talk")
		if o.is_screens_open(): parts.append("screens")
		if o.is_notice_board_open(): parts.append("notice_board")
		if o.is_atlas_open(): parts.append("atlas")
		if o.is_codex_open(): parts.append("codex")
	if v._exchange_open():
		parts.append("exchange")
	if v.hud != null and v.hud.is_any_overlay_open():
		parts.append("hud_overlay")
	if v.activity_stations != null and is_instance_valid(v.activity_stations) and v.activity_stations.is_modal_open():
		parts.append("station")
	if v.is_road_encounter_open(): parts.append("road_encounter")
	if ValleyOrientation.is_asking(v): parts.append("asking")
	return "+".join(parts)


func click_choice(want: Array) -> String:
	## Clicks the first enabled card choice whose id or text holds one of the words, in the order of `want`.
	var c := read_card()
	if c.is_empty():
		return ""
	for w: String in want:
		for ch: Dictionary in c.choices:
			if bool(ch.on) and (String(ch.id).to_lower().contains(w.to_lower()) or String(ch.text).to_lower().contains(w.to_lower())):
				if _press_on(card(), String(ch.id)):
					keys_pressed += 1
					_bucket()["keys"] = int(_bucket().get("keys", 0)) + 1
					await frames(4)
					return String(ch.id)
	return ""


func _press_on(c: Control, id: String) -> bool:
	if c == null:
		return false
	for i in 16:
		var b: Button = c.call(&"choice_button_at", i) as Button
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			if b.disabled:
				return false
			b.pressed.emit()
			return true
	return false


## Any visible Button (talk panel, exchange, screens) whose text holds the word: clicked.
func click_button(word: String, root: Node = null) -> String:
	var r := root if root != null else (v as Node)
	var b := _find_button(r, word.to_lower(), 0)
	if b == null:
		return ""
	var said := b.text                 # the panel builds its buttons anew on the press
	b.pressed.emit()
	keys_pressed += 1
	await frames(4)
	return said


func _find_button(root: Node, w: String, depth: int) -> Button:
	if depth > 40:
		return null
	for c: Node in root.get_children():
		if c is CanvasItem and not (c as CanvasItem).visible:
			continue
		if c is Button and not (c as Button).disabled and (c as Button).text.to_lower().contains(w):
			return c as Button
		var f := _find_button(c, w, depth + 1)
		if f != null:
			return f
	return null


func close_all() -> void:
	for _i in 6:
		if not v._is_any_modal_open():
			break
		# Esc is bound to ui_cancel, menu_back and dialogue_close: a real key press matches all three.
		for act: StringName in [&"dialogue_close", &"ui_cancel"]:
			Input.parse_input_event(LJ.action_event(act, true))
			await frames(2)
			Input.parse_input_event(LJ.action_event(act, false))
			await frames(2)
			if not v._is_any_modal_open():
				break
		if not v._is_any_modal_open():
			break
		not_player_acts += 1      # Esc through the valley's handler directly: not a player act (counted)
		v._unhandled_input(LJ.action_event(&"ui_cancel", true))
		await frames(1)
		v._unhandled_input(LJ.action_event(&"ui_cancel", false))
		await frames(1)
	if card_open():
		not_player_acts += 1      # the card closed by code: not a player act (counted)
		card().call(&"close")
	await frames(1)
	if v._is_any_modal_open():
		stuck += 1
		notes.append("%s modal still open after Esc x6: %s" % [clock(), modal_state()])


# ---------------------------------------------------------------- state and logging

func state() -> Dictionary:
	var s := v.session
	var ps: Dictionary = s.surfaces.player_state(v.local_slot)
	var inv := {}
	for g: Variant in (ps.get("inventory", {}) as Dictionary):
		if int(ps.inventory[g]) != 0:
			inv[String(g)] = int(ps.inventory[g])
	var prices := {}
	for g: Variant in ValleySurfaces.BASE_PRICES:
		prices[String(g)] = s.surfaces.buy_price(g)
	var quests := 0
	if s.quest_log != null:
		quests = s.quest_log.get_entries(v.local_slot, "active").size()
	var vh := ValleyHomes.of(s)
	var standing := vh.standing_of(v.local_slot) if vh != null else 0
	return {"purse": purse(), "inv": inv, "prices": prices, "quests": quests, "standing": standing,
		"wanted": bool(ps.get("wanted", false)), "bounty": int(ps.get("bounty", 0)), "fines": (ps.get("fines", []) as Array).size(),
		"journal": (ps.get("journal", []) as Array).size(), "pins": (ps.get("map_pins", []) as Array).size(),
		"hp": int(ps.get("hp", 0)), "pos": v.player_actor.global_position}


func _bucket() -> Dictionary:
	var k := int((fine_tick() - start_tick) / 10)
	if not buckets.has(k):
		buckets[k] = {"toasts": 0, "prompts": {}, "panels": 0, "keys": 0, "new_words": 0, "quests": 0, "markers": 0}
	return buckets[k]


func _words(text: String) -> int:
	## New capitalised words or terms (a rough count of new vocabulary put in front of the player).
	var n := 0
	var rx := RegEx.create_from_string("\\b[A-Z][a-z]{3,}(?: [A-Z][a-z]{3,})?\\b")
	for m: RegExMatch in rx.search_all(text):
		var w := m.get_string()
		if not _seen_words.has(w):
			_seen_words[w] = true
			n += 1
	return n


func new_toasts() -> Array:
	var shown := int(v.hud.toasts_shown)
	var d := shown - _toasts_shown0
	_toasts_shown0 = shown
	if d <= 0:
		return []
	var lbl: Label = v.hud.get(&"_status_toast_lbl")
	var lines: Array = Array(lbl.text.split("\n")).slice(0, mini(d, 3)) if lbl != null else []
	var out: Array = []
	for l: String in lines:
		out.append(l)
		toast_lines.append({"t": clock(), "text": l})
	if d > lines.size():
		out.append("(+%d more not read)" % (d - lines.size()))
	return out


func delta(a: Dictionary, b: Dictionary) -> String:
	var out: Array = []
	if int(a.purse) != int(b.purse):
		out.append("purse %d->%d (%+d)" % [a.purse, b.purse, int(b.purse) - int(a.purse)])
	for g: String in b.inv:
		if int(a.inv.get(g, 0)) != int(b.inv[g]):
			out.append("%s %d->%d" % [g, int(a.inv.get(g, 0)), int(b.inv[g])])
	for g: String in a.inv:
		if not b.inv.has(g):
			out.append("%s %d->0" % [g, int(a.inv[g])])
	for k: String in ["quests", "standing", "wanted", "bounty", "fines", "journal", "pins", "hp"]:
		if str(a[k]) != str(b[k]):
			out.append("%s %s->%s" % [k, str(a[k]), str(b[k])])
	var pm: Array = []
	for g: String in b.prices:
		if int(a.prices.get(g, 0)) != int(b.prices[g]):
			pm.append("%s %d->%d" % [g, int(a.prices.get(g, 0)), int(b.prices[g])])
	if not pm.is_empty():
		out.append("prices: " + ", ".join(pm))
	return "; ".join(out)


## The batch gate (first hour and one night): QA_CAP_MIN=1300 stops any driver after that many played minutes.
var _cap_min := int(OS.get_environment("QA_CAP_MIN")) if OS.has_environment("QA_CAP_MIN") else 0
var _capped := false


func log_row(place: String, prompt: String, action: String, result: String, extra := {}) -> Dictionary:
	var b := _bucket()
	var row := {"t": clock(), "tick": tick(), "place": place, "prompt": prompt, "action": action, "result": result}
	for k: String in extra:
		row[k] = extra[k]
	var toasts := new_toasts()
	if not toasts.is_empty():
		row["toasts"] = toasts
		b["toasts"] = int(b["toasts"]) + toasts.size()
	if prompt != "":
		(b["prompts"] as Dictionary)[prompt] = true
		if not _seen_prompts.has(prompt):
			_seen_prompts[prompt] = true
	b["quests"] = maxi(int(b["quests"]), int(state().quests))
	b["markers"] = maxi(int(b["markers"]), int(state().pins))
	var text := prompt + " " + result + " " + " ".join(toasts) + " " + str(extra.get("card", ""))
	b["new_words"] = int(b["new_words"]) + _words(text)
	timeline.append(row)
	if _cap_min > 0 and tick() - start_tick >= _cap_min and not _capped:
		_capped = true
		print("[%s] CAP: the gate's %d played minutes are over, the run stops here" % [tag, _cap_min])
		tree.create_timer(0.1).timeout.connect(func() -> void: tree.quit(0))
	print("[%s] %s | %s | %s | %s | %s%s" % [tag, row.t, place, prompt, action, result,
		("  TOASTS " + str(toasts)) if not toasts.is_empty() else ""])
	if extra.has("card") and not (extra["card"] as Dictionary).is_empty():
		var c: Dictionary = extra["card"]
		print("      card: %s -- %s" % [String(c.title), String(c.body).replace("\n", " / ").left(260)])
		if String(c.get("notice", ": ")) != ": ":
			print("      notice: %s" % String(c.notice).replace("\n", " / "))
		var chs: Array = []
		for ch: Dictionary in c.choices:
			chs.append("%s%s=%s" % ["" if bool(ch.on) else "(off)", String(ch.id), String(ch.text).left(50)])
		print("      choices: " + " | ".join(chs))
	return row


## The whole stop: walk to a use point, read the prompt, press E, read what opened, click choices in turn, Esc out.
## `plan` is a list of word-lists: each step clicks the first choice that matches one of the words.
func visit(words: Array, plan: Array = [], label := "") -> Dictionary:
	var cands := find(words)
	var here := v.player_actor.global_position
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.at as Vector3).distance_to(here) < (b.at as Vector3).distance_to(here))
	if cands.is_empty():
		var r := log_row(label if label != "" else str(words), "", "look for it", "NOT FOUND among %d surveyed use points" % points.size())
		notes.append("%s: nothing in town answers to %s" % [clock(), str(words)])
		return {"ok": false, "row": r}
	var p: Dictionary = cands[0]
	var reached := await go_to_point(p)
	var before := state()
	var pr := v.interact_prompt()
	if not reached:
		var tgt := String(v.interact_target().get("id", ""))
		log_row(String(p.id), pr, "walk", "could not get the key to pick it (picks '%s')" % tgt)
		if tgt == "":
			return {"ok": false}
	await press(&"interact")
	await frames(4)
	var c := read_card()
	var ms := modal_state()
	var vis: Array = []
	if c.is_empty() and ms != "":
		visible_text(v.hud_orchestrator, vis)
	if ms != "":
		_bucket()["panels"] = int(_bucket()["panels"]) + 1
		_seen_panels[ms + ":" + String(c.get("title", ""))] = true
	var after := state()
	var r := log_row(String(p.id), pr, "E", (("opened " + ms) if ms != "" else "no panel") + ("; " + delta(before, after) if delta(before, after) != "" else ""),
		{"card": c, "screen": vis.slice(0, 20)})
	if not vis.is_empty():
		print("      screen: " + " / ".join(vis.slice(0, 20)))
	var clicked: Array = []
	for step: Variant in plan:
		var sw: Array = step if step is Array else [step]
		var b0 := state()
		var id := await click_choice(sw)
		if id == "":
			var bt := ""
			for w: String in sw:
				bt = await click_button(w, v.hud_orchestrator)
				if bt != "":
					break
			if bt == "":
				log_row(String(p.id), "", "click " + str(sw), "NO SUCH CHOICE (offered: %s)" % str((read_card().get("choices", []) as Array).map(func(x: Dictionary) -> String: return ("" if bool(x.on) else "(off)") + String(x.id))))
				continue
			id = "button:" + bt
		clicked.append(id)
		var c2 := read_card()
		log_row(String(p.id), "", "click " + id, delta(b0, state()) if delta(b0, state()) != "" else "no visible change", {"card": c2})
	await close_all()
	return {"ok": true, "id": String(p.id), "card": c, "clicked": clicked, "before": before, "after": state()}


## Sleeps: the Flagon's room by its door, the key pressed where the HUD offers the rest (E does nothing where the HUD
## shows no words: QA audit 1 item 3, test_z_e_rule). Returns minutes slept.
func sleep_flagon() -> int:
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var t0 := tick()
	var b0 := state()
	# Round 3: E acts only under its words (Z fix-e-rule): stand where the HUD says "Rest at the Tavern" (within 3 m
	# of the door), facing away from the door so the door's own "Enter" pick is not in front.
	var pr := ""
	for dist: float in [2.0, 2.6, 1.5, 3.0, 1.0]:
		await run_to(door + od * dist, 0.0)
		LJ.face(v, door + od * (dist + 4.0))
		await frames(3)
		pr = hud_prompt()
		if pr.containsn("Rest at the Tavern"):
			break
	if not pr.containsn("Rest at the Tavern"):
		notes.append("%s: no 'Rest at the Tavern' on the HUD 1-3 m out of the Flagon's door (HUD '%s')" % [clock(), pr])
	await press(&"interact")
	await frames(3)
	var q := read_card()           # round 3: what the Flagon asks before a room (N fix-time), logged as the player reads it
	if not q.is_empty():
		log_row("Flagon (the question)", String(pr), "E", "card '%s'" % String(q.get("title", "")), {"card": q})
	await LJ.answer_inn(tree, v)   # lane N time: the Flagon asks first (by day "until dusk", then "sleep"); a choice clicked
	await frames(6)
	var ms := modal_state()
	var c := read_card()
	log_row("Flagon (room)", String(pr), "E (rest)", "slept %d min; %s%s" % [tick() - t0, delta(b0, state()), ("; opened " + ms) if ms != "" else ""], {"card": c})
	await close_all()
	return tick() - t0


## Stands still for `sec` real seconds (the walked clock runs on frames): the cheapest wait a player has.
func idle(sec: float) -> int:
	var t0 := tick()
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await tree.process_frame
	var r := tick() - t0
	return r


func quick_save_load() -> String:
	var a := state()
	await press(&"quick_save")
	await frames(4)
	var tl := Time.get_ticks_msec()
	await press(&"quick_load")
	await frames(10)
	load_ms.append(Time.get_ticks_msec() - tl)
	print("[%s]   LOAD F9 took %d ms (time to load, not a frame)" % [tag, load_ms[-1]])
	var b := state()
	var d := delta(a, b)
	log_row("anywhere", "", "F5/F9 quick save + load", d if d != "" else "came back as saved")
	return d


func open_panel(action: StringName) -> Array:
	keys_pressed += 1
	Input.parse_input_event(LJ.action_event(action, true))
	await frames(2)
	Input.parse_input_event(LJ.action_event(action, false))
	await frames(4)
	var vis: Array = []
	var ms := modal_state()
	visible_text(v.hud_orchestrator, vis)
	log_row("anywhere", "", "key " + String(action), ("opened " + ms) if ms != "" else "nothing opened", {"screen": vis.slice(0, 30)})
	print("      screen: " + " / ".join(vis.slice(0, 30)))
	await close_all()
	return vis


func sample(label: String) -> Dictionary:
	var st := state()
	var b := {"label": label, "t": clock(), "elapsed_min": tick() - start_tick, "purse": st.purse, "inv": st.inv, "prices": st.prices,
		"quests": st.quests, "standing": st.standing, "wanted": st.wanted, "bounty": st.bounty, "fines": st.fines,
		"toasts_total": int(v.hud.toasts_shown), "keys": keys_pressed, "panels_seen": _seen_panels.size(),
		"prompts_seen": _seen_prompts.size(), "words_seen": _seen_words.size(), "stuck": stuck}
	print("[%s] SAMPLE %s %s" % [tag, label, JSON.stringify(b)])
	return b


func bucket_table() -> Array:
	var ks: Array = buckets.keys()
	ks.sort()
	var out: Array = []
	for k: int in ks:
		var b: Dictionary = buckets[k]
		out.append({"from_min": k * 10, "toasts": b.toasts, "prompts": (b.prompts as Dictionary).size(), "panels": b.panels,
			"keys": b.keys, "new_words": b.new_words, "quests": b.quests, "markers": b.markers})
	return out


func finish(extra: Dictionary) -> void:
	var out := {"tag": tag, "boot": boot_info, "timeline": timeline, "buckets": bucket_table(), "toasts": toast_lines,
		"notes": notes, "stuck": stuck, "walk_stats": walk_stats, "load_ms": load_ms, "stuck_spots": stuck_spots, "not_player_acts": not_player_acts, "keys": keys_pressed, "points": points.size()}
	for k: String in extra:
		out[k] = extra[k]
	var js := JSON.stringify(out, "", false)
	var f := FileAccess.open("user://qa_play_%s.json" % tag, FileAccess.WRITE)
	if f != null:
		f.store_string(js)
	print("[%s] BUCKETS (per 10 in-game minutes) %s" % [tag, JSON.stringify(bucket_table())])
	print("[%s] NOTES %s" % [tag, JSON.stringify(notes)])
	print("QA_JSON_%s %s" % [tag, js.left(200000)])
	if launcher != null and is_instance_valid(launcher):
		launcher.queue_free()
	await frames(3)


# ---------------------------------------------------------------- round 3 (AUDIT_2) helpers

## The words the HUD shows the player now ("" when the prompt panel is hidden).
func hud_prompt() -> String:
	return v.hud.prompt_text() if v.hud != null and v.hud.has_method(&"is_prompt_visible") and v.hud.is_prompt_visible() else ""


## Hour of day by the sky clock (0..24).
func hour() -> float:
	return float(posmod(fine_tick(), 1440)) / 60.0


## Stands still until the hour of day is at least `h` (the walked clock runs on frames), at most `cap_s` real s.
func wait_until_hour(h: float, cap_s: float) -> int:
	var t0 := tick()
	var end := Time.get_ticks_msec() + int(cap_s * 1000.0)
	while hour() < h and Time.get_ticks_msec() < end:
		await frames(30)
	var r := tick() - t0
	_bucket()
	log_row("standing", hud_prompt(), "wait (stand still) to %02d:00" % int(h), "+%d in-game min" % r)
	return r


## Walks by keys round `center` (radius r, facing it) until the HUD's words hold `needle`. Returns the words or "".
func find_prompt(center: Vector3, r: float, needle: String, rounds := 2) -> String:
	for _round in rounds:
		for k in 12:
			var a := TAU * float(k) / 12.0
			var at := center + Vector3(sin(a), 0.0, cos(a)) * r
			await run_to(at)
			LJ.face(v, center)
			if v.player_ctrl != null:
				var dv := Vector2(center.x - at.x, center.z - at.z)
				v.player_ctrl.cam_yaw = atan2(-dv.x, -dv.y)
			await frames(3)
			if hud_prompt().containsn(needle):
				return hud_prompt()
	return ""


## One E press here, measured: the HUD's words before, and what changed (clock, purse, modal, card, toasts).
func e_probe(label: String) -> Dictionary:
	var said := hud_prompt()
	var t0 := tick()
	var b0 := state()
	var ts0 := int(v.hud.toasts_shown)
	await press(&"interact")
	await frames(6)
	var c := read_card()
	var ms := modal_state()
	var vis: Array = []
	if c.is_empty() and ms != "":
		visible_text(v.hud_orchestrator, vis)
	var r := {"said": said, "clock": tick() - t0, "modal": ms, "card": String(c.get("title", "")), "toasts": int(v.hud.toasts_shown) - ts0,
		"delta": delta(b0, state()), "screen": " / ".join(vis.slice(0, 6)).left(200), "at": "(%.1f,%.1f)" % [v.player_actor.global_position.x, v.player_actor.global_position.z]}
	r["acted"] = int(r.clock) >= 20 or ms != "" or int(r.toasts) > 0 or String(r.delta) != ""
	log_row(label, said, "E (probe)", "clock %+d, modal '%s', card '%s', toasts %d, %s %s" % [int(r.clock), ms, String(r.card), int(r.toasts), String(r.delta), String(r.screen)], {"card": c})
	return r
