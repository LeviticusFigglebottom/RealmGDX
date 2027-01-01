extends SceneTree
## Gauge "depth", the walked half (tools/gauges/depth.py runs it and reads what it writes). It boots New Journey by the
## title's buttons, finds every point the interact key answers in the walked valley, opens each one, and takes every
## choice it offers from the same saved start. After each choice it compares the whole save and the Chronicle's own
## rows with a run that only walked up, opened the same card and left: at once, and after seven game days.
## It judges nothing. One JSON line a run goes to `out=`.
##
##   gd --headless --fixed-fps 60 --path game --script res://tests/gauges/depth_choices.gd -- out=/tmp/x.jsonl
##      [start=sandbox] [crown=great] [seed=11] [purse=2000] [only=regex of point ids] [depth=3] [fam=2] [alike=2] [days=7] [undo=1]
##      [variants=1] [host=1] [siege=1] [part=1/2] [skip=file] [whats=calm,night,no coin,wanted,siege,fire] [spans=0,7,28]
##
## undo=1 is the planted fault: every choice is taken back (the start is restored) before the world is looked at.

const QP := preload("res://tests/qa/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const NAV: Array[String] = ["leave", "back", "ok", "close", "go_on", "farewell", "bye", "dialogue_close", "cancel"]
const VIEWS: Array = [["realms", &"get_realms"], ["settlements", &"get_settlements"], ["people", &"get_notables"], ["parties", &"get_parties"],
	["players", &"players"], ["caravans", &"get_active_caravans"], ["situations", &"get_all_situations"], ["directives", &"get_directives"]]
const PAGES: Array[StringName] = [&"open_character", &"open_companions", &"open_council", &"open_crime", &"open_market", &"open_crafting", &"open_travel", &"open_journal"]
const BATTLE_FRAMES := 5400
const PACE := 70                  # frames between two presses: what looks once a second (skills, laws) sees each act

var opt := {"out": "", "start": "sandbox", "crown": "", "seed": "11", "purse": "2000", "only": "", "depth": "3", "fam": "2", "alike": "2", "days": "7", "undo": "0", "variants": "0", "siege": "0", "host": "0", "part": "1/1", "skip": "", "whats": "calm,night,no coin,wanted,siege,fire", "spans": "0,7,28", "mask": ""}
var skip: Array = []              # what an earlier, stopped run has already written
var mask: RegEx = null            # rows that are no part of the world (depth.py's MASK): a choice that changes only these gets no week
var chrome := {}                  # the tabs every page of the hub carries
var p: QP
var v: LivingValley
var out: FileAccess
var base_path := ""
var base_stations := {}          # the stations' own state at the start, see _restore
var base_tick := 0
var base_hamlet := 0
var base_snap := {}
var t_start := 0
var restores := 0
var spent := {"restore": 0, "walk": 0, "snap": 0, "week": 0}     # where the run's time went, in ms
var restore_checked := 0
var restore_bad := 0


func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	mask = RegEx.create_from_string(String(opt.mask) if String(opt.mask) != "" else "$^")
	if String(opt.skip) != "":
		var had: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(opt.skip)))
		skip = had if had is Array else []
	_run.call_deferred()


## True when the diff holds nothing but masked rows.
func only_masked(d: Dictionary) -> bool:
	for k: String in d:
		if mask.search(k) == null:
			return false
	return true


static func nav(id: String) -> bool:
	return NAV.has(id) or id.ends_with("_leave") or id.ends_with(":leave") or id == "page:Close" or id == "page:Leave"


func stage(words: String) -> void:
	print("DEPTH %s, %d s, %.0f MB" % [words, (Time.get_ticks_msec() - t_start) / 1000, OS.get_static_memory_usage() / 1048576.0])


func write(row: Dictionary) -> void:
	out.store_line(JSON.stringify(row))
	out.flush()


# ------------------------------------------------------------------ the start, saved and restored

func save_as(name: String) -> String:
	var r := v.action_quick_save(true)
	var to := OS.get_user_data_dir().path_join(name + ".rlmsav")
	if not bool(r.get("ok", false)) or DirAccess.copy_absolute(v.quick_save_path(), to) != OK:
		push_error("depth: the start could not be saved")
		quit(2)
	base_stations = JSON.parse_string(JSON.stringify(v.activity_stations.export_state_dict()))
	return to


## The quick load without raising the same town again (that alone takes half a minute). When the choice took the player to
## another town or below ground, the whole quick load runs. The save it gives back is checked against the start's.
func restore(path: String, anew := false) -> void:
	var t0 := Time.get_ticks_msec()
	await _restore(path, anew)
	spent.restore += Time.get_ticks_msec() - t0


func _restore(path: String, anew: bool) -> void:
	await p.close_all()
	if launcher_left():
		await boot()
	var same_place := int(v._hamlet_idx) == base_hamlet and not bool(v._in_dungeon)
	if anew or not same_place:
		DirAccess.copy_absolute(path, v.quick_save_path())
		v.action_quick_load(true)
	else:
		var s := v.session
		if not bool(s.load_valley(path).get("ok", false)):
			push_error("depth: the start could not be loaded")
			quit(2)
		v._forget_defeat()
		s.slot_locations[v.local_slot] = s.active_settlement_id
		v.weather_sim = s.weather_sim
		v.hud.bind_notice_feed(s.notice_feed, v.local_slot)
		v._drop_valley_spells()
		for n: Array in [[v.activity_stations, "close_station"], [v.road_encounters, "close_encounter"], [v.wilderness_sites, "close_site"]]:
			if n[0] != null and is_instance_valid(n[0]):
				(n[0] as Object).call(String(n[1]), false)
		v._bind_activity_stations()
		v._bind_road_encounters()
		v._bind_wilderness_sites()
		v._mount_ai_stack()
		ValleyOrientation.sky_to_chronicle(v)
		ValleyEconomyBinding.of(v).after_world_ready()
		v._bind_hud_orchestrator()
		v._refresh_orchestrator_context()
	# The game does not take the stations' state back from a save (23 December 2026: ValleyActivityStations.import_state_dict
	# answers "decode_failed: bare JSON integer ... exceeds 2^53-1", the loader has decoded it before). Without this line
	# what was practised at the sparring ring before would count as the doing of the next choice.
	if not bool(v.activity_stations.import_state_dict(base_stations.duplicate(true)).get("ok", false)):
		push_error("depth: the stations could not be put back")
		quit(2)
	restores += 1


func launcher_left() -> bool:
	return not is_instance_valid(v) or p.launcher.active_world != v


func boot() -> void:
	if p != null and is_instance_valid(p.launcher):
		p.launcher.queue_free()
		for _i in 10:
			await process_frame
	var points := p.points if p != null else {}
	p = QP.new(self, "depth_" + String(opt.start))
	var info: Dictionary = await p.boot(String(opt.start), int(opt.seed), String(opt.crown))
	if not bool(info.get("ok", false)) or not bool(info.get("experience_button", false)) or (String(opt.crown) != "" and not bool(info.get("crown_chosen", false))):
		push_error("depth: New Journey has no way to begin called '%s %s', or did not reach the valley" % [String(opt.start), String(opt.crown)])
		quit(2)
	p.points = points
	v = p.v
	var ow := ValleyOrientation.is_asking(v)
	if ow:
		await p.close_all()


# ------------------------------------------------------------------ the whole world, flat

## Second copies of what is compared elsewhere, and the picture of where he has stood.
const SKIP: Array[String] = ["TRVL/valley_state/voxel_summary", "PLYR/map_knowledge/fog", "CRIM/valley_people/people/dialogue/skill_book"]


static func flat(x: Variant, path: String, o: Dictionary) -> void:
	if x is Dictionary:
		var d: Dictionary = x
		if d.size() <= 2 and d.get("d") is Array and _pairs(d["d"]):      # a saved dictionary written as [key, value] pairs
			for kv: Array in d["d"]:
				var k0: Variant = kv[0]
				flat(kv[1], path + "/" + str((k0 as Dictionary).get("v", (k0 as Dictionary).get("d", k0)) if k0 is Dictionary else k0), o)
			return
		if d.size() == 2 and d.has("t") and d.has("d") and not (d["d"] is Array):
			o[path] = str(d["d"])
			return
		for k: Variant in d:
			var to := path + "/" + str(k)
			if not SKIP.has(to) and String(str(k)) != "craft_profile":
				flat(d[k], to, o)
	elif x is Array:
		var arr: Array = x
		for i in arr.size():
			var e: Variant = arr[i]
			var key := str(i)
			if e is Dictionary and (e as Dictionary).has("id"):
				key = "#" + str((e as Dictionary)["id"])
			flat(e, path + "/" + key, o)
	elif x is Object:
		o[path] = "object"
	elif x is String and (x as String).length() > 40 and (x as String).begins_with("{"):
		var j: Variant = JSON.parse_string(x)
		if j is Dictionary:
			flat(j, path, o)
		else:
			o[path] = x
	else:
		o[path] = str(x)


func snap() -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var o := {}
	var tk: Dictionary = v.session.game_session.take_for_save(OS.get_user_data_dir().path_join("snap.tmp"), {}, false)
	for c: Dictionary in tk.plan:
		if c.has("json"):
			flat(c.json, String(c.tag), o)
		for sec: Array in (c.get("slots", []) as Array) + (c.get("tags", []) as Array):
			flat(sec[1], String(c.tag), o)
	var ch: Object = v.session.chronicle
	o["CHRON/hash"] = str(ch.call(&"state_hash"))
	for w: Array in VIEWS:
		var name: StringName = w[1]
		var rows: Variant = ch.call(name, 0) if name in [&"get_notables", &"get_all_situations"] else ch.call(name)
		flat(rows, "CHRON/" + String(w[0]), o)
	for st: Dictionary in ch.call(&"get_settlements"):
		if int(st.id) == v.session.active_settlement_id:
			flat(ch.call(&"get_settlement_prices", int(st.id)), "CHRON/prices", o)
	spent.snap += Time.get_ticks_msec() - t0
	return o


static func _pairs(a: Array) -> bool:
	for e: Variant in a:
		if not (e is Array) or (e as Array).size() != 2:
			return false
	return true


## {path: [as the do-nothing run has it, as it is now]}; null where one side has no such row.
static func diff(a: Dictionary, b: Dictionary) -> Dictionary:
	var o := {}
	for k: String in a:
		if not b.has(k):
			o[k] = [String(a[k]).left(60), null]
		elif a[k] != b[k]:
			var sa := String(a[k])
			var sb := String(b[k])
			o[k] = [sa.left(60), sb.left(60) + ("~%d" % sb.hash() if sb.length() > 60 else "")]
	for k: String in b:
		if not a.has(k):
			var sb := String(b[k])
			o[k] = [null, sb.left(60) + ("~%d" % sb.hash() if sb.length() > 60 else "")]
	return o


## Runs the clock to `days` after the start, whatever hours the choice itself took, as a wait or a night's rest does.
func run_on(days: int) -> void:
	var t0 := Time.get_ticks_msec()
	var target := base_tick + days * 1440
	for _d in days + 2:
		var left := target - p.tick()
		if left <= 0:
			break
		ValleyLawLife.pass_minutes(v, mini(1440, left))
		await p.frames(2)
	await p.close_all()
	await p.frames(75)                   # the systems that look once a second have looked
	spent.week += Time.get_ticks_msec() - t0


# ------------------------------------------------------------------ what is offered now, and pressing it

func talk() -> ValleyTalk:
	return ValleyTalk.of(v)


func offers() -> Array:
	var o: Array = []
	if p.card_open():
		for c: Dictionary in p.read_card().choices:
			o.append({"id": String(c.id), "text": String(c.text), "on": bool(c.on)})
	elif talk().is_open():
		for m: Dictionary in talk().last_response.get("menu", []):
			o.append({"id": String(m.get("id", "")), "text": String(m.get("label", m.get("text", ""))), "on": bool(m.get("enabled", true))})
	elif v._exchange_open():
		var w: ExchangeWindow = v.valley_gear._exchange
		var theirs := w.their_things()
		for i in theirs.size():
			o.append({"id": "%s:%d %s" % ["buy" if w.shop != null else "take", i, theirs[i].display_name], "text": theirs[i].display_name, "on": true})
		for it: ItemModel in v.valley_gear.ledger().list_items(v.local_slot):
			o.append({"id": "%s:%s" % ["sell" if w.shop != null else "put", it.item_id], "text": it.display_name, "on": true})
	elif v.hud_orchestrator.is_screens_open():
		var bs: Array = []
		page_buttons(v.hud_orchestrator, bs)
		for b: Button in bs:
			if not chrome.has(b.text.strip_edges()):
				o.append({"id": "page:" + b.text.strip_edges(), "text": b.text.strip_edges(), "on": not b.disabled})
	return o


func page_buttons(root: Node, o: Array) -> void:
	for c: Node in root.get_children():
		if c is CanvasItem and not (c as CanvasItem).visible:
			continue
		if c is Button and (c as Button).text.strip_edges() != "" and not (c as Button).toggle_mode:
			o.append(c)
		page_buttons(c, o)


func title() -> String:
	if p.card_open():
		return String(p.read_card().title)
	if talk().is_open():
		return String(talk().last_response.get("speaker", "a talk"))
	return p.modal_state()


func press_offer(id: String) -> bool:
	if p.card_open():
		if not p._press_on(p.card(), id):
			return false
	elif talk().is_open():
		var label := ""
		for o: Dictionary in offers():
			if String(o.id) == id:
				label = String(o.text)
		if label == "":
			return false
		talk().panel.call(&"_pick", id, label)
	elif v._exchange_open():
		var w: ExchangeWindow = v.valley_gear._exchange
		var mine := id.begins_with("sell:") or id.begins_with("put:")
		var things: Array = v.valley_gear.ledger().list_items(v.local_slot) if mine else w.their_things()
		var hit: ItemModel = null
		for i in things.size():
			var it: ItemModel = things[i]
			if (str(it.item_id) if mine else "%d %s" % [i, it.display_name]) == id.substr(id.find(":") + 1):
				hit = it
		if hit == null:
			return false
		w._choose(hit, mine)
		w.act()
	else:
		var bs: Array = []
		page_buttons(v.hud_orchestrator, bs)
		for b: Button in bs:
			if "page:" + b.text.strip_edges() == id and not b.disabled:
				b.pressed.emit()
				await p.frames(PACE)
				return true
		return false
	await p.frames(PACE)
	await sit_out_battle()
	return true


## A choice may open a fight (the walls, the assault). The player stands in it and does nothing; it ends by itself.
func sit_out_battle() -> void:
	var vb := ValleyBattle.of(v)
	var n := 0
	while vb != null and vb.is_active() and n < BATTLE_FRAMES:
		await p.frames(30)
		n += 30


# ------------------------------------------------------------------ the points

## Walks up to a point and presses the key. The body is stood at the spot the survey found (no walk, no toll).
func open_point(id: String) -> bool:
	if id.begins_with("page:"):
		await p.press(StringName(id.substr(5)))
		await p.frames(4)
		return p.modal_state() != ""
	if id == "key:rest_wait":
		await p.press(&"rest_wait")
		await p.frames(3)
		return true
	var pt: Dictionary = p.points[id]
	LJ.stand(v, pt.stand)
	v.player_actor.face_yaw = float(pt.yaw)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await p.frames(2)
	var ok: bool = await p.go_to_point(pt)
	if not ok and id.begins_with("talk:"):
		var npc := v.session.deeds.person_by_key(id.substr(5))
		if npc != 0:
			talk().talk_to(npc)
			await p.frames(3)
			return talk().is_open()
	if not ok:
		return false
	await p.press(&"interact")
	await p.frames(3)
	return true


static func family(id: String) -> String:
	# With its colon: "buy" opens a shop's shelves, "buy:0 loaf" takes from them.
	return id.get_slice(":", 0) + ":" if id.contains(":") and not id.begins_with("page:") and not id.begins_with("act:") else id


## The acts of a card that this point has not shown before; none: the same moment again (a shop with one loaf fewer).
static func news(o: Array, seen: Dictionary) -> Array:
	var fresh: Array = []
	for c: Dictionary in o:
		var f := family(String(c.id))
		if bool(c.on) and not nav(String(c.id)) and not seen.has(f):
			fresh.append(c)
	for c: Dictionary in fresh:
		seen[family(String(c.id))] = true
	return fresh


## A card met further on, ready to walk. Most of its acts known: it is the first card with something added, and only
## what is new is tried there, as part of that card's moment. Else it is a moment of its own.
func further(m: Dictionary, path: Array, o: Array, seen: Dictionary) -> Dictionary:
	var fresh := news(o, seen)
	if fresh.is_empty():
		return {}
	var on := o.filter(func(c: Dictionary) -> bool: return bool(c.on) and not nav(String(c.id))).size()
	var same := fresh.size() * 2 <= on
	return {"path": path, "offers": fresh if same else o, "title": title(), "moment": m.moment if same else path}


## Choices to try: every enabled one, but of a row of the same act (buy:grain, buy:iron, ...) only the first `fam`.
func to_try(o: Array) -> Array:
	var seen := {}
	var r: Array = []
	for c: Dictionary in o:
		var id := String(c.id)
		if nav(id) or not bool(c.on):
			continue
		var fam := family(id)
		seen[fam] = int(seen.get(fam, 0)) + 1
		if int(seen[fam]) <= int(opt.fam):
			r.append(id)
	return r


## Opens the point and presses the path's choices; "E" in a path opens the point again.
func walk(id: String, path: Array) -> bool:
	if not await open_point(id):
		return false
	for c: String in path:
		if c == "E":
			await p.close_all()
			if not await open_point(id):
				return false
		elif not await press_offer(c):
			return false
	return true


func explore(id: String) -> void:
	await restore(base_path)
	restore_checked += 1                  # after every point: nothing of it may be left for the next
	var stays := diff(base_snap, snap())
	if not stays.is_empty():
		restore_bad += 1
		print("DEPTH restore before %s left %d rows: %s" % [id, stays.size(), str(stays.keys().slice(0, 5))])
	if not await open_point(id):
		write({"kind": "point", "point": id, "prompt": prompt_of(id), "reached": false})
		return
	await p.frames(PACE)
	var first := offers()
	var ctl_now := snap()
	var row := {"kind": "point", "point": id, "prompt": prompt_of(id), "reached": true, "modal": p.modal_state(), "title": title(), "offers": first}
	await run_on(int(opt.days))
	var ctl_week := snap()
	# The key itself may act (no card): then the press is the one choice there is.
	row["press"] = diff(base_snap, ctl_now) if first.is_empty() else {}
	write(row)
	if launcher_left() or first.is_empty():
		return
	var seen := {}
	news(first, seen)
	var queue: Array = [{"path": [], "offers": first, "title": title(), "moment": []}]
	while not queue.is_empty():
		var m: Dictionary = queue.pop_front()
		for c: String in to_try(m.offers):
			var path: Array = (m.path as Array) + [c]
			var ok := false
			for n in 3:                   # what moves (a cart, a walker) may be out of reach: the last time the town is raised anew
				await restore(base_path, n == 2)
				if n == 2 and not diff(base_snap, snap()).is_empty():
					print("DEPTH the town raised anew for %s is not the start" % id)
					break
				ok = await walk(id, path)
				if ok:
					break
			var res := {"kind": "choice", "point": id, "at": m.path, "moment": m.moment, "title": m.title, "choice": c, "pressed": ok}
			if not ok:
				write(res)
				continue
			if launcher_left():
				res["left_valley"] = true
				write(res)
				continue
			var after := offers()
			if String(opt.undo) == "1":
				await restore(base_path)
				after = []
				await open_point(id)
			var now := snap()
			res["min"] = p.tick() - base_tick
			res["now"] = diff(ctl_now, now)
			res["title_after"] = title() if not after.is_empty() else ""
			var deeper := (m.path as Array).filter(func(x: String) -> bool: return x != "E").size() + 1 < int(opt.depth)
			var on_card := further(m, path, after, seen) if deeper else {}
			if not on_card.is_empty():
				queue.append(on_card)
			elif deeper and String(opt.undo) != "1":
				await p.close_all()
				if not launcher_left() and int(v._hamlet_idx) == base_hamlet and await open_point(id):
					var back := further(m, path + ["E"], offers(), seen)
					if not back.is_empty():
						queue.append(back)
			if not launcher_left():
				await p.close_all()
				if not only_masked(res.now):
					await run_on(int(opt.days))
					res["week"] = diff(ctl_week, snap())
			write(res)


func prompt_of(id: String) -> String:
	return String((p.points[id] as Dictionary).prompt) if p.points.has(id) else id


# ------------------------------------------------------------------ what a disruption shuts

## Every point's enabled choices as they are now: {point: [ids]}.
func sweep(ids: Array) -> Dictionary:
	var o := {}
	for id: String in ids:
		if id.begins_with("page:") or id == "door:flagon":      # that door leads out of the town: nothing after it would open
			continue
		var on: Array = []
		if await open_point(id) and not launcher_left():
			for c: Dictionary in offers():
				if bool(c.on) and not nav(String(c.id)):
					on.append(String(c.id))
		await p.close_all()
		o[id] = on
	return o


func disrupt(what: String) -> bool:
	var s := v.session
	match what:
		"calm":
			return true
		"night":
			ValleyLawLife.pass_minutes(v, 11 * 60)
		"no coin":
			s.surfaces.credit_coin(0, -1000000)
			s.purse.reconcile(0)
		"wanted":
			var obs: Array = v._deeds_presenter().observers()
			for i in 3:
				var o: Dictionary = obs[i % obs.size()] if not obs.is_empty() else {}
				s.deeds.record(0, &"Theft", {"victim": int(o.get("id", 0)), "observers": obs, "magnitude": 1.0, "coin": 40, "place_key": "market"})
		"siege":
			var vs := ValleySiege.of(v)
			if not bool(vs.force().get("ok", false)) and not bool(ValleySiegeLook.of(v)._force_any(vs, s).get("ok", false)):
				return false
		"fire":
			if not bool(s.chronicle.call(&"debug_ignite", s.active_settlement_id, 255, 0)):
				return false
			ValleyLawLife.pass_minutes(v, 1440)          # read a day later: two hours later the stalls close anyway
	await p.frames(30)
	return true


## Lives on, day by day, until another realm's host is in the field (a siege needs one). Returns the days, -1 for none.
func wait_for_host() -> int:
	for d in 90:
		var home := 0
		for st: Dictionary in v.session.chronicle.call(&"get_settlements"):
			if int(st.id) == v.session.active_settlement_id:
				home = int(st.get("owner", 0))
		for party: Dictionary in v.session.chronicle.call(&"get_parties"):
			if String(party.get("kind", "")) == "army" and int(party.get("owner", 0)) != home:
				return d
		if d % 10 == 0:
			print("DEPTH waiting for a host, day %d, %d s, %d parties" % [d, (Time.get_ticks_msec() - t_start) / 1000, (v.session.chronicle.call(&"get_parties") as Array).size()])
		ValleyLawLife.pass_minutes(v, 1440)
		await p.frames(1)
	return -1


func variants(ids: Array) -> void:
	for what: String in String(opt.whats).split(","):
		for span: String in String(opt.spans).split(","):
			var days := int(span)
			if skip.has("%s %d" % [what, days]):
				continue
			await restore(base_path)
			if not await disrupt(what):
				write({"kind": "disrupt", "what": what, "days": days, "ok": false})
				break
			for _d in days:
				ValleyLawLife.pass_minutes(v, 1440)
				await p.frames(2)
			if what == "night" and days > 0:
				ValleyLawLife.pass_minutes(v, 13 * 60)
			await p.close_all()
			write({"kind": "disrupt", "what": what, "days": days, "ok": true, "besieged": ValleySiege.of(v).is_besieged(), "offers": await sweep(ids)})
			stage("%s, %d days" % [what, days])


## Many points are one card with another face (three carts, fourteen talkers): the first `alike` of each are walked.
func one_of_a_kind(ids: Array) -> Array:
	var n := {}
	var o: Array = []
	for id: String in ids:
		var kind := ""
		for k: String in ["caravan:", "deeds:stall:", "deeds:stall_shut:", "roadlife:", "talk:", "comp:ask:"]:
			if id.begins_with(k):
				kind = k
		n[kind] = int(n.get(kind, 0)) + 1
		if kind == "" or int(n[kind]) <= int(opt.alike):
			o.append(id)
	return o


## The buttons that at least three of the hub's pages share are its tabs, not choices.
func learn_chrome() -> void:
	await restore(base_path)
	var n := {}
	for a: StringName in PAGES:
		if await open_point("page:" + String(a)):
			var once := {}
			for c: Dictionary in offers():
				once[String(c.text)] = true
			for t: String in once:
				n[t] = int(n.get(t, 0)) + 1
		await p.close_all()
	for t: String in n:
		if int(n[t]) >= 3:
			chrome[t] = true


# ------------------------------------------------------------------ the run

func _run() -> void:
	t_start = Time.get_ticks_msec()
	out = FileAccess.open(String(opt.out), FileAccess.WRITE)
	if out == null:
		push_error("depth: out= is missing or cannot be written")
		quit(2)
		return
	await boot()
	v.session.surfaces.credit_coin(0, int(opt.purse) - v.session.surfaces.coin_of(0))
	v.session.purse.reconcile(0)
	await p.survey()
	await p.frames(30)
	if String(opt.host) == "1" or String(opt.siege) == "1":
		var lived := await wait_for_host()
		write({"kind": "note", "text": "days lived until a host was in the field: %d" % lived if lived >= 0 else "no host was in the field in 90 days"})
	if String(opt.siege) == "1":
		if not await disrupt("siege"):
			write({"kind": "note", "text": "no host in the field could lay the siege"})
			write({"kind": "end", "restores": 0, "restore_checked": 0, "restore_bad": 0, "ms": 0})
			quit(1)
			return
		else:
			var at := ValleySiege.of(v).lines_pos()
			p.points = {"side:siege": {"id": "side:siege", "kind": "side", "prompt": "Siege lines", "stand": at, "at": at, "yaw": 0.0, "d": 0.0}}
			var works := ValleySiege.of(v).asks.post()          # the town's own two answers are asked for there (SiegeWatch)
			if works != Vector3.INF:
				var by := works + ValleySiege.of(v).dir() * 1.4
				p.points["side:watch"] = {"id": "side:watch", "kind": "side", "prompt": ValleySiege.words("watch.prompt"), "stand": by, "at": works, "yaw": 0.0, "d": 0.0}
	stage("the start")
	base_path = save_as("depth_start_" + String(opt.start))
	stage("saved")
	base_hamlet = int(v._hamlet_idx)
	await restore(base_path)
	stage("restored")
	base_tick = p.tick()
	base_snap = snap()
	stage("compared, %d rows" % base_snap.size())
	var parts := {}
	for k: String in base_snap:
		var head := "/".join(k.split("/").slice(0, 2))
		parts[head] = int(parts.get(head, 0)) + 1
	var big: Array = parts.keys()
	big.sort_custom(func(a: String, b: String) -> bool: return int(parts[a]) > int(parts[b]))
	print("DEPTH most rows: ", ", ".join(big.slice(0, 6).map(func(k: String) -> String: return "%s %d" % [k, int(parts[k])])))
	await restore(base_path)
	var again := diff(base_snap, snap())
	# Two runs that do nothing, and a third that only idles two more seconds elsewhere in town: what differs in the
	# third is time spent standing about, not a choice.
	var idle: Array = [{}, {}, {}]                # the first week, then what the others have otherwise: a world at war is a GB a copy
	for i in 3:
		await restore(base_path)
		if i == 2:
			LJ.stand(v, Vector3(2.0, 0.0, -10.0))
			await p.frames(120)
		await run_on(int(opt.days))
		idle[i] = snap() if i == 0 else diff(idle[0], snap())
		stage("an idle week")
	write({"kind": "noise", "start": opt.start, "seed": int(opt.seed), "tick": base_tick, "paths": base_snap.size(), "restore": again,
		"same": idle[1], "idle": idle[2], "booted_ms": Time.get_ticks_msec() - t_start})
	idle.clear()
	await learn_chrome()
	var ids: Array = p.points.keys()
	if String(opt.siege) != "1":
		ids.append("key:rest_wait")
		for a: StringName in PAGES:
			ids.append("page:" + String(a))
	ids.sort()
	var every := ids
	if String(opt.only) != "":
		var re := RegEx.create_from_string(String(opt.only))
		ids = ids.filter(func(x: String) -> bool: return re.search(x) != null)
	else:
		ids = one_of_a_kind(ids)
	if String(opt.variants) == "1":
		await variants(ids)
	else:
		# part=k/n: every n-th point from the k-th. The whole list is written too, so that depth.py sees a point no part walked.
		write({"kind": "ids", "all": ids, "alike": every.filter(func(x: String) -> bool: return not ids.has(x)) if String(opt.only) == "" else []})
		var part_n := maxi(1, int(String(opt.part).get_slice("/", 1)))
		var part_k := int(String(opt.part).get_slice("/", 0)) - 1
		var all := ids
		ids = []
		for i in all.size():
			if i % part_n == part_k and not skip.has(String(all[i])):
				ids.append(all[i])
		for id: String in ids:
			if id == "door:flagon":           # another scene: the town is not there to compare
				write({"kind": "point", "point": id, "prompt": prompt_of(id), "reached": false, "why": "leads to another scene"})
				continue
			var t0 := Time.get_ticks_msec()
			await explore(id)
			print("DEPTH %s %d ms, %d restores %s, %.0f MB" % [id, Time.get_ticks_msec() - t0, restores, str(spent), OS.get_static_memory_usage() / 1048576.0])
	write({"kind": "end", "restores": restores, "restore_checked": restore_checked, "restore_bad": restore_bad, "spent": spent, "ms": Time.get_ticks_msec() - t_start})
	out.close()
	quit(0)
