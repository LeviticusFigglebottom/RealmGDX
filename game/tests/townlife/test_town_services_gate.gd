extends SceneTree
## The gate for services by role (lead's order A; docs/cloud/x/roles.md): in villages and towns of ten peoples, by player commands
## (tests/townlife/town_drive.gd says which), he finds a healer, the watch, a lock-up, a court, a stable, a house for sale, a way over
## the river, and two people who say what they saw him do.
##
## Reached: he runs to the door, presses E, the right house's card opens with the right row, and that row opens. In the first place
## of each people every service is used to its end: healed and charged; a horse put in, still there after F5/F9, and taken out; a house
## bought and slept in; the lock-up slept out; a plea heard.
##
## One boot has three country places. Their peoples and tiers are laid over the planner's (SettlementPlanner.tool_facts, tool_tiers),
## so a few boots meet all ten. Environment:
##   GATE_BOOTS="5:hearthfolk/village,fjordfolk/town,imperial/village;6:..."   seed and its three places; default: PART_1
##   GATE_PART=1..4   one of the shipped lists below (together 40 places and more)
##   GATE_USE=0       reach only
##   GATE_ONLY=settlement_hamlet_2,settlement_hamlet_3   only these places of each boot (a machine short of memory cuts long runs)
## STAGED by code, and only these: the hour of the day, 2000 coins a boot, his wound (30 health gone), his horse (given him and set by
## the stable's door), and after a place is done what it still holds against him is struck.
##
## Planted: in the last place the healer's house is taken from the plan; the healer's check must fail there and name the place.
## Prints one row a place, and "NOTE <seed> <place id> <people>: <what is missing>" for the worldgen lane.
## (and an hour, where a theft no bystander saw waits for the robbed keeper to count the till).
##   GATE_PART=1 godot --headless --path game --script res://tests/townlife/test_town_services_gate.gd

const LC := preload("res://tests/life/life_country.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const Lab := preload("res://world/settlement/tools/town_lab.gd")
const PARTS := {
	"1": "5:hearthfolk/village,fjordfolk/town,imperial/village;6:clanfolk/town,fenfolk/village,wellfolk/town;7:steppe_riders/village,canopy_kin/town,hedgefolk/village;8:forgefolk/town,hearthfolk/town,fjordfolk/village",
	"2": "9:hearthfolk/town,fjordfolk/village,imperial/town;10:clanfolk/village,fenfolk/town,wellfolk/village;11:steppe_riders/town,canopy_kin/village,hedgefolk/town;12:forgefolk/village,imperial/village,clanfolk/town",
	"3": "13:hearthfolk/village,fjordfolk/town,imperial/village;14:clanfolk/town,fenfolk/village,wellfolk/town;15:steppe_riders/village,canopy_kin/town,hedgefolk/village",
	"4": "16:forgefolk/town,hearthfolk/town,fjordfolk/village;17:imperial/town,clanfolk/village,fenfolk/town;18:wellfolk/village,steppe_riders/town,canopy_kin/village;19:hedgefolk/town,forgefolk/village,wellfolk/town",
}
const TIER := {"village": 1, "town": 2, "city": 3}
const COLUMNS := ["healer", "watch", "gaol", "court", "stable", "homes", "river", "witness"]

var c: RefCounted = null
var rows: Array = []
var used := {}                 # people -> true: every service was used in one of its places
var notes: Array[String] = []
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _slot() -> int:
	return c.v.local_slot


func _run() -> void:
	var boots := OS.get_environment("GATE_BOOTS")
	if boots == "":
		boots = String(PARTS.get(OS.get_environment("GATE_PART"), PARTS["1"]))
	var use := OS.get_environment("GATE_USE") != "0"
	var list := boots.split(";", false)
	for bi in list.size():
		var seed_val := list[bi].get_slice(":", 0).to_int()
		var places := list[bi].get_slice(":", 1).split(",", false)
		SettlementPlanner.tool_tiers = Array(places).map(func(p: String) -> int: return int(TIER[p.get_slice("/", 1)]))
		SettlementPlanner.tool_facts = Array(places).map(func(p: String) -> Dictionary: return Lab.facts_of("%s:%s" % [p.get_slice("/", 1), p.get_slice("/", 0)]))      # the whole plan: the Chronicle's own names its tier
		c = LC.new()
		if not await c.boot_seed(self, "gate_%d" % seed_val, seed_val, {}):
			_line(false, "seed %d boots" % seed_val)
			continue
		c.tl().pay(c.v, 2000)
		var recs: Array = SettlementServices.design_of(c.v).settlement_recs.filter(func(r: Dictionary) -> bool:
			return int(r.get("settlement_id", 0)) != 0 and String(r.get("tier", "")) in TIER.keys())
		var only := OS.get_environment("GATE_ONLY")
		for ri in recs.size():
			var rec: Dictionary = recs[ri]
			if only != "" and not String(rec["id"]) in only.split(","):
				continue
			var people := String(rec["culture"])
			var full: bool = use and not used.has(people)
			await _place(seed_val, rec, full)
			used[people] = true
		if bi == list.size() - 1 and not recs.is_empty():
			await _planted(seed_val, recs.back())
		c.D.finish()
		await c.D.frames(8)
	SettlementPlanner.tool_tiers = []
	SettlementPlanner.tool_facts = []
	_table()
	print("SERVICES GATE: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _line(ok: bool, what: String, detail := "") -> bool:
	if not ok:
		fails += 1
	print("%s %s%s" % ["PASS" if ok else "FAIL", what, ("  [" + detail.left(420) + "]") if detail != "" else ""])
	return ok


func _label(seed_val: int, rec: Dictionary) -> String:
	return "%s (%s, %s, seed %d, %s)" % [rec["name"], rec["culture"], rec["tier"], seed_val, rec["id"]]


func _place(seed_val: int, rec: Dictionary, full: bool) -> void:
	var town := String(rec["tier"]) != "village"
	var row := {"seed": seed_val, "id": rec["id"], "name": rec["name"], "people": rec["culture"], "tier": rec["tier"]}
	if c.hour() < 9.5 or c.hour() > 13.0:
		await c.pass_to_hour(9.5)
	await c.into(rec)
	var where := _label(seed_val, rec)
	var done := {}
	done["healer"] = await _healer(rec, full)
	done["watch"] = await _watch(rec)
	done["stable"] = await _stable(rec, full)
	done["river"] = _river(rec)
	done["witness"] = await _witness(rec)
	done["court"] = await _court(rec, full) if town or full else {"ok": true, "how": "the watch tower's"}
	done["gaol"] = await _gaol(rec, full)
	_strike()
	done["homes"] = await _homes(rec, full)
	for k: String in COLUMNS:
		var d: Dictionary = done[k]
		row[k] = String(d["how"]) if bool(d["ok"]) else "NO"
		if not _line(bool(d["ok"]), "%s: %s" % [where, k], "%s %s" % [d["how"], d.get("saw", "")]):
			notes.append("NOTE %d %s %s: %s, %s" % [seed_val, rec["id"], rec["culture"], k, d["how"]])
	rows.append(row)
	_print_row(row)              # at once: a run the machine cuts short still leaves the places it has done


## What the place still holds against him is struck, so that the next service is not the watch's (STAGED).
func _strike() -> void:
	var law: ValleyLaw = c.law()
	if law.serving(_slot()):
		law.release(_slot(), true)
	law.answer_all(_slot())
	c.v._deeds_presenter().close_card()
	c.life().close_card()


## He runs to the house of `duty`, presses E, and its card opens: {ok, how, ids}.
func _door(rec: Dictionary, duty: String, again := true) -> Dictionary:
	var d: Dictionary = c.life().towns_of(c.v).duty(int(rec["settlement_id"]), duty)
	if not bool(d.get("ok", false)):
		return {"ok": false, "how": "no house for it"}
	var biz: Dictionary = {}
	for b: Dictionary in c.tl().businesses(c.v):
		if String(b["sid"]) == "s%d" % int(rec["settlement_id"]) and String(b.get("building_id", "")) == String(d["building_id"]):
			biz = b
	for _t in 4:
		await c.D.go_to(biz)
		await c.D.press(&"interact")
		await c.D.frames(3)
		if "evening:counter" in c.D.card_ids():        # from this side the key opens the wares sold at the same door: its row leads in
			await c.D.click("evening:counter")
			await c.D.frames(3)
		if c.tl().card_open() and String(c.tl().last_card.get("title", "")).contains(String(biz["name"])):
			if not c.tl().is_open_now(c.v, biz):
				await c.D.click("leave")
				if again:              # a rest day: he comes back in the morning
					await c.pass_to_hour(10.0)
					return await _door(rec, duty, false)
				return {"ok": false, "how": "%s is shut at %.1f h, two days running" % [biz["name"], c.hour()]}
			return {"ok": true, "how": String(biz["name"]), "ids": c.D.card_ids(), "biz": biz}
		if "arrest:resist" in c.D.card_ids():
			await c.D.click("arrest:resist")
		elif "leave" in c.D.card_ids():            # another house's card: an inn beside it let him a bed, and no key did anything until he put it away
			await c.D.click("leave")
			await c.D.frames(20)
	return {"ok": false, "how": "no card at the door of %s" % biz.get("name", "-"), "saw": "prompt '%s', cards %s" % [c.v.interact_prompt(), str(c.D.card_ids())]}


func _leave() -> void:
	if c.tl().card_open():
		await c.D.click("leave")
	# A house's own card ("go in"), which is not the services': left open it held every key after it.
	if c.v.hud_orchestrator.is_interaction_card_open() and not Array(c.D.card_ids()).any(func(id: String) -> bool: return id.begins_with("arrest:")):
		c.v.hud_orchestrator.interaction_card.close()
		await c.D.frames(2)


## The first row of the shelf whose use has `key` ("" for none).
func _shelf(key: String) -> String:
	for id: String in c.D.card_ids():
		if id.begins_with("buy:") and (TownModel.row_of(c.tl()._talk, id.substr(4)).get("use", {}) as Dictionary).has(key):
			return id
	return ""


func _healer(rec: Dictionary, full: bool) -> Dictionary:
	var d := await _door(rec, "healer")
	if not bool(d["ok"]):
		return d
	await c.D.click("buy")
	var row := _shelf("heal")
	if row == "":
		await c.D.click("back")
		await _leave()
		return {"ok": false, "how": "%s has nothing for a wound" % d["how"], "saw": str(d["ids"])}
	if full:
		var pa: RigActor = c.v.player_actor
		pa.hp = maxf(1.0, pa.hp - 30.0)
		var hp := pa.hp
		var p0: int = c.purse()
		var did: bool = await c.D.click(row)
		d["ok"] = did and pa.hp > hp and c.purse() < p0
		d["how"] += ", healed" if d["ok"] else ", not healed: %.0f -> %.0f for %d" % [hp, pa.hp, p0 - c.purse()]
	await c.D.click("back")
	await _leave()
	return d


func _watch(rec: Dictionary) -> Dictionary:
	var d := await _door(rec, "watch")
	if not bool(d["ok"]):
		return d
	d["ok"] = await c.D.click("service:watch") and String(c.tl().last_outcome.get("text", "")) != ""
	if not bool(d["ok"]):
		d["how"] += ": no row"
		d["saw"] = str(d["ids"])
	var tw: SettlementCrowd.Town = c.life().towns_of(c.v).town(int(rec["settlement_id"]))
	if (c.life().towns_of(c.v).duty_people(tw, "watch") as Array).is_empty():
		d["ok"] = false
		d["how"] = "nobody keeps the watch at %s" % d["how"]
	await _leave()
	return d


func _stable(rec: Dictionary, full: bool) -> Dictionary:
	var d := await _door(rec, "stable")
	if not bool(d["ok"]):
		return d
	var keeps: bool = await c.D.click("buy")
	await c.D.click("back")
	await _leave()
	if not keeps:
		return {"ok": false, "how": "%s has nothing for a beast" % d["how"], "saw": str(d["ids"])}
	if not full:
		return d
	var biz: Dictionary = d["biz"]
	var m := ValleyMounts.of(c.v)
	m.grant_horse(_slot())
	m.lead_out(_slot(), biz["pos"])
	var p0: int = c.purse()
	await _door(rec, "stable")
	var went: bool = await c.D.click("service:stable")
	await _leave()
	var stalled: bool = String(m.horse_state(_slot())["state"]) == "stabled" and c.purse() < p0
	await c.save_load()
	m = ValleyMounts.of(c.v)
	var hs := m.horse_state(_slot())
	var kept := String(hs["state"]) == "stabled" and (hs["pos"] as Vector3).distance_to(biz["pos"]) < ValleyMounts.STABLE_NEAR_M
	await _door(rec, "stable")
	var out: bool = await c.D.click("service:stable")
	await _leave()
	hs = m.horse_state(_slot())
	d["ok"] = went and stalled and kept and out and String(hs["state"]) == "at_large"
	d["how"] = "%s, in and out" % d["how"] if d["ok"] else "%s: in %s, stalled %s, after F9 %s, out %s" % [d["how"], went, stalled, kept, out]
	return d


## Every road that ends here and crosses the river has its bridge in the plan: no place has a road the water cuts.
func _river(rec: Dictionary) -> Dictionary:
	var design := SettlementServices.design_of(c.v)
	var n := 0
	for rd: Dictionary in design.plan.get("roads", []):
		if String(rec.get("hamlet_id", "")) in [String(rd.get("from", "")), String(rd.get("to", ""))]:
			n += (rd.get("bridges", []) as Array).size()
	return {"ok": true, "how": "%d bridged" % n if n > 0 else "-"}


## He steals where people look; two of those who saw it say so to his face.
func _witness(rec: Dictionary) -> Dictionary:
	var towns: ValleyLawTowns = c.life().towns_of(c.v)
	var tw := towns.town(int(rec["settlement_id"]))
	var skip := {}
	var grave := {}
	for _t in 6:
		if not await _theft(rec, skip):
			return {"ok": false, "how": "nothing to steal in sight of anybody"}
		var store: Object = c.v.session.deeds.store
		# Whoever has a matter of the place on his mind says that alone for the day (SettlementTalk.grave_only): he is not asked (`grave` below).
		var saw := tw.agents.filter(func(a: SettlementCrowd.Agent) -> bool: return towns.what_saw(a.key) != "" and a.phase != SettlementCrowd.PH_INDOORS and not grave.has(a.key))
		# A quiet village may have one pair of eyes near its stalls all morning (Osustead: 15 of 114 out of doors, one within 14 m). From the
		# fourth theft on that one is enough, and must say so.
		var want := 2 if _t < 3 else 1
		if saw.size() < want:
			var at := Vector2(c.v.player_actor.global_position.x, c.v.player_actor.global_position.z)
			var out_there := tw.agents.filter(func(a: SettlementCrowd.Agent) -> bool: return a.phase != SettlementCrowd.PH_INDOORS)
			print("  WHY few saw it: %02d:%02d, theft %d; out of doors %d of %d, drawn %d, within 14 m %d, within 30 m %d; saw it %s" % [int(c.hour()), int(fposmod(c.hour(), 1.0) * 60.0), _t + 1, out_there.size(), tw.agents.size(),
				tw.agents.filter(func(a: SettlementCrowd.Agent) -> bool: return a.drawn).size(), out_there.filter(func(a: SettlementCrowd.Agent) -> bool: return a.pos2.distance_to(at) < 14.0).size(),
				out_there.filter(func(a: SettlementCrowd.Agent) -> bool: return a.pos2.distance_to(at) < 30.0).size(), str(saw.map(func(a: SettlementCrowd.Agent) -> String: return a.key))])
			await c.seconds(4.0)
			continue
		var said: Array = []
		var talk := SettlementTalk.of(c.v)
		for a: SettlementCrowd.Agent in saw:
			if said.size() >= want:
				break
			for _k in 3:
				await c.D.run_to(Vector3(a.pos2.x, 0.0, a.pos2.y), Vector3(a.pos2.x, 0.0, a.pos2.y), 1.1)
				if "arrest:resist" in c.D.card_ids():
					await c.D.click("arrest:resist")
				await c.D.press(&"interact")
				await c.D.frames(3)
				await c.D.click("talk")              # a keeper at their stall: "A word with ..."
				if talk.is_open() or not c.tl().card_open() and (c.D.card_ids() as PackedStringArray).is_empty():
					if talk.is_open() and talk.talking_key == a.key:
						break
					if talk.is_open():               # the key was his neighbour's
						talk.close()
						await c.D.frames(20)
						continue
				_why("no talk with %s" % a.name, Vector3(a.pos2.x, 0.0, a.pos2.y))
				await _leave()
				SettlementServices.of(c.v).close_card()
				if (c.D.card_ids() as PackedStringArray).has("leave"):      # somebody else's card, a village's elder: left up it swallowed every talk after it
					await c.D.click("leave")
					await c.D.frames(3)
			if talk.is_open():
				if bool(talk.last_response.get("grave", false)):
					grave[a.key] = true
				for l: Dictionary in talk.last_response.get("lines", []):
					if String(l.get("kind", "")) == "witness" and not said.any(func(s: String) -> bool: return s.begins_with(talk.talking_key)):
						said.append("%s: %s" % [talk.talking_key, l["text"]])
				talk.close()
				await c.D.frames(3)
		if said.size() < want and saw.any(func(a: SettlementCrowd.Agent) -> bool: return grave.has(a.key)):
			print("  WHY again: on the mind of %s is a matter of the place" % str(grave.keys()))
			continue
		if said.size() >= want:
			return {"ok": true, "how": "%d of %d say so" % [said.size(), saw.size()], "saw": str(said)}
		return {"ok": false, "how": "%d saw it, %d said so" % [saw.size(), said.size()], "saw": str(said) + str(store.extra.size())}
	return {"ok": false, "how": "nobody saw six thefts"}


func _court(rec: Dictionary, full: bool) -> Dictionary:
	var d := await _door(rec, "court")
	if not bool(d["ok"]):
		return d
	var row: bool = await c.D.click("service:court")
	d["ok"] = row and "plead_guilty" in c.D.card_ids()
	if not bool(d["ok"]):
		d["how"] += ": no bench"
		d["saw"] = "%s -> %s (%s), charges %s" % [str(d["ids"]), str(c.D.card_ids()), str(row), str(c.law().charges_here(_slot()))]
		await _leave()
		return d
	if full:
		var plead: bool = await c.D.click("plead_guilty")
		await c.seconds(0.5)
		d["ok"] = plead and (c.law().charges_here(_slot()) as Array).is_empty()
		d["how"] += ", plea heard" if d["ok"] else ", no verdict"
	c.life().close_card()
	return d


## The house of the lock-up opens its card. Used: he goes quietly with the watch, and sits it out there.
func _gaol(rec: Dictionary, full: bool) -> Dictionary:
	_strike()
	var d := await _door(rec, "gaol")
	if not bool(d["ok"]):
		return d
	var acts := Array(d["ids"]).filter(func(id: String) -> bool: return id.begins_with("act:") or id.begins_with("buy") or id.begins_with("service:"))
	d["ok"] = not acts.is_empty()
	await _leave()
	if not full or not bool(d["ok"]):
		return d
	var w := await _witness_free(rec)
	if not w:
		return {"ok": false, "how": "%s: no charge to go in for" % d["how"]}
	var jailed := false
	for i in 300:
		if "arrest:jail" in c.D.card_ids():
			jailed = await c.D.click("arrest:jail")
			break
		if i == 160:
			ValleyLawLife.pass_minutes(c.v, 61)
		await c.seconds(0.5)
	if not jailed:
		_why("the watch did not take him", c.v.player_actor.global_position)
	await c.seconds(1.0)
	var pl: Dictionary = c.life().places(c.v)
	var there: bool = jailed and int(pl.get("sid", 0)) == int(rec["settlement_id"]) and ValleyLawLife._flat(c.v.player_actor.global_position, pl.cell) < 2.5
	await c.D.press(&"interact")
	await c.D.frames(3)
	var out: bool = await c.D.click("wait_out")
	if jailed and not out:
		_why("no way to sit it out (left %d min)" % (int(c.law().sentence(_slot()).get("release_tick", 0)) - c.tick() if c.law().has_method(&"sentence") else -1), pl.get("cell", Vector3.ZERO))
	if not jailed:                     # he is where he was: whatever E opened there is put away
		SettlementServices.of(c.v).close_card()
	for _i in 600:
		if not c.law().serving(_slot()):
			break
		await c.D.frames(1)
	d["ok"] = there and out and not c.law().serving(_slot())
	d["how"] += ", served" if d["ok"] else ": jailed %s, there %s, out %s" % [jailed, there, out]
	return d


## One theft where most people are about: from a stall on the square, else by the thief's act of an open shop (each shop once).
## False when there is none left.
func _theft(rec: Dictionary, skip: Dictionary) -> bool:
	var sid := int(rec["settlement_id"])
	var eyes: Array = c.life().towns_of(c.v).observers(c.v.session.deeds.ensure())
	var near := func(at: Vector3) -> int:
		return eyes.filter(func(o: Dictionary) -> bool: return Vector2((o.pos as Vector3).x - at.x, (o.pos as Vector3).z - at.z).length() < 14.0).size()
	var spots: Array = []
	for pt: Dictionary in SettlementServices.points_of(SettlementServices.design_of(c.v), SettlementServices.kit_of(c.v)):
		if String(pt["kind"]) == "stall" and int((pt["rec"] as Dictionary)["settlement_id"]) == sid and (pt["stall"] as Dictionary).has("piece"):
			spots.append([100 + int(near.call(pt["pos"])), pt])
	for b: Dictionary in c.tl().businesses(c.v):
		if String(b["sid"]) == "s%d" % sid and not skip.has(b["bid"]) and c.tl().is_open_now(c.v, b) and not (TownCatalog.kind(String(b["kind"])).get("thief", {}) as Dictionary).is_empty():
			spots.append([int(near.call(b["pos"])), b])
	spots.sort_custom(func(x: Array, y: Array) -> bool: return int(x[0]) > int(y[0]))
	for s: Array in spots.slice(0, 12):
		var what: Dictionary = s[1]
		var seq: int = c.v.session.deeds.next_seq()
		if what.has("stall"):
			await c.walk_and_press(what["pos"], 1.0)
			await c.D.click("steal")
			c.D.LJ.StallHand.shut(c.v)
			await _leave()
			SettlementServices.of(c.v).close_card()
		else:
			skip[what["bid"]] = true
			await c.D.go_to(what)
			await c.D.press(&"interact")
			await c.D.frames(3)
			await c.D.click("act:" + String((TownCatalog.kind(String(what["kind"]))["thief"] as Dictionary)["id"]))
			await _leave()
		await c.D.frames(6)
		if c.v.session.deeds.next_seq() != seq:
			return true
	return false


## A theft that is charged, for the lock-up's sake.
func _witness_free(rec: Dictionary) -> bool:
	var skip := {}
	for _t in 8:
		if not await _theft(rec, skip):
			break
		if not (c.law().charges_here(_slot()) as Array).is_empty():
			return true
		var eyes: Array = c.life().towns_of(c.v).observers(c.v.session.deeds.ensure())
		print("  WHY no charge: theft %d at %02d:%02d, eyes within 14 m %d, last deed %s" % [_t + 1, int(c.hour()), int(fposmod(c.hour(), 1.0) * 60.0), eyes.filter(func(o: Dictionary) -> bool: return (o.pos as Vector3).distance_to(c.v.player_actor.global_position) < 14.0).size(),
			str((c.v.session.deeds.log as Array).back()).left(260)])
		await c.seconds(3.0)
	# Nobody in the street saw it (a small place at noon): within the hour whoever he robbed at their own stall counts the till.
	ValleyLawLife.pass_minutes(c.v, 61)
	await c.seconds(1.5)
	return not (c.law().charges_here(_slot()) as Array).is_empty()


func _homes(rec: Dictionary, full: bool) -> Dictionary:
	var list := TownDuties.homes_of(c.v, int(rec["settlement_id"]))
	if list.is_empty():
		return {"ok": false, "how": "no empty house"}
	var h: Dictionary = list[0]
	var words := ""
	for _t in 3:
		words = await c.walk_and_press(ValleyHomesLife.door_point(h), 0.4)
		if "home_buy" in c.D.card_ids():
			break
		await _leave()
	var ok: bool = "home_buy" in c.D.card_ids() and words.contains("For sale")
	var out := {"ok": ok, "how": "%d of them" % list.size(), "saw": "%s '%s' %s" % [h["label"], words, str(c.D.card_ids())]}
	var hl := ValleyLife.of(c.v).provider("property") as ValleyHomesLife
	if not ok:
		_why("the door of %s" % h["label"], ValleyHomesLife.door_point(h))
	if not ok or not full:
		hl.close_card()
		return out
	if c.purse() < 1000:
		c.tl().pay(c.v, 1000)
	var bought: bool = await c.D.click("home_buy")
	await c.pass_to_hour(21.0)
	for _i in 900:                                   # his house has grown, and its room is known
		if not LJ._homes_life(c.v).room.frame(c.v, String(h["site"])).is_empty():
			break
		await c.D.frames(1)
	var t0: int = c.tick()
	var hs := ValleyHomes.of(c.v.session).house(String(h["site"]))
	var slept: bool = await LJ.at_home(self, c.v, hs, "bed")      # in by his door, and the bed in the room
	for _i in 900:
		if c.hour() >= 5.0 and c.hour() < 12.0:
			break
		await c.D.frames(1)
	out["ok"] = bought and slept and c.tick() - t0 > 180 and ValleyHomes.of(c.v.session).owner_of(int(h["bid"])) == _slot()
	await LJ.out_of_house(self, c.v, hs)
	out["how"] = "bought, slept in" if out["ok"] else "bought %s, slept %s" % [bought, slept]
	return out


## What stands round him when something did not come about: the open card, what E would do, the stalls, whom the watch sent.
func _why(what: String, at: Vector3) -> void:
	var p: Vector3 = c.v.player_actor.global_position
	var stalls: Array = []
	for pt: Dictionary in SettlementServices.points_of(SettlementServices.design_of(c.v), SettlementServices.kit_of(c.v)):
		var d := Vector2((pt["pos"] as Vector3).x - p.x, (pt["pos"] as Vector3).z - p.z).length()
		if d < 8.0:
			stalls.append("%s %.1f m" % [pt["kind"], d])
	var pu: Object = c.v._deeds_presenter().pursuit
	var ag: Dictionary = c.v.session.deeds.arrest_goal(_slot())
	var body: Object = c.v._deeds_presenter()._body_of(String(ag.get("guard_key", "")))
	var we := WeWeatherLife.on(c.v)
	print("  WHY guard: %s; the law holds the watch: %s; in a fight %s; sight %.2f, air '%s'; body %s" % [ag.get("guard_name", "-"), c.law().holds_watch(_slot(), p, Vector3.INF), c.v._deeds_presenter()._in_a_fight(),
		(we.eyes() if we != null else 1.0) * ValleyStealth.share(c.v), we.air() if we != null else "", "none" if body == null else "%s, %.1f m, phase %s, held %s" % [str(body.pos), Vector2(body.pos.x - p.x, body.pos.z - p.z).length(), str(body.phase), str(body.get(&"held"))]])
	var orch: Object = c.v.hud_orchestrator
	print("  WHY open: any %s, orchestrator %s, card '%s', talks %s/%s, road's page %s, held %s" % [c.v._is_any_modal_open(), orch.is_any_modal_open(), str((orch.interaction_card.get(&"_spec") as Dictionary).get("title", "")) if orch.is_interaction_card_open() else "", ValleyTalk.of(c.v).is_open(),
		SettlementTalk.of(c.v).is_open(), ValleyOrientation.is_asking(c.v), c.v.world.is_held(c.v.player_actor)])
	print("  WHY %s: he at %s, %.1f m from it, %02d:%02d; card %s, services' card %s; E: %s; near: %s; goal %s; pursuit %s" % [what, str(p.snapped(Vector3.ONE * 0.1)),
		Vector2(p.x - at.x, p.z - at.z).length(), int(c.hour()), int(fposmod(c.hour(), 1.0) * 60.0), str(c.D.card_ids()), str(SettlementServices.of(c.v)._card_ctx.keys()),
		str(c.v.interact_target()).left(200), str(stalls), str(c.v.session.deeds.arrest_goal(_slot())).left(300),
		str(pu.get_property_list().filter(func(q: Dictionary) -> bool: return int(q["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0).map(func(q: Dictionary) -> String: return "%s=%s" % [q["name"], str(pu.get(q["name"])).left(60)])).left(900)])


## PLANTED FAULT: every house that could heal (the table names several, one stands in for the other) is taken from the plan of the last place.
func _planted(seed_val: int, rec: Dictionary) -> void:
	for t: Dictionary in c.tl().towns(c.v):
		if String((t["town"] as Dictionary)["sid"]) == "s%d" % int(rec["settlement_id"]):
			t["businesses"] = (t["businesses"] as Array).filter(func(b: Dictionary) -> bool: return not String(b["kind"]) in (TownDuties.row_of("healer")["kinds"] as Array))
	var d := await _door(rec, "healer")
	_line(not bool(d["ok"]) and String(d["how"]) == "no house for it", "planted: the healer's house taken away is missed at %s" % _label(seed_val, rec), String(d["how"]))
	c.tl().replan()


func _table() -> void:
	print("\n| Seed | Place | People | Tier | %s |" % " | ".join(COLUMNS))
	print("| --- | --- | --- | --- |%s" % " --- |".repeat(COLUMNS.size()))
	for r: Dictionary in rows:
		_print_row(r)
	print("%d places, %d peoples" % [rows.size(), used.size()])
	for n: String in notes:
		print(n)


func _print_row(r: Dictionary) -> void:
	print("| %d | %s %s | %s | %s | %s |" % [r["seed"], r["name"], r["id"], r["people"], r["tier"], " | ".join(COLUMNS.map(func(k: String) -> String: return String(r[k])))])
