extends SceneTree
## Cloud W (PR's month, 30 December: Free Cities, seed 2, "who does what the road post says earns 96 to 242 a road day"): what the
## road post earns over the peoples' starts. No valley is built: a journey's session, its near country laid (RegionDesign), and the
## game's own functions for every word, price and trade. A measure, no test: test_w_road_post_pays.gd holds the bound.
##   post   he does what the card says and no more: the row that gains most an hour, up to ten pieces of the one good it names, sells
##          there, takes home what that town's post names; a second time if he is back before two (PR's trader, pr_month.gd)
##   rich   he knows every price: the best load of all goods, out and home (the most a trader can have)
##   godot --headless --path game --script res://tests/w_travel/probe_w_road_post.gd -- [preset=a,b] [seeds=1,2,3] [days=10] [talk=1] [how=post,rich] [horse=0] [far=1: before the cure] [near_over=1.35] [near_history=0.25]
const SLOT := 0
const KEEP := 19                 # bed and board of a day (docs/cloud/w/TRADING_DAYS.md)
const START := 225
const PF := preload("res://tests/pr/pr_first_seeds.gd")
const JK := preload("res://core/journey_knobs.gd")
const GOODS := ValleySurfaces.BASE_PRICES


class Reg extends RefCounted:
	var design: RegionDesign = null
	var sites_kit: Object = null


class World extends RefCounted:
	var region: Reg = Reg.new()


class Host extends Node:
	var session: ValleySession = null
	var local_slot := 0
	var world: Variant = null
	var hud: Variant = null
	var living_clock: Variant = null
	var _region_on := true


class Horse extends RefCounted:
	func to_dict(_slot := 0) -> Dictionary:
		return {"horses": [{"id": "bramble"}]}


var a := {}
var menu: MainMenu
var s: ValleySession
var sf: ValleySurfaces
var land: ValleyLand
var rt: ValleyRoadTravel
var host: Host
var home := 0
var hour := 8.0
var said: PackedStringArray = []
var held := {}                   # good -> [pieces, what they cost]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for x: String in OS.get_cmdline_user_args():
		a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	_run.call_deferred()


## New Journey's own world of `preset` on `seed_v`: the menu's hands as far as "Begin", the valley itself left out.
func open(preset: String, seed_v: int) -> bool:
	menu.select_preset(preset)
	menu.set_world_seed(seed_v)
	var c: Dictionary = menu.launch_new_world()
	if not bool(c.get("ok", false)):
		print("menu: ", c.get("error", c))
		return false
	s = ValleySession.new()
	var b := s.boot({"seed": seed_v, "preset": preset, "jump_in_year": 2, "player_slots": [SLOT], "config_overrides": JK.world_rules(preset, c["overrides"]),
		"opening_start": true, "start_hour": c["start_hour"], "settlement_id": c["settlement_id"], "chronicle": c["chronicle"], "chronicle_state_hash": c["state_hash"],
		"background": c["background"], "country_rows": c.get("country_rows")})
	if not bool(b.get("ok", false)):
		print("boot: ", b)
		return false
	if a.get("horse", "1") == "1":
		s.game_session.register_subsystem("valley_mounts", Horse.new())
	sf = s.surfaces
	host = Host.new()
	host.session = s
	var w := World.new()
	host.world = w
	root.add_child(host)
	home = s.active_settlement_id
	var plan := RegionDesign.plan_for(s, home, seed_v, {})
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(seed_v)
	var d := RegionDesign.new()
	d.country_rev = s.country_rev
	d.settlement_facts = SettlementPlanner.facts_from(s.chronicle, plan)
	d.setup(bel, seed_v, plan, true)
	w.region.design = d
	var src: Array = []
	for h: Dictionary in plan.get("hamlets", []):
		src.append(h.duplicate())
	s.valley_map.adopt_plan(src, s.chronicle, s.structure_states)
	s.valley_map.ways_m = RoadWays.between(plan, float(ValleyRoadTravel.cfg("way").get("off_road", 1.4)))
	LandWorth.bind(s, d)
	land = ValleyLand.new()
	land.name = ValleyLand.NODE_NAME
	land.host = host
	land.shared = land._new_shared()
	land._bind_surfaces()
	host.add_child(land)
	land.set_process(false)
	rt = ValleyRoadTravel.new()
	rt.host = host
	s.slot_locations[SLOT] = home
	return true


func shut() -> void:
	land._surfaces_bound = null
	sf.unit_mult = Callable()
	sf.own_trade = Callable()
	rt.free()
	host.free()
	s = null


func go(sid: int) -> void:
	s.active_settlement_id = sid
	s.slot_locations[SLOT] = sid
	s._sync_market_prices_from_chronicle(sid)
	land._apply_market()


func here() -> int:
	return s.active_settlement_id


## The market of the town he stands in and what its stalls lay out: [market id, {good: true}].
func stalls() -> Array:
	if here() == home:
		var all := {}
		for g: StringName in GOODS:
			all[String(g)] = true
		return [&"", all]
	var sh := SettlementServices.shelves_of(host, here(), s.chronicle, s)
	return [StringName(sh.get("market", &"")), sh.get("goods", {})]


func do(op: StringName, g: StringName, n: int, mid: StringName) -> int:
	var c0 := sf.coin_of(SLOT)
	var args := {"source": &"market", "good": g, "qty": n}
	if mid != &"":
		args["market"] = mid
	sf.submit(SLOT, op, args)
	sf.flush()
	return sf.coin_of(SLOT) - c0


func pass_hours(h: float) -> void:
	var t0 := int(s.chronicle.call(&"get_tick"))
	hour += h
	s.chronicle.call(&"run_to_tick", t0 + roundi(h * 60.0))
	land._catch_up()


# ------------------------------------------------------------------ who does what the post says

func words(home_only: bool) -> Dictionary:
	var rx := RegEx.create_from_string("Worth carrying there: (.+), (\\d+) coppers? at the stalls here and (\\d+) coppers? there")
	var best := {}
	for x: Dictionary in rt.destinations(SLOT):
		var sid := int(x["settlement_id"])
		var h := float((x["plan"] as Dictionary).get("travel_hours", 99.0))
		if not bool((x["plan"] as Dictionary).get("ok", false)) or (home_only and sid != home) or (not home_only and hour + h * 2.0 > 18.5):
			continue
		var m := rx.search(rt.price_word(SLOT, sid))
		var row := {"sid": sid, "name": x["name"], "good": &"", "gain": 0.0, "hours": h}
		if m != null:
			for g: StringName in GOODS:
				if ValleySurfaces.display_name(g).to_lower() == m.get_string(1).to_lower():
					row["good"] = g
			row["there"] = int(m.get_string(3))
			row["gain"] = float(int(m.get_string(3)) - int(m.get_string(2))) / maxf(0.5, h)
		elif not home_only:
			continue
		if best.is_empty() or float(row["gain"]) > float(best["gain"]):
			best = row
	return best


func leg_post(back: bool) -> bool:
	var w := words(back)
	if w.is_empty():
		return false
	var g: StringName = w["good"]
	var st := stalls()
	var n := 0
	var paid := 0
	if g != &"" and (st[1] as Dictionary).has(String(g)):
		while n < 10:
			var p := sf.buy_price_for(SLOT, g, st[0])
			if sf.coin_of(SLOT) - p <= 25 or float(p) >= float(w["there"]) * (1.0 - 0.07 * n):
				break
			var c := do(&"buy", g, 1, st[0])
			if c >= 0:
				break
			paid -= c
			n += 1
	pass_hours(float(w["hours"]))
	go(int(w["sid"]))
	var got := 0
	st = stalls()
	if n > 0:
		var had: Array = held.get(g, [0, 0])
		held[g] = [int(had[0]) + n, int(had[1]) + paid]
	for g2: StringName in held.keys():             # what he could not sell well he keeps for the next town
		var per := float(held[g2][1]) / float(held[g2][0])
		while int(held[g2][0]) > 0 and float(sf.sell_price_for(SLOT, g2, st[0])) > 0.8 * per:
			var c2 := do(&"sell", g2, 1, st[0])
			if c2 <= 0:
				break
			got += c2
			held[g2] = [int(held[g2][0]) - 1, float(held[g2][1]) - per]
		if int(held[g2][0]) <= 0:
			held.erase(g2)
	said.append("%s %d %s %d>%d" % [w["name"], n, g, paid, got])
	return true


# ------------------------------------------------------------------ who knows every price

## The best load from here to `to` for the coin he has: {gain, goods: {good: n}}.
func best_load(to: int, coin: int) -> Dictionary:
	var from := here()
	var st := stalls()
	var asks := {}
	for g: StringName in GOODS:
		if (st[1] as Dictionary).has(String(g)):
			var row: Array = []
			for k in mini(24, int(sf.market_of(st[0]).stock.get(g, 0))):
				row.append(sf.buy_price_for(SLOT, g, st[0], k))
			asks[g] = row
	go(to)
	var st2 := stalls()
	var till := int(sf.market_of(st2[0]).merchant_coin)
	var units: Array = []
	for g: StringName in asks:
		for k in (asks[g] as Array).size():
			var give := sf.sell_price_for(SLOT, g, st2[0], k)
			if give <= int(asks[g][k]):
				break
			units.append([float(give - int(asks[g][k])) / float(asks[g][k]), g, int(asks[g][k]), give])
	go(from)
	stalls()
	units.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var out := {"gain": 0, "goods": {}}
	for u: Array in units:
		if int(u[2]) > coin or int(u[3]) > till:
			continue
		coin -= int(u[2])
		till -= int(u[3])
		out["gain"] += int(u[3]) - int(u[2])
		out["goods"][u[1]] = int(out["goods"].get(u[1], 0)) + 1
	return out


func leg_rich() -> bool:
	var coin := sf.coin_of(SLOT) - KEEP
	var pick := {}
	for x: Dictionary in rt.destinations(SLOT):
		var h := float((x["plan"] as Dictionary).get("travel_hours", 99.0))
		if not bool((x["plan"] as Dictionary).get("ok", false)) or hour + h > 17.4:
			continue
		var l := best_load(int(x["settlement_id"]), coin)
		var from := here()
		go(int(x["settlement_id"]))
		var then := 0
		if hour + h * 2.0 <= 17.4:
			then = int(best_load(from, coin)["gain"])
		go(from)
		var score := float(int(l["gain"]) + then) / (h * (2.0 if then > 0 else 1.0))
		if score > float(pick.get("score", 0.0)):
			pick = {"score": score, "sid": int(x["settlement_id"]), "name": x["name"], "hours": h, "load": l}
	if pick.is_empty():
		return false
	var st := stalls()
	var c0 := sf.coin_of(SLOT)
	for g: StringName in pick["load"]["goods"]:
		do(&"buy", g, int(pick["load"]["goods"][g]), st[0])
	var paid := c0 - sf.coin_of(SLOT)
	pass_hours(float(pick["hours"]))
	go(int(pick["sid"]))
	st = stalls()
	var got := 0
	for g: StringName in pick["load"]["goods"]:
		if sf.goods_of(SLOT, g) > 0:
			got += do(&"sell", g, sf.goods_of(SLOT, g), st[0])
	said.append("%s %s %d>%d" % [pick["name"], str(pick["load"]["goods"]), paid, got])
	return true


# ------------------------------------------------------------------ the days

## `days` of it from a purse of START: {clear: copper a day after bed and board, best: the best day, days: [...]}.
func play(how: String, days: int) -> Dictionary:
	land.shared = land._new_shared()
	held = {}
	sf.markets.clear()
	for g: StringName in GOODS:
		sf.credit_goods(SLOT, g, -sf.goods_of(SLOT, g))
	sf.credit_coin(SLOT, START - sf.coin_of(SLOT))
	s.purse.adopt(SLOT)
	go(home)
	var row: Array = []
	for d in days:
		pass_hours(fposmod(8.0 - float(posmod(int(s.chronicle.call(&"get_tick")), 1440)) / 60.0, 24.0))
		hour = 8.0
		go(here())
		said = []
		var c0 := sf.coin_of(SLOT)
		if how == "rich":
			for _k in 6:
				if not leg_rich():
					break
		else:
			for k in 2:
				if (k > 0 and hour >= 14.0) or not leg_post(false):
					break
				leg_post(true)
		row.append(sf.coin_of(SLOT) - c0)
		if a.has("talk"):
			print("    %s d%d %+d  %s   || home %s" % [how, d + 1, row[-1], "; ".join(said), " ".join((s.price_board(home)["goods"] as Array).map(func(g: Dictionary) -> String: return "%s %.1f" % [String(g["theme_id"]).left(4), g["index_ratio"]]))])
		sf.credit_coin(SLOT, -mini(KEEP, sf.coin_of(SLOT)))
	var sum := 0
	for r: int in row:
		sum += r
	return {"clear": float(sum) / days - KEEP, "best": row.max(), "days": row}


func board_line() -> String:
	var out: PackedStringArray = []
	for sid: int in [home] + s.place_lands.keys():
		var rec: Dictionary = s.place_lands.get(sid, {})
		var r: PackedStringArray = []
		for g: Dictionary in s.price_board(sid).get("goods", []):
			if GOODS.has(StringName(String(g["theme_id"]))):
				r.append("%s %.2f" % [String(g["theme_id"]).left(4), float(g["index_ratio"])])
		out.append("    %s %s %s [%s] %.1fh: %s" % [s.settlement_name(sid), rec.get("tier", "home"), rec.get("biome", ""), ",".join(PackedStringArray(rec.get("goods", []))),
			0.0 if sid == home else float(s.plan_settlement_travel(SLOT, sid, "trot").get("travel_hours", 0.0)), " ".join(r)])
	return "\n".join(out)


## New Journey's menu, and nobody who builds the valley when it says "Begin".
func _menu() -> void:
	menu = await PF.menu_of(self, "road_post")
	for cn: Dictionary in menu.start_world.get_connections():
		menu.start_world.disconnect(cn["callable"])


func _run() -> void:
	await _menu()
	LandWorth.planted_far = a.get("far", "0") == "1"
	for k: String in ["near_over", "near_history"]:
		if a.has(k):
			LandWorth.cfg()[k] = float(a[k])
	var presets := String(a.get("preset", "old_empire,free_cities,dark_age,frontier_colonies,shattered_provinces,daggerfall_classic")).split(",")
	for preset: String in presets:
		for sd: String in String(a.get("seeds", "1,2,3")).split(","):
			var t0 := Time.get_ticks_msec()
			if not open(preset, int(sd)):
				continue
			var line := "%s %s" % [preset, sd]
			if a.has("talk"):
				print(line, " ", s.chronicle.call(&"get_date"), " home ", home, "\n", board_line())
			for how: String in String(a.get("how", "post,rich")).split(","):
				var r := play(how, int(a.get("days", "10")))
				line += " | %s %+.0f a day clear, best day %d %s" % [how, r["clear"], r["best"], str(r["days"])]
			print("ROW ", line, " (%d s)" % ((Time.get_ticks_msec() - t0) / 1000))
			shut()
	quit(0)
