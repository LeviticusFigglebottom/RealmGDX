extends SceneTree
## Cloud PR gate: the crown's works are seen, and he may lend a hand (WorksCrew, TownWorks, SettlementCrowd.set_to_work).
## The near country's places, and two walled towns of the wide one, without a window:
##   TW1 every kind of work in every place has a heap clear of the houses, its people round it an arm's length apart, a tool for each and a model for all
##   TW2 at nine every one of them is there, whatever the work and the season and wherever he lives; at ten and at three they stand at it, tool in hand; at half past twelve and in the evening nobody does; the same ones the next day
##   TW3 a matter's call and a given word go before it, each in its hours; who has gone away for the day is not sent, another has his place
##   TW4 nobody on a feast, a day of rest, in a siege, a plague or a curfew's hours; in hard weather they are under a roof
##   TW5 when it is over their days are as they were; PLANTED: a town without works has nobody called
## A real journey (a work the Chronicle itself gives a country town):
##   TW6 they are there on its days, by the town's own look
##   TW7 the key at the heap: an hour passes, the coin of an hour is paid once, who stood there minds it; three hours a day and no more
##   TW8 F5 and F9 in the middle: the same people, the same count of hours
##   TW9 the day after its last nobody is there; and no town without works had anybody
##   godot --headless --path game --script res://tests/pr/test_town_works.gd [-- only=laid|journey]   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Cost := preload("res://world/region/tools/wide_cost.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var u: Object = null
var sc: SettlementCrowd = null
var clock: ValleyClock = null
var D: RefCounted = null
var v: LivingValley = null
var launcher: Object = null


class FakeRegion extends RefCounted:
	var design: RegionDesign = null


class FakeWorld extends Node3D:
	var region: Object = null

	func ground_y_at(_x: float, _z: float) -> float:
		return 0.0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_go.call_deferred()


func _go() -> void:
	u = U.new("town_works")
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=")
	if only != "journey":
		_laid(0, "the near country")
		_laid(1, "two towns of the wide country")
	if only != "laid":
		await _journey()
	if launcher != null and is_instance_valid(launcher):
		(launcher as Node).queue_free()
	await process_frame
	await process_frame
	quit(u.finish())


# ------------------------------------------------------------------ the places as they are laid

func give(tw: SettlementCrowd.Town, st := {}) -> void:
	var ctx := {}
	if CityDay.has_day(tw.rec):
		var shops := {}
		var as_town := TownSizes.from_record(tw.rec, {})
		as_town["own_people"] = true
		as_town["people"] = TownSizes.people_of(tw.cast)
		for b: Dictionary in TownModel.plan_town(1, as_town):
			shops[String(b["building_id"])] = String(b["kind"])
		ctx = CityDay.context(tw.rec, tw.cast, shops, sc.seed_val)
	else:
		ctx = VillageDay.context(tw.rec, tw.cast, sc.seed_val)
	sc.day_of_town(tw.idx, {"absent": {}, "season": 1, "feast": false, "sorrow": false, "rest": false, "market": false, "crises": []}.merged(st, true), ctx)


## The keys of those of `tw` who stand at the works at `hour`.
func at(tw: SettlementCrowd.Town, hour: float) -> Array:
	clock.set_minute(hour * 60.0)
	var out := sc.roster_at(hour * 60.0).filter(func(x: Dictionary) -> bool: return x["settlement"] == String(tw.rec["id"]) and x["phase"] == "at" and x["kind"] == WorksCrew.KIND).map(func(x: Dictionary) -> String: return x["key"])
	out.sort()
	return out


func plans(tw: SettlementCrowd.Town) -> String:
	var out: Array = []
	var folk: Array = tw.cast["residents"]
	for ri in folk.size():
		out.append(CityDay.hours_of_day(folk[ri], ri, tw.ctx, tw.day))
	return str(out)


func _laid(rev: int, where: String) -> void:
	var dz: RegionDesign = (Cost.lay("old_empire", 1, rev) as Dictionary)["design"]
	var w := FakeWorld.new()
	var rg := FakeRegion.new()
	rg.design = dz
	w.region = rg
	root.add_child(w)
	clock = ValleyClock.new()
	sc = SettlementCrowd.new()
	root.add_child(sc)
	sc.setup(w, clock, dz, {"visuals": false, "world_seed": 1})
	var set_down: Array = []
	var gone: Array = []
	var called: Array = []
	var off: Array = []
	var after: Array = []
	var planted: Array = []
	var n := 0
	for t: Array in (WorksCrew.rules()["tools"] as Dictionary).values():
		for tool: String in t:
			if AiProps.mesh_for(StringName(tool)) == null or not SettlementCrowd.WORKS_DOES.has(StringName(tool)):
				set_down.append("no tool " + tool)
	for h: Array in (WorksCrew.rules()["heap"] as Dictionary).values():
		if AiVoxelModels.mesh(String(h[0])) == null:
			set_down.append("no heap " + String(h[0]))
	for tw: SettlementCrowd.Town in sc.towns:
		if not (CityDay.has_day(tw.rec) or (rev == 0 and VillageDay.has_day(tw.rec))) or (rev == 1 and n >= 2):
			continue
		n += 1
		sc._wake(tw)
		give(tw)
		var name_ := "%s (%s)" % [tw.rec["name"], tw.rec.get("tier", "?")]
		var before := plans(tw)
		if before.contains("\"%s\"" % WorksCrew.KIND) or not tw.day.get("called", {}).is_empty() or not at(tw, 10.0).is_empty():
			planted.append(name_)
		var crews := {}
		for k: int in TownYear.WORK_KINDS:
			var row := {"id": str(1000 + n * 10 + k), "work": TownYear.WORK_KINDS[k]}
			var c := WorksCrew.of(tw.rec, tw.cast, tw.ctx, row, dz.bridges, sc.seed_val)
			crews[row["work"]] = c
			var st: Array = c.get("stands", [])
			var near := INF
			for i in st.size():
				for j in i:
					near = minf(near, (st[i] as Vector2).distance_to(st[j]))
			if (c["who"] as Dictionary).size() < 3 or (c["who"] as Dictionary).size() > 5 or near < 0.9 or st.size() < 5 or not WorksCrew._free(tw.rec, c["at"], 0.9):
				set_down.append([name_, row["work"], (c["who"] as Dictionary).size(), st.size(), near])
			if str(c) != str(WorksCrew.of(tw.rec, tw.cast, tw.ctx, row, dz.bridges, sc.seed_val)):
				set_down.append([name_, row["work"], "not the same twice"])
			var all: Array = (c["who"] as Dictionary).keys()
			all.sort()
			sc.set_to_work(tw.idx, c)
			for season in 4:                                  # (a harvest morning has them in the fields at seven)
				give(tw, {"season": season})
				var nine := at(tw, 9.0)
				if nine != all:
					gone.append([name_, row["work"], "at nine", season, nine.size(), all.size()])
			sc.set_to_work(tw.idx, {})
			give(tw)
			print("NOTE %s, %s: %d people, the heap %.0f m from the middle, %.0f m from the road's mouth" % [name_, row["work"], (c["who"] as Dictionary).size(), (c["at"] as Vector2).distance_to(tw.rec["pos"]), (c["at"] as Vector2).distance_to(tw.rec.get("arrival", tw.rec["pos"]))])
		var crew: Dictionary = crews[TownYear.WORK_KINDS[1 + n % 5]]
		var who: Array = (crew["who"] as Dictionary).keys()
		who.sort()
		sc.set_to_work(tw.idx, crew)
		var ten := at(tw, 10.0)
		var held := ten.filter(func(k2: String) -> bool:
			var a := sc.agent(k2)
			return a.pos2.distance_to(crew["at"]) < 2.2 and String((a.spots[a.entry] as Dictionary)["tool"]) != "").size()
		var three := at(tw, 15.0)
		var noon := at(tw, 12.75)
		var eve := at(tw, 18.5)
		give(tw, {"lot": 77})
		var morrow := at(tw, 10.0)
		if ten != who or held != who.size() or three != who or not noon.is_empty() or not eve.is_empty() or morrow != who:
			gone.append([name_, crew["work"], who.size(), ten.size(), held, three.size(), noon.size(), eve.size(), morrow.size()])
		# ---- a matter, and a word given
		var one := String(who[0])
		var sid := int(tw.rec["settlement_id"])
		if sid != 0:
			var hid := String((tw.rec["buildings"] as Array)[0]["id"])
			sc.call_out(sid, {one: [[9, 11, "queue", hid]]})
			sc.ask_out(sid, {String(who[1]): [[14, 16, "queue", hid]]})
			give(tw)
			var a10 := at(tw, 10.0)
			var a15 := at(tw, 15.0)
			sc.call_out(sid, {})
			sc.ask_out(sid, {})
			if a10.has(one) or not a10.has(who[1]) or not a15.has(one) or a15.has(who[1]) or at(tw, 10.0) != who:
				called.append([name_, a10, a15])
		# ---- one is at a market, one on the road to the next place: others of the place have theirs
		give(tw, {"absent": {one: true}, "walkers": {String(who[1]): {}}})
		var others := at(tw, 10.0)
		give(tw)
		if others.size() != who.size() or others.has(one) or others.has(who[1]) or who.slice(2).any(func(k3: String) -> bool: return not others.has(k3)) or at(tw, 10.0) != who:
			called.append([name_, "away", who, others])
		# ---- what stops it
		for st2: Dictionary in [{"feast": true}, {"rest": true}, {"crises": ["siege"]}, {"crises": ["plague"]}, {"curfew_from": 9, "curfew_until": 17}]:
			give(tw, st2)
			if not at(tw, 10.0).is_empty() or not at(tw, 15.0).is_empty():
				off.append([name_, st2])
		give(tw, {"curfew_from": 21, "curfew_until": 6})
		if at(tw, 10.0) != who:
			off.append([name_, "a curfew by night sent them home by day"])
		give(tw)
		sc.sky(&"hard", 0.0, true)
		if not at(tw, 10.0).is_empty():
			off.append([name_, "out in a storm"])
		sc.sky(&"", 0.0, true)
		sc.set_to_work(tw.idx, {})
		if plans(tw) != before or not at(tw, 10.0).is_empty() or tw.day.has("site"):
			after.append(name_)
		sc._sleep(tw)
	u.check(n >= 2 and set_down.is_empty(), "TW1 a heap, stands and tools for every work in %d places of %s" % [n, where], set_down)
	u.check(gone.is_empty(), "TW2 at it in its hours, the same people every day, " + where, gone)
	u.check(called.is_empty(), "TW3 a matter and a given word go before it, " + where, called)
	u.check(off.is_empty(), "TW4 not on a feast, at rest, in a siege, a plague, a curfew or a storm, " + where, off)
	u.check(after.is_empty() and planted.is_empty(), "TW5 over, and their days are as they were; PLANTED: no works, nobody called, " + where, [after, planted])
	sc.free()
	w.free()


# ------------------------------------------------------------------ a journey

func works() -> TownWorks:
	return (ValleyLife.of(v).provider("townlife") as TownLife).handlers[TownWorks.PART]


func town(sid: int) -> SettlementCrowd.Town:
	return TownWorks._town(v, "s%d" % sid)


func purse() -> int:
	return v.session.surfaces.coin_of(v.local_slot)


func hour_to(h: float) -> void:
	for _i in 60:
		var d := fposmod(h - TownLife.hour_of(v), 24.0)
		if d < 0.02 or d > 23.9:
			break
		ValleyOrientation.pass_minutes(v, mini(60, maxi(1, roundi(d * 60.0))))
		await D.frames(3)
	await D.frames(90)


## The newest work that began today or yesterday in a place of the near country with a day of its own.
func fresh() -> Dictionary:
	var today := TownLife.today(v)
	var rows := works()._works(v.session.chronicle)
	for rec: Dictionary in v.world.region.design.settlement_recs:
		var w := TownWorks.running(rows, int(rec["settlement_id"]), today)
		if not w.is_empty() and int(w["day"]) >= today - 1 and (CityDay.has_day(rec) or VillageDay.has_day(rec)):
			return {"rec": rec, "w": w}
	return {}


func wait_live(sid: int) -> bool:
	for _i in 18000:
		await physics_frame
		if town(sid) != null and town(sid).live and not town(sid).ctx.is_empty() and not v.world.is_held(v.player_actor):
			return true
	return false


func keys_at(tw: SettlementCrowd.Town) -> Array:
	var out := TownWorks.at_it(tw).map(func(a: SettlementCrowd.Agent) -> String: return a.key)
	out.sort()
	return out


## Those of the crew whom no matter and no given word has elsewhere at this hour: TW3 has it that both go first, and a journey may have a matter
## in the place (this one has: one of the five is looked for elsewhere all day), so the heap is owed these, by name, and not the whole crew.
## Asked is whom the day has sent there, not whom the crew was drawn from: with the villages of batch 11 one of the five had gone to the next
## village for the day, was waited for till past noon, and stood in nobody's way but this row's. TW3 has it that another has his place then.
func free_now(tw: SettlementCrowd.Town) -> Array:
	var h := int(TownLife.hour_of(v))
	var sent: Dictionary = tw.day.get("called", {})
	var out := sent.keys().filter(func(k: String) -> bool:
		return (sent[k] as Array).any(func(r: Array) -> bool: return String(r[2]) == WorksCrew.KIND) and not ((tw.called.get(k, []) as Array) + (tw.asked.get(k, []) as Array)).any(func(r: Array) -> bool: return CityDay._in(h, int(r[0]), int(r[1]))))
	out.sort()
	return out


## Frames until the whole crew stands there, two minutes at most. The new day is laid out by a worker: when it is through only after the jump of the
## clock, nobody is set down at the heap, they walk there from where they were (seen: a hundred metres, 85 s; twenty seconds were too few).
## None is waited for but whom the day has there now: it may be laid once more after a load, when it is known who is on the road.
func gather(sid: int) -> Array:
	for _i in 7200:
		await physics_frame
		if town(sid) != null and town(sid).day.has("site") and keys_at(town(sid)) == free_now(town(sid)):
			break
	return keys_at(town(sid))


func to_heap(tw: SettlementCrowd.Town) -> void:
	var at2: Vector2 = tw.working["at"]
	var by := at2 - (tw.working["face"] as Vector2) * 1.3
	LJ.stand(v, Vector3(by.x, 0, by.y), Vector3(at2.x, 0, at2.y))
	await D.frames(20)
	LJ.face(v, Vector3(at2.x, 0, at2.y))
	await D.frames(10)


## Title, New Journey, a world of so many years: a crown has to have more than it needs before it pays for anything (in the first ten years
## of most worlds none does), so the journey begins in an older one.
func _begin(preset: String, seed_val: int, years: int) -> Dictionary:
	launcher = FD.make_launcher(self, OS.get_user_data_dir().path_join("town_works_tmp"), "town_works")
	await D.frames(3)
	var menu: Variant = (launcher as RealmLauncher).menu_node
	menu.select_preset(preset)
	menu.set_world_seed(seed_val)
	if not bool(menu.start_watch_world(years).get("ok", false)):
		return {"ok": false, "error": "no world of %d years" % years}
	var roster: Array = menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
	var gen: Dictionary = menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, int(roster[0]["id"]), 0)
	menu.spawn_picker.select_background(0, String(gen["backgrounds"][0]["id"]))
	var cfg: Dictionary = menu.launch_new_world()
	await D.frames(4)
	v = (launcher as RealmLauncher).active_world as LivingValley
	return {"ok": bool(cfg.get("ok", false)) and v != null and v.session != null, "error": str(cfg.get("error", ""))}


func _journey() -> void:
	D = TD.new(self, "town_works")
	var j := await _begin("shattered_provinces", 1, 50)
	D.v = v
	if not bool(j.get("ok", false)) or v == null or v.world.region == null:
		u.check(false, "TW6 New Journey lays the country", str(j.get("error", "")))
		return
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await D.frames(20)
	LJ.dry_sky(v)
	await hour_to(9.0)
	var f := fresh()
	var days := 0
	while f.is_empty() and days < 400:
		ValleyOrientation.pass_minutes(v, 1440)
		await D.frames(2)
		days += 1
		f = fresh()
	if f.is_empty():
		u.check(false, "TW6 the Chronicle gives a place of the near country a work within %d days" % days, works()._works(v.session.chronicle).size())
		return
	var rec: Dictionary = f["rec"]
	var sid := int(rec["settlement_id"])
	var c: Vector2 = rec["pos"]
	print("NOTE after %d days: %s at %s, %s, from day %d to %d; today %d" % [days, f["w"]["work"], rec["name"], rec.get("tier", "?"), f["w"]["day"], f["w"]["last"], TownLife.today(v)])
	LJ.stand(v, Vector3(c.x, 0, c.y))
	var live := await wait_live(sid)
	LJ.dry_sky(v)
	for _d in 4:                                         # a feast or a day of rest is let go by
		await hour_to(8.5)                               # early: whoever has the whole village to cross is there long before noon
		works().look(v)
		if town(sid).day.has("site"):                    # ("called" is not enough: a matter calls people on a feast, too)
			break
		print("NOTE nobody is sent on day %d: %s" % [TownLife.today(v), str(town(sid).day).left(300)])
		ValleyOrientation.pass_minutes(v, 1440)
		await D.frames(60)
	LJ.dry_sky(v)
	var tw := town(sid)
	var all := (tw.working.get("who", {}) as Dictionary).size()
	var there := await gather(sid)
	var want := free_now(tw)
	var by_matter := (tw.working.get("who", {}) as Dictionary).keys().filter(func(k: String) -> bool: return tw.called.has(k) or tw.asked.has(k)).size()
	var elsewhere := SettlementTalk.crowd_of(v).towns.filter(func(t: SettlementCrowd.Town) -> bool:
		return not t.working.is_empty() and TownWorks.running(works()._works(v.session.chronicle), int(t.rec["settlement_id"]), TownLife.today(v)).is_empty())
	u.check(live and all >= 3 and all <= 5 and want.size() >= 3 and want.size() >= all - by_matter and there == want and elsewhere.is_empty(), "TW6 %d of %s stand at the %s" % [there.size(), rec["name"], f["w"]["work"]],
		[there, want, all, TownLife.hour_of(v), SettlementTalk.crowd_of(v).sky_asks, tw.sick.keys(), str(tw.day.get("called", {})).left(300)])
	if there.is_empty():
		return
	# ---- the hour
	await to_heap(tw)
	var prompt := v.interact_prompt()
	var p0 := purse()
	var m0 := TownLife.now_min(v)
	await D.press(&"interact")
	await D.frames(6)
	var ids := Array(D.card_ids())
	await D.click(TownWorks.PART + ":hour")
	await D.frames(6)
	var p1 := purse()
	var passed := TownLife.now_min(v) - m0
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	print("NOTE card: %s" % str(tl.last_card.get("body", "")))
	var mind: Dictionary = TownMemory.of(v.session).town(TownLife._slot(v), sid)
	var minded := there.filter(func(k: String) -> bool: return (mind.get(SettlementTalk.crowd_of(v).agent(k).name, {}) as Dictionary).has("worked"))
	var coin := int(TownWorks._hand()["coin"])
	var odd := {}
	for a: Dictionary in ((ThemeData.table("towns/kinds/general_shop.json") as Dictionary).get("acts", []) as Array):
		if String(a["id"]) == "odd_job":
			for e: Dictionary in a["effects"]:
				odd.merge(e)
	await D.click("leave")
	u.check(prompt == String(TownWorks._hand()["prompt"]) and ids.has(TownWorks.PART + ":hour") and p1 - p0 == coin and coin == int(odd.get("coin", 0)) and absf(passed - 60.0) < 8.0 and minded.size() == there.size()
		and not mind.has(TownMemory.ALL) and TownWorks.done_today(v) == 1, "TW7 by the key: an hour, its coin once, and they mind it", [prompt, ids, p1 - p0, odd, passed, minded.size(), mind.keys(), TownWorks.done_today(v)])
	# ---- F5, F9
	await D.press(&"quick_save")
	await D.frames(120)
	await hour_to(20.0)
	var evening := keys_at(town(sid))
	await D.press(&"quick_load")
	await D.frames(5)
	for _i in 18000:
		await physics_frame
		var w: Variant = launcher.get(&"active_world")
		if not (w is LivingValley) or (w as LivingValley).world == null or (w as LivingValley).world.region == null:
			continue
		v = w
		D.v = v
		if town(sid) != null and town(sid).live and not town(sid).ctx.is_empty() and not v.world.is_held(v.player_actor) and TownLife.hour_of(v) < 19.0:
			break
	LJ.dry_sky(v)
	await D.frames(120)
	var back := await gather(sid)
	u.check(evening.is_empty() and back == there and TownWorks.done_today(v) == 1 and purse() == p1, "TW8 F5 and F9: the same people at it, and what he has done today stands", [evening, back, TownWorks.done_today(v), purse() - p1, TownLife.hour_of(v)])
	# ---- three hours a day
	await hour_to(13.6)
	var again := await gather(sid)
	var want2 := free_now(town(sid))
	await to_heap(town(sid))
	var p2 := purse()
	await D.press(&"interact")
	await D.frames(6)
	for _k in 4:
		await D.click(TownWorks.PART + ":hour")
		await D.frames(6)
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	var last_ids := Array(D.card_ids())
	print("NOTE card: %s" % str(tl.last_card.get("body", "")))
	await D.click("leave")
	u.check(want2.size() >= 3 and again == want2 and purse() - p2 == 2 * coin and TownWorks.done_today(v) == 3 and not last_ids.has(TownWorks.PART + ":hour"), "TW7b after noon the same people, and three hours are enough for a day",
		[again, want2, purse() - p2, TownWorks.done_today(v), last_ids])
	# ---- it is over
	await hour_to(10.0)                                  # the hour first: asked for after the days, it was ten o'clock of the day after next
	while TownLife.today(v) <= int(f["w"]["last"]):
		ValleyOrientation.pass_minutes(v, 1440)
		await D.frames(4)
	LJ.dry_sky(v)
	await D.frames(300)
	var w9 := TownWorks.running(works()._works(v.session.chronicle), sid, TownLife.today(v))
	await to_heap_of(f, rec)
	u.check((not w9.is_empty()) or (keys_at(town(sid)).is_empty() and town(sid).working.is_empty() and not v.interact_prompt() == String(TownWorks._hand()["prompt"])), "TW9 the day after its last nobody is there",
		[TownLife.today(v), f["w"]["last"], keys_at(town(sid)), "a new work has begun" if not w9.is_empty() else ""])


## Before the place where the heap was.
func to_heap_of(f: Dictionary, rec: Dictionary) -> void:
	var p := WorksCrew.place(rec, String(f["w"]["work"]), int(String(f["w"]["id"])), v.world.region.design.bridges)
	var at2: Vector2 = p["at"]
	LJ.stand(v, Vector3(at2.x + 1.2, 0, at2.y), Vector3(at2.x, 0, at2.y))
	await D.frames(30)
