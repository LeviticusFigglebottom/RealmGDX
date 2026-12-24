extends SceneTree
## Lane Y: the country counted as a player meets it (INBOX_Y 2026-12-22 item 1). Not a CI test: a long measuring tool.
## New Journey through the wizard by clicks (ZJ.begin, every lane's rule on), REALM_REGION=1. The player takes a horse
## if he can in a player's way (Harrow's Stable's card: Buy, Saddle, then E beside her); else he walks, and says so.
## Then he follows the region's roads by keys (move_forward held, the camera turned toward the next road point) from
## Belorgard through three outlying towns (the three nearest by road, in the shortest loop) and back. Where the body
## stands stuck, the stepping fallback (LifeJourney.walk_to on foot; the horse set on the next point when riding)
## carries him on, and every such step is counted and placed.
##
## What is counted, by ten minutes of PLAYED time (physics frames / ticks per second: the time the body lived through,
## whatever the wall clock did; run with --fixed-fps 60 so a slow frame is still one 60th of a second of play):
##   look: a toast line; an encounter once in sight (80 m; passing within 40 m is logged, not counted); a road party; a place found; a
##         set piece passed within 30 m (the design's sites, Y's places and nests); a town entered; a moving group of the
##         road traffic passed within 20 m (headless draws no one, so moving and placed is what is counted)
##   act:  each interact prompt as it appears on the HUD (the same words again only after 30 s without them); each
##         card or panel that opens by itself on the way
##   nothing: the gaps between any two of these (seconds), the longest per bin and overall, with where it was
## Every failure of the tool (no boot, no road, a stuck body, a fight, a card it had to close) is in the JSON's
## "failures"/"stuck" and printed; nothing is hidden.
##
## Run (one seed, ~15-40 min wall; JSON to out=, default user://country_count_<seed>.json):
##   REALM_REGION=1 XDG_DATA_HOME="$(mktemp -d)" $GODOT --headless --fixed-fps 60 --path game \
##       --script res://tests/wild/tools/country_count.gd -- seed=11 [preset=old_empire] [out=/abs/path.json] \
##       [towns=3] [cap_min=120] [probe=1] [gait=walk] [skip=legs already walked]
## Seed also from env COUNT_SEED. probe=1 boots, prints the country and the planned loop, and quits.

const QP := preload("res://tests/qa/qa_play_lib.gd")
const ZJ := preload("res://tests/z/z_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")

const SIGHT_M := 80.0
const MEET_M := 40.0
const SETPIECE_M := 30.0
const TRAVELLER_M := 20.0
const PROMPT_AGAIN_S := 30.0
const BIN_S := 600.0
const MOMENT_S := 10.0
const TOWN_R := 85.0             # Belorgard: the wild encounters' own town circle (wild_encounters.gd town_clear_m)

var seed_val := 11
var preset := "old_empire"
var out_path := ""
var n_towns := 3
var cap_s := 7200.0
var skip := 0
var probe := false
var sprint := true              # gait=walk: W alone, no Shift

var p: Variant = null            # QP
var v: LivingValley = null
var slot := 0
var phys0 := 0
var wall0 := 0
var events: Array = []           # {t, clock, cat, kind, text, x, z, leg}
var failures: Array = []
var stuck: Array = []            # {t, x, z, leg, how}
var legs: Array = []
var leg := ""
var mode := "walk"               # walk | ride
var mode_why := ""
var how := {"key_frames": 0, "step": 0, "nudge": 0, "cards_closed": 0}

var _plan := {}
var _wrote_s := 0.0
var _toast_n := 0
var _last_prompt := ""
var _prompt_last_t := {}         # text -> played s it was last up
var _last_panel := ""
var _town := ""
var _set_pieces: Array = []      # {id, kind, pos: Vector2}
var _passed := {}
var _travellers := {}            # group id -> played s last passed
var _why := ""
var _enc_seen := {}              # id -> {drawn, sight, met}
var _party_id := ""
var _found_n := -1
var _frame_i := 0
var _metres := 0.0
var _last_xz := Vector2.INF
var _bin_m := {}                 # bin -> metres moved
var _hp_low := false
var traffic_max := {"drawn_groups": 0, "moving": 0, "groups": 0, "roads": []}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		var k := a.get_slice("=", 0)
		var val := a.get_slice("=", 1)
		match k:
			"seed": seed_val = int(val)
			"preset": preset = val
			"out": out_path = val
			"towns": n_towns = int(val)
			"cap_min": cap_s = float(val) * 60.0
			"skip": skip = int(val)
			"probe": probe = val == "1"
			"gait": sprint = val != "walk"
	if OS.get_environment("COUNT_SEED") != "" and not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("seed=")):
		seed_val = int(OS.get_environment("COUNT_SEED"))
	if out_path == "":
		out_path = OS.get_user_data_dir().path_join("country_count_%d.json" % seed_val)
	_run.call_deferred()


func played_s() -> float:
	return float(Engine.get_physics_frames() - phys0) / float(Engine.physics_ticks_per_second)


func _xz() -> Vector2:
	var a := v.player_actor.global_position
	return Vector2(a.x, a.z)


func _fail(what: String) -> void:
	failures.append({"t": snappedf(played_s(), 0.1), "leg": leg, "what": what})
	print("COUNT FAIL [%s] %s" % [leg, what])


func _ev(cat: String, kind: String, text: String, at := Vector2.INF) -> void:
	var xz := at if at.is_finite() else _xz()
	var e := {"t": snappedf(played_s(), 0.1), "clock": p.clock_str(), "game_min": p.played_min(), "cat": cat, "kind": kind,
		"text": text, "x": roundi(xz.x), "z": roundi(xz.y), "leg": leg}
	events.append(e)
	print("COUNT %6.1f s %s %-4s %-10s %s  (%d, %d) [%s]" % [e["t"], e["clock"], cat, kind, text.left(110), e["x"], e["z"], leg])


# ------------------------------------------------------------------ the eyes, every physics frame

func watch() -> void:
	_frame_i += 1
	p.observe()
	var xz := _xz()
	if _last_xz.is_finite():
		var step := xz.distance_to(_last_xz)
		if step < 20.0:
			_metres += step
			var b := int(played_s() / BIN_S)
			_bin_m[b] = float(_bin_m.get(b, 0.0)) + step
	_last_xz = xz
	# toasts (the lib's eyes keep the list; also those seen while a key was down)
	while _toast_n < p.toasts.size():
		_ev("look", "toast", String((p.toasts[_toast_n] as Dictionary)["text"]))
		_toast_n += 1
	# prompts
	var pr: String = p.hud_prompt()
	if pr != _last_prompt:
		if pr != "":
			var again := float(_prompt_last_t.get(pr, -999.0))
			if played_s() - again > PROMPT_AGAIN_S:
				_ev("act", "prompt", pr)
		_last_prompt = pr
	if pr != "":
		_prompt_last_t[pr] = played_s()
	# cards and panels
	var pn: String = p.panel()
	if pn != _last_panel:
		if pn != "":
			_ev("act", "card", pn + " | " + p.card_text().left(120) + " | " + str(p.card_ids()))
		_last_panel = pn
	if _frame_i % 10 != 0:
		return
	# the town he is in
	var t := _town_here(xz)
	if t != _town:
		if t != "":
			_ev("look", "town", "entered " + t)
		else:
			_ev("draw", "town", "left " + _town)
		_town = t
	# set pieces within 30 m
	_refresh_places()
	for sp: Dictionary in _set_pieces:
		var dsp := (sp["pos"] as Vector2).distance_to(xz)
		if dsp < float(sp.get("closest", INF)):
			sp["closest"] = dsp
			sp["closest_t"] = snappedf(played_s(), 0.1)
			sp["closest_leg"] = leg
		if not _passed.has(sp["id"]) and dsp <= SETPIECE_M:
			_passed[sp["id"]] = true
			_ev("look", "setpiece", "%s %s" % [sp["kind"], sp["id"]], sp["pos"])
	# travellers of the road traffic
	var tr: RoadTraffic = v.ai_director.traffic if v.ai_director != null else null
	if tr != null:
		traffic_max["drawn_groups"] = maxi(int(traffic_max["drawn_groups"]), int(tr.counts.get("drawn_groups", 0)))
		traffic_max["moving"] = maxi(int(traffic_max["moving"]), int(tr.counts.get("moving", 0)))
		traffic_max["groups"] = tr.groups.size()
		traffic_max["roads"] = tr.roads.keys()
		for g: RoadTraffic.Group in tr.groups:
			# Moving and placed (headless draws nobody: the valley turns the traffic's visuals off without a display,
			# so "drawn" is never true here; a player with a screen sees a moving group inside its 160 m draw ring).
			if g.moving and g.pos != Vector3.ZERO and Vector2(g.pos.x, g.pos.z).distance_to(xz) <= TRAVELLER_M and played_s() - float(_travellers.get(g.id, -999.0)) > 120.0:
				if not _travellers.has(g.id) or played_s() - float(_travellers[g.id]) > 120.0:
					_ev("look", "traveller", "%s on %s (%d people%s)" % [g.type, g.road, g.people, ", cart" if g.is_cart else ""], Vector2(g.pos.x, g.pos.z))
				_travellers[g.id] = played_s()
	# wild encounters
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	if wild != null:
		var why := String(wild.last_draw.get("reason", ""))
		if why != _why:
			_why = why
			print("COUNT ASKED %.1f s: %s at %s, %.0f s since a deed" % [played_s(), why, str(xz.round()), ValleyLife.of(v).quiet.since_deed()])     # why the road is empty just now
		var e := wild.live_of(slot)
		if not e.is_empty():
			var id := str(e.get("id", ""))
			var ep: Vector3 = e.get("pos", Vector3.ZERO)
			var exz := Vector2(ep.x, ep.z)
			var d := exz.distance_to(xz)
			if not _enc_seen.has(id):
				_enc_seen[id] = {"sight": false, "met": false}
				var hi := v.world.hamlet_containing(ep)
				var where := "in Belorgard's circle" if exz.length() < TOWN_R else ("inside hamlet %s" % _hamlet_name(hi) if hi >= 0 else "open country")
				_ev("draw", "encounter", "drawn: %s, %.0f m away, %s, road '%s'" % [String(e.get("kind", "")), d, where, String(e.get("road", ""))], exz)
			var s: Dictionary = _enc_seen[id]
			if not bool(s["sight"]) and (d <= SIGHT_M or bool(e.get("seen", false))):
				s["sight"] = true
				_ev("look", "encounter", "in sight: %s (%.0f m)" % [String(e.get("kind", "")), d], exz)
			if not bool(s["met"]) and d <= MEET_M:
				s["met"] = true
				_ev("draw", "encounter", "passed within %d m: %s, state %s" % [int(MEET_M), String(e.get("kind", "")), String(e.get("state", ""))], exz)
	var party := WildEncounters.road_party_of(v, slot)
	var pid := str(party.get("kind", "")) + str(party.get("pos", ""))
	if not party.is_empty() and pid != _party_id:
		_ev("look", "party", "road party: %s" % String(party.get("kind", "")))
	_party_id = pid if not party.is_empty() else ""
	# places found (Y's places: the store's discovered list)
	var pl: Object = ValleyLife.of(v).provider("places")
	if pl != null and pl.has_method(&"store"):
		var st: Object = pl.call(&"store", v)
		if st != null:
			var found: Dictionary = (st.call(&"slot", slot) as Dictionary).get("discovered", {})
			if _found_n >= 0 and found.size() > _found_n:
				_ev("look", "found", "a place found (%d now): %s" % [found.size(), str(found.keys().slice(_found_n))])
			_found_n = found.size()
	# hurt
	var hp := float(v.player_actor.hp)
	if hp < 30.0 and not _hp_low:
		_hp_low = true
		_ev("draw", "hurt", "hp %.0f" % hp)
	elif hp > 60.0:
		_hp_low = false


func _town_here(xz: Vector2) -> String:
	if xz.length() < TOWN_R:
		return "Belorgard"
	var hi := v.world.hamlet_containing(Vector3(xz.x, 0.0, xz.y))
	if hi < 0 or hi == v.world.built_hamlet_idx:
		return ""                 # the built index is Belorgard's whole basin, not a town: the country
	return _hamlet_name(hi)


func _hamlet_name(idx: int) -> String:
	if idx == v.world.built_hamlet_idx:
		return "Belorgard's basin"
	for h: Dictionary in v.world.hamlet_places:
		if int(h.get("idx", -2)) == idx:
			return v.session.settlement_name(int(h.get("settlement_id", 0))) if int(h.get("settlement_id", 0)) != 0 else "hamlet %d" % idx
	return "hamlet %d" % idx


func _refresh_places() -> void:
	if _frame_i % 600 != 0 and not _set_pieces.is_empty():
		return
	var have := {}
	for sp: Dictionary in _set_pieces:
		have[sp["id"]] = true
	var add := func(id: String, kind: String, pos: Variant) -> void:
		if have.has(id):
			return
		var xz := Vector2.INF
		if pos is Vector2:
			xz = pos
		elif pos is Vector3:
			xz = Vector2((pos as Vector3).x, (pos as Vector3).z)
		if xz.is_finite():
			_set_pieces.append({"id": id, "kind": kind, "pos": xz})
			have[id] = true
	var rg: RegionPager = v.world.region
	if rg != null and rg.design != null:
		for s: Dictionary in rg.design.sites:
			if String(s.get("kind", "")) != "settlement":
				add.call(String(s.get("id", "")), "site:" + String(s.get("kind", "")), s.get("pos"))
	var pl: Object = ValleyLife.of(v).provider("places")
	if pl != null:
		for r: Dictionary in pl.get(&"plan_list"):
			add.call(String(r["id"]), "place:" + String(r.get("poi", "")), r.get("pos"))
		for n: Dictionary in pl.get(&"nest_list"):
			add.call(String(n["id"]), "nest:" + String(n.get("kind", "")), n.get("pos"))


# ------------------------------------------------------------------ the road graph

var g_pts := PackedVector2Array()
var g_adj: Array = []


func _add_poly(poly: PackedVector2Array) -> void:
	var prev_i := -1
	for i in poly.size():
		var steps := 1
		if i > 0:
			steps = maxi(1, int(ceil(poly[i - 1].distance_to(poly[i]) / 6.0)))
		for s in range(1, steps + 1):
			var q := poly[i] if i == 0 else poly[i - 1].lerp(poly[i], float(s) / float(steps))
			g_pts.append(q)
			g_adj.append([])
			var me := g_pts.size() - 1
			if prev_i >= 0:
				(g_adj[me] as Array).append(prev_i)
				(g_adj[prev_i] as Array).append(me)
			prev_i = me


func _join(near_m: float) -> void:
	var cells := {}
	for i in g_pts.size():
		var c := Vector2i(floori(g_pts[i].x / near_m), floori(g_pts[i].y / near_m))
		if not cells.has(c):
			cells[c] = []
		(cells[c] as Array).append(i)
	for i in g_pts.size():
		var c := Vector2i(floori(g_pts[i].x / near_m), floori(g_pts[i].y / near_m))
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for j: int in cells.get(c + Vector2i(dx, dy), []):
					if j > i and not (g_adj[i] as Array).has(j) and g_pts[i].distance_to(g_pts[j]) < near_m:
						(g_adj[i] as Array).append(j)
						(g_adj[j] as Array).append(i)


func _nearest(q: Vector2) -> int:
	var bi := 0
	for i in g_pts.size():
		if g_pts[i].distance_squared_to(q) < g_pts[bi].distance_squared_to(q):
			bi = i
	return bi


## Dijkstra with a binary heap: [dist, prev].
func _dijkstra(from: int) -> Array:
	var n := g_pts.size()
	var dist := PackedFloat64Array()
	dist.resize(n)
	dist.fill(1e9)
	var prev := PackedInt32Array()
	prev.resize(n)
	prev.fill(-1)
	# 64 bits: rounded to 32 a distance could look shorter again, and the queue doubled for ever (seed 11 on the one tree).
	var hk := PackedFloat64Array()
	var hv := PackedInt32Array()
	dist[from] = 0.0
	_hpush(hk, hv, 0.0, from)
	while hk.size() > 0:
		var top := _hpop(hk, hv)
		var du: float = top[0]
		var u: int = top[1]
		if du > dist[u]:
			continue
		for w: int in g_adj[u]:
			var nd := du + g_pts[u].distance_to(g_pts[w])
			if nd < dist[w]:
				dist[w] = nd
				prev[w] = u
				_hpush(hk, hv, nd, w)
	return [dist, prev]


static func _hpush(hk: PackedFloat64Array, hv: PackedInt32Array, k: float, val: int) -> void:
	hk.append(k)
	hv.append(val)
	var i := hk.size() - 1
	while i > 0:
		var par := (i - 1) / 2
		if hk[par] <= hk[i]:
			break
		var tk := hk[par]; hk[par] = hk[i]; hk[i] = tk
		var tv := hv[par]; hv[par] = hv[i]; hv[i] = tv
		i = par


static func _hpop(hk: PackedFloat64Array, hv: PackedInt32Array) -> Array:
	var out := [hk[0], hv[0]]
	var last := hk.size() - 1
	hk[0] = hk[last]
	hv[0] = hv[last]
	hk.resize(last)
	hv.resize(last)
	var i := 0
	while true:
		var l := i * 2 + 1
		var r := l + 1
		var m := i
		if l < hk.size() and hk[l] < hk[m]:
			m = l
		if r < hk.size() and hk[r] < hk[m]:
			m = r
		if m == i:
			break
		var tk := hk[m]; hk[m] = hk[i]; hk[i] = tk
		var tv := hv[m]; hv[m] = hv[i]; hv[i] = tv
		i = m
	return out


func _path(tree: Array, to_i: int) -> PackedVector2Array:
	var prev: PackedInt32Array = tree[1]
	var out := PackedVector2Array()
	var k := to_i
	while k >= 0:
		out.append(g_pts[k])
		k = prev[k]
	out.reverse()
	return out


# ------------------------------------------------------------------ the hands

func _release() -> void:
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")


func _hold() -> void:
	Input.action_press(&"move_forward")
	if sprint:
		Input.action_press(&"sprint")


## Follows `path` by keys to its end. Returns true when the end was reached within 5 m.
func follow(path: PackedVector2Array, label: String) -> bool:
	leg = label
	var t0 := played_s()
	var m0 := _metres
	var n := path.size()
	if n == 0:
		return true
	var goal := 0
	var reach := 6.0 if mode == "ride" else 3.0
	var best := INF
	var best_t := played_s()
	var steps0: int = how["step"] + how["nudge"]
	_hold()
	var ok := false
	while true:
		await physics_frame
		how["key_frames"] += 1
		watch()
		if played_s() - _wrote_s >= BIN_S:
			_write(_plan, true)
		if played_s() > cap_s:
			_fail("played-time cap %.0f min reached on '%s'" % [cap_s / 60.0, label])
			break
		if v._is_any_modal_open() or p.panel() != "":
			_release()
			var esc: int = await p.close_all()
			how["cards_closed"] += 1
			if esc == 99:
				_fail("a panel would not close: " + p.panel())
				break
			_hold()
		var xz := _xz()
		while goal < n - 1 and xz.distance_to(path[goal]) < reach:
			goal += 1
		var left := xz.distance_to(path[n - 1])
		if goal >= n - 1 and left < 5.0:
			ok = true
			break
		var to := Vector3(path[goal].x, 0.0, path[goal].y)
		p.look_at(to)
		var dg := xz.distance_to(path[goal]) + float(n - 1 - goal) * 1000.0
		if dg < best - 0.5:
			best = dg
			best_t = played_s()
		elif played_s() - best_t > 4.0:
			# stuck: four seconds without getting closer. The stepping fallback, counted and placed.
			var nxt := mini(goal + 3, n - 1)
			_release()
			var rec := {"t": snappedf(played_s(), 0.1), "x": roundi(xz.x), "z": roundi(xz.y), "leg": label,
				"to_x": roundi(path[nxt].x), "to_z": roundi(path[nxt].y)}
			var vm := ValleyMounts.of(v)
			if mode == "ride" and vm != null and vm.is_mounted(slot):
				var hb := vm.body(slot)
				hb.place(Vector3(path[nxt].x, v.world.ground_y_at(path[nxt].x, path[nxt].y) + 0.4, path[nxt].y), hb.rotation.y)
				how["nudge"] += 1
				rec["how"] = "horse set on"
			else:
				await LJ.walk_to(self, v, Vector3(path[nxt].x, 0.0, path[nxt].y), 0.5)
				how["step"] += 1
				rec["how"] = "stepped"
			stuck.append(rec)
			print("COUNT STUCK %s" % str(rec))
			goal = nxt
			best = INF
			best_t = played_s()
			_hold()
	_release()
	await p.frames(2)
	var r := {"leg": label, "ok": ok, "t0": snappedf(t0, 0.1), "played_s": snappedf(played_s() - t0, 0.1), "metres": roundi(_metres - m0),
		"route_m": roundi(_len(path)), "stuck": how["step"] + how["nudge"] - steps0, "mode": mode,
		"end_off_m": snappedf(_xz().distance_to(path[n - 1]), 0.1)}
	legs.append(r)
	print("COUNT LEG %s" % str(r))
	_write(_plan, true)
	if not ok:
		_fail("leg '%s' not finished: %.0f m from its end" % [label, r["end_off_m"]])
	return ok


static func _len(path: PackedVector2Array) -> float:
	var s := 0.0
	for i in path.size() - 1:
		s += path[i].distance_to(path[i + 1])
	return s


## The horse, as a player gets her: Harrow's Stable's card (Buy, Saddle), then E beside her. Returns "" when riding.
func get_horse() -> String:
	var vm := ValleyMounts.of(v)
	if vm == null:
		return "no mounts system in the valley"
	leg = "to the stable"
	var price := ValleyMounts.price_cp()
	if not vm.owns_horse(slot) and int(p.purse()) < price:
		return "the purse holds %d copper; Bramble costs %d (no other horse a player can reach at the start)" % [p.purse(), price]
	var use: Vector3 = vm.stable.get("use", Vector3.INF)
	if not use.is_finite():
		return "no stable placed"
	await p.go(use, 1.0)
	p.look_at(vm.stable.get("pos", use) if vm.stable.get("pos") is Vector3 else use)
	await p.frames(6)
	watch()
	await p.key("E")
	await p.frames(8)
	watch()
	var ids: PackedStringArray = p.card_ids()
	if not vm.owns_horse(slot):
		if not ("buy" in ids):
			await p.close_all()
			return "no Buy on the stable's card (HUD '%s', card %s)" % [p.hud_prompt(), str(ids)]
		await p.press_card("buy")
		await p.frames(10)
		watch()
		if not vm.owns_horse(slot):
			await p.close_all()
			return "Buy did not give her (purse %d, card %s)" % [p.purse(), str(p.card_ids())]
		ids = p.card_ids()
		if ids.is_empty():
			await p.key("E")
			await p.frames(8)
			ids = p.card_ids()
	if vm.body(slot) != null and vm.body(slot).mode == &"stabled":
		if not ("saddle" in ids):
			await p.close_all()
			return "no Saddle on the card: %s" % str(ids)
		await p.press_card("saddle")
		await p.frames(10)
	await p.close_all()
	var hb := vm.body(slot)
	if hb == null:
		return "no horse body"
	await p.go(hb.global_position, 1.6, false)
	p.look_at(hb.global_position)
	await p.frames(6)
	watch()
	await p.key("E")
	await p.frames(30)
	watch()
	if not vm.is_mounted(slot):
		return "E beside her did not mount (HUD '%s', can_mount %s)" % [p.hud_prompt(), str(vm.can_mount(slot))]
	return ""


# ------------------------------------------------------------------ the run

func _run() -> void:
	wall0 = Time.get_ticks_msec()
	var region_env := OS.get_environment("REALM_REGION")
	print("COUNT seed %d preset %s REALM_REGION='%s' out %s" % [seed_val, preset, region_env, out_path])
	p = QP.new(self, "country_%d" % seed_val)
	var j: Dictionary = await ZJ.begin(self, "country_%d" % seed_val, preset, seed_val)
	p.j = j
	p.v = j.get("v")
	v = p.v
	if not bool(j.get("ok", false)) or v == null:
		_fail("boot: " + String(j.get("error", "no valley")))
		_write({})
		quit(1)
		return
	slot = v.local_slot
	p.t0_tick = p.tick()
	await p.frames(90)
	phys0 = Engine.get_physics_frames()
	print("COUNT booted in %.0f s" % ((Time.get_ticks_msec() - wall0) / 1000.0))
	var rg: RegionPager = v.world.region
	if rg == null or rg.design == null or rg.design.settlement_recs.is_empty():
		_fail("no region (REALM_REGION=1?) or no outlying settlements")
		_write({})
		quit(1)
		return
	# The start: whatever New Journey put up (The Road In's question, a card) is answered by Esc, as a player would.
	var asking := ValleyOrientation.is_asking(v)
	var esc: int = await p.close_all()
	if esc == 99:
		_fail("could not close the opening panels: " + p.panel())
	print("COUNT opening: road choice asked %s; Esc x%d; asked now %s" % [asking, esc, ValleyOrientation.is_asking(v)])
	# ---- the road graph and the loop
	var start := _xz()
	for id: Variant in rg.design.road_splines:
		_add_poly(rg.design.road_splines[id] as PackedVector2Array)
	var n_road := g_pts.size()
	for rec0: Dictionary in rg.design.settlement_recs:
		for st: Dictionary in rec0.get("streets", []):
			_add_poly(st["points"] as PackedVector2Array)
	_join(14.0)
	var s_i := _nearest(start)
	var t_start := _dijkstra(s_i)
	var towns: Array = []
	for rec1: Dictionary in rg.design.settlement_recs:
		var gi := _nearest(rec1["pos"] as Vector2)
		var dd: float = (t_start[0] as PackedFloat64Array)[gi]
		var row := {"name": String(rec1.get("name", "")), "hamlet_id": String(rec1.get("hamlet_id", "")), "pos": rec1["pos"], "gi": gi,
			"road_m": dd, "crow_m": start.distance_to(rec1["pos"] as Vector2), "off_m": g_pts[gi].distance_to(rec1["pos"] as Vector2),
			"trade": String(rec1.get("trade", ""))}
		print("COUNT town %s (%s) at (%.0f, %.0f): %.0f m by road, %.0f m straight, graph %.0f m off its centre" % [row["name"],
			row["hamlet_id"], (row["pos"] as Vector2).x, (row["pos"] as Vector2).y, dd, row["crow_m"], row["off_m"]])
		if dd < 1e8:
			towns.append(row)
		else:
			_fail("town %s is not joined to Belorgard by the road graph" % row["name"])
	towns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["road_m"]) < float(b["road_m"]))
	if towns.size() < n_towns:
		_fail("only %d outlying towns reachable by road (wanted %d): all visited" % [towns.size(), n_towns])
	var pick := towns.slice(0, mini(n_towns, towns.size()))
	# The shortest loop through them (every order tried, a fixed order on ties).
	var trees := {}
	for t: Dictionary in pick:
		trees[t["hamlet_id"]] = _dijkstra(int(t["gi"]))
	var best_order: Array = []
	var best_len := INF
	for order: Array in _perms(range(pick.size())):
		var total := float((t_start[0] as PackedFloat64Array)[int(pick[order[0]]["gi"])])
		for k in range(1, order.size()):
			total += float((trees[pick[order[k - 1]]["hamlet_id"]][0] as PackedFloat64Array)[int(pick[order[k]]["gi"])])
		total += float((trees[pick[order[order.size() - 1]]["hamlet_id"]][0] as PackedFloat64Array)[s_i])
		if total < best_len - 0.5:
			best_len = total
			best_order = order
	var loop: Array = best_order.map(func(k: int) -> Dictionary: return pick[k])
	print("COUNT graph %d road points (%d with streets); start (%.0f, %.0f); loop %s, %.0f m by road" % [n_road, g_pts.size(),
		start.x, start.y, str(loop.map(func(t: Dictionary) -> String: return String(t["name"]))), best_len])
	var plan := {"start": [roundi(start.x), roundi(start.y)], "loop_m": roundi(best_len),
		"towns_all": towns.map(func(t: Dictionary) -> Dictionary: return {"name": t["name"], "hamlet_id": t["hamlet_id"],
			"x": roundi((t["pos"] as Vector2).x), "z": roundi((t["pos"] as Vector2).y), "road_m": roundi(float(t["road_m"])), "trade": t["trade"]}),
		"loop": loop.map(func(t: Dictionary) -> String: return String(t["name"]))}
	_refresh_places()
	var kinds := {}
	for sp: Dictionary in _set_pieces:
		kinds[sp["kind"]] = int(kinds.get(sp["kind"], 0)) + 1
	plan["set_pieces"] = kinds
	print("COUNT set pieces known: %s" % str(kinds))
	if probe:
		_write(plan)
		await p.finish()
		quit(0)
		return
	# ---- the horse
	_toast_n = p.toasts.size()
	_found_n = -1
	var why: String = await get_horse()
	if why == "":
		mode = "ride"
		mode_why = "bought Bramble at Harrow's Stable by its card and mounted by E"
	else:
		mode = "walk"
		mode_why = why
	print("COUNT mode %s: %s" % [mode, mode_why])
	_plan = plan
	plan["mode"] = mode
	plan["mode_why"] = mode_why
	# ---- the loop by keys
	_town = _town_here(_xz())
	var here := _nearest(_xz())
	var stops: Array = loop.duplicate()
	stops.append({"name": "Belorgard", "gi": s_i, "pos": start, "hamlet_id": ""})
	var prev_name := "Belorgard"
	for stop: Dictionary in stops:
		if skip > 0:                                  # skip=N: the first N legs were walked in another run; he is set down at their end
			skip -= 1
			prev_name = String(stop["name"])
			here = int(stop["gi"])
			if skip == 0:
				p.teleport(Vector3(g_pts[here].x, 0.0, g_pts[here].y))
				await p.frames(240)
				_town = _town_here(_xz())
				_last_prompt = ""
				print("COUNT set down at %s" % prev_name)
			continue
		var tr := _dijkstra(here)
		var path := _path(tr, int(stop["gi"]))
		path.append(stop["pos"] as Vector2)
		var ok := await follow(path, "%s -> %s" % [prev_name, String(stop["name"])])
		if played_s() > cap_s:
			break
		if not ok and _xz().distance_to(stop["pos"] as Vector2) > 40.0:
			_fail("did not reach %s by road; going on from where he stands" % String(stop["name"]))
		here = _nearest(_xz())
		prev_name = String(stop["name"])
	leg = "end"
	_write(plan)
	await p.finish()
	quit(0)


static func _perms(a: Array) -> Array:
	if a.size() <= 1:
		return [a]
	var out: Array = []
	for i in a.size():
		var rest := a.duplicate()
		rest.remove_at(i)
		for r: Array in _perms(rest):
			out.append([a[i]] + r)
	return out


# ------------------------------------------------------------------ the count

func _summary() -> Dictionary:
	var end := played_s()
	var nb := int(ceil(maxf(end, 1.0) / BIN_S))
	var times: Array = []
	for e: Dictionary in events:
		if String(e["cat"]) != "draw":
			times.append(float(e["t"]))
	times.sort()
	var marks: Array = [0.0] + times + [end]
	var gaps: Array = []
	for i in marks.size() - 1:
		gaps.append([float(marks[i]), float(marks[i + 1])])
	var bins: Array = []
	for b in nb:
		var b0 := b * BIN_S
		var b1 := minf((b + 1) * BIN_S, end)
		var looks: Array = []
		var acts: Array = []
		var draws: Array = []
		var legs_in := {}
		var clock0 := ""
		var clock1 := ""
		for e: Dictionary in events:
			var t := float(e["t"])
			if t < b0 or t >= b1 + (0.001 if b == nb - 1 else 0.0):
				continue
			if clock0 == "":
				clock0 = String(e["clock"])
			clock1 = String(e["clock"])
			legs_in[e["leg"]] = true
			match String(e["cat"]):
				"look": looks.append("%s: %s" % [e["kind"], String(e["text"]).left(70)])
				"act": acts.append(String(e["text"]).left(70))
				"draw": draws.append(String(e["text"]).left(90))
		var longest := 0.0
		var at := []
		for gp: Array in gaps:
			var lo := maxf(float(gp[0]), b0)
			var hi := minf(float(gp[1]), b1)
			if hi - lo > longest:
				longest = hi - lo
				at = [snappedf(float(gp[0]), 0.1), snappedf(float(gp[1]), 0.1)]
		bins.append({"bin": b, "from_min": b * 10, "to_min": snappedf(b1 / 60.0, 0.1), "clock": [clock0, clock1], "metres": roundi(float(_bin_m.get(b, 0.0))),
			"looks": looks.size(), "acts": acts.size(), "longest_nothing_s": roundi(longest), "longest_at_s": at,
			"look_list": looks, "act_list": acts, "draws": draws, "legs": legs_in.keys()})
	var lg := 0.0
	var lg_at := []
	for gp: Array in gaps:
		if float(gp[1]) - float(gp[0]) > lg:
			lg = float(gp[1]) - float(gp[0])
			lg_at = gp
	var long_gaps: Array = []
	for gp: Array in gaps:
		if float(gp[1]) - float(gp[0]) >= 120.0:
			long_gaps.append({"from_s": snappedf(float(gp[0]), 0.1), "to_s": snappedf(float(gp[1]), 0.1), "s": roundi(float(gp[1]) - float(gp[0])),
				"from": _event_at(float(gp[0])), "to": _event_at(float(gp[1]))})
	var n_look := 0
	var n_act := 0
	# Moments: looks that are not an echo ("No sign now of ...", told of an encounter already passed), those within
	# MOMENT_S of the moment's first look counted once (a place's set piece, its toast and its "found" are one look).
	var moments: Array = []
	var echoes := 0
	for e: Dictionary in events:
		n_look += 1 if String(e["cat"]) == "look" else 0
		n_act += 1 if String(e["cat"]) == "act" else 0
		if String(e["cat"]) != "look":
			continue
		if String(e["kind"]) == "toast" and String(e["text"]).begins_with("No sign now"):
			echoes += 1
			continue
		if moments.is_empty() or float(e["t"]) - float((moments[moments.size() - 1] as Dictionary)["t"]) > MOMENT_S:
			moments.append({"t": e["t"], "what": "%s: %s" % [e["kind"], String(e["text"]).left(60)], "x": e["x"], "z": e["z"], "leg": e["leg"]})
	var mgaps: Array = []
	var mprev := 0.0
	for m: Dictionary in moments:
		mgaps.append(float(m["t"]) - mprev)
		mprev = float(m["t"])
	mgaps.append(end - mprev)
	var mlong := 0.0
	for gx: float in mgaps:
		mlong = maxf(mlong, gx)
	return {"played_s": snappedf(end, 0.1), "played_min": snappedf(end / 60.0, 0.1), "game_min": p.played_min() if p != null and v != null else 0,
		"wall_s": roundi((Time.get_ticks_msec() - wall0) / 1000.0), "metres": roundi(_metres), "looks": n_look, "acts": n_act,
		"looks_per_10": snappedf(n_look / maxf(end / BIN_S, 0.01), 0.1), "acts_per_10": snappedf(n_act / maxf(end / BIN_S, 0.01), 0.1),
		"look_moments": moments.size(), "echo_toasts": echoes, "moments_per_10": snappedf(moments.size() / maxf(end / BIN_S, 0.01), 0.1),
		"mean_s_between_moments": roundi(end / maxf(moments.size(), 1.0)), "longest_without_a_look_moment_s": roundi(mlong), "moments": moments,
		"longest_nothing_s": roundi(lg), "longest_nothing_at": lg_at, "gaps_over_2min": long_gaps, "bins": bins, "gauge": _gauge()}


## The gauge of SPEC_LEDGER G137, road by road: minutes of play between two things to act on (from setting out to the first, and from the last to the
## end of the road, counted too). Two within MOMENT_S of each other are one.
func _gauge() -> Array:
	var roads := {}
	var order: Array[String] = []
	var last_leg := ""
	for e: Dictionary in events:
		var lg := String(e["leg"])
		if not roads.has(lg):
			roads[lg] = {"from": float(e["t"]), "to": float(e["t"]), "acts": [] as Array[float]}
			order.append(lg)
			if roads.has(last_leg):
				(roads[lg] as Dictionary)["from"] = float((roads[last_leg] as Dictionary)["to"])
		last_leg = lg
		var r: Dictionary = roads[lg]
		r["to"] = float(e["t"])
		var ts: Array[float] = r["acts"]
		if String(e["cat"]) == "act" and (ts.is_empty() or float(e["t"]) - ts[ts.size() - 1] > MOMENT_S):
			ts.append(float(e["t"]))
	var out: Array = []
	for lg: String in order:
		var r: Dictionary = roads[lg]
		var marks: Array[float] = [float(r["from"])]
		marks.append_array(r["acts"] as Array[float])
		marks.append(float(r["to"]))
		var longest := 0.0
		var shortest := INF
		for i in range(1, marks.size()):
			longest = maxf(longest, marks[i] - marks[i - 1])
			if i > 1 and i < marks.size() - 1:
				shortest = minf(shortest, marks[i] - marks[i - 1])
		out.append({"road": lg, "min": snappedf((float(r["to"]) - float(r["from"])) / 60.0, 0.1), "acts": (r["acts"] as Array).size(),
			"longest_min": snappedf(longest / 60.0, 0.1), "shortest_min": snappedf(shortest / 60.0, 0.1) if is_finite(shortest) else -1.0})
	return out


func _event_at(t: float) -> Dictionary:
	for e: Dictionary in events:
		if absf(float(e["t"]) - t) < 0.05 and String(e["cat"]) != "draw":
			return {"kind": e["kind"], "text": String(e["text"]).left(80), "x": e["x"], "z": e["z"], "leg": e["leg"]}
	return {"t": t}


## partial: the count so far (after each leg and every ten minutes of play), without the printed summary: a killed walk tells it too.
func _write(plan: Dictionary, partial := false) -> void:
	_plan = plan
	_wrote_s = played_s()
	var sm := _summary() if v != null else {}
	plan["set_piece_list"] = _set_pieces.map(func(sp: Dictionary) -> Dictionary: return {"id": sp["id"], "kind": sp["kind"],
		"x": roundi((sp["pos"] as Vector2).x), "z": roundi((sp["pos"] as Vector2).y), "basin": absf((sp["pos"] as Vector2).x) <= 256.0 and absf((sp["pos"] as Vector2).y) <= 256.0,
		"closest_m": roundi(float(sp.get("closest", -1.0))) if sp.has("closest") else -1, "closest_t": sp.get("closest_t", -1), "closest_leg": sp.get("closest_leg", "")})
	plan["traffic"] = traffic_max
	var doc := {"partial": partial, "seed": seed_val, "preset": preset, "region": OS.get_environment("REALM_REGION"), "fixed_fps": Engine.physics_ticks_per_second,
		"plan": plan, "summary": sm, "legs": legs, "how": how, "stuck": stuck, "failures": failures, "events": events,
		"errors": p.trap.lines.slice(0, 20) if p != null else [], "error_count": p.trap.count if p != null else 0}
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(doc, "  "))
		f.close()
	if partial:
		return
	if not sm.is_empty():
		print("COUNT SUMMARY seed %d: %.1f played min (%d game min, %d s wall), %d m, looks %d (%.1f/10 min; %d moments, %d echoes), acts %d (%.1f/10 min), longest nothing %d s at %s" % [
			seed_val, sm["played_min"], sm["game_min"], sm["wall_s"], sm["metres"], sm["looks"], sm["looks_per_10"], sm["look_moments"], sm["echo_toasts"], sm["acts"], sm["acts_per_10"],
			sm["longest_nothing_s"], str(sm["longest_nothing_at"])])
		for b: Dictionary in sm["bins"]:
			print("COUNT BIN %d-%s min %s: %d m, look %d, act %d, longest nothing %d s" % [b["from_min"], str(b["to_min"]), str(b["clock"]), b["metres"], b["looks"], b["acts"], b["longest_nothing_s"]])
	print("COUNT failures %d, stuck %d; JSON %s" % [failures.size(), stuck.size(), ProjectSettings.globalize_path(out_path)])
