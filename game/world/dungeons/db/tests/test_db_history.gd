extends SceneTree
## Cloud DB, spec ledger P24 (docs/cloud/db/LOOT.md "The thing with a true line"): a relic whose line is a killing of this
## world's own generated past.
##   HI1  ten seeds of a world with a past (HISTORY_YEARS): ten things, ten different lines, each found in the event log:
##        killer, victim, year, and the place where the log names one, are searched in the log's raw text by this test,
##        not by the reader that wrote them; the card (ItemCard.story) shows the line under its year
##   HI2  the same seed gives the same thing, name and line
##   HI3  two dungeons of one world never tell the same killing; opened in the other order the world still has one each
##   HI4  a save keeps it: the ledger's slot and the registry through JSON and back
##   HI5  a world whose past holds no killing gives the catalogue's line, claims nothing, and says so; how many of ten
##        default worlds (two years) do is printed
##   HI6  every dungeon has exactly one, whatever its kind and size, within the caps (SiteLootRoller.violations)
##   HI7  what a player does is not the world's past: a killing after the first player joined is not told
##   HI8  the Sunken Vault's find (default game, region off) is made of the same road: VaultJourney.pack_for
##   HP1  planted: a made-up victim is caught by HI1's search; HP2 planted: a year moved by one is caught
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_history.gd

const SEEDS := 10
const HISTORY_YEARS := 20
const DEFAULT_YEARS := 2

var fails := 0
var passes := 0


class Host extends RefCounted:
	var chronicle: Object = null
	var world_seed := 1
	var m9_world: RefCounted = null
	var game_session: Object = null
	var purse: Object = null
	var journey := {}


class M9 extends RefCounted:
	var item_ledger: ItemLedger = null


func _ok(c: bool, what: String) -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what)
	if c:
		passes += 1
	else:
		fails += 1


static func host_for(seed_v: int, years: int) -> Host:
	var gs := GameSession.new()
	gs.theme_id = "fantasy"
	gs.create_world(seed_v, "old_empire", LiveCadence.with_live_knobs({}, {}))
	var h := Host.new()
	h.game_session = gs
	h.chronicle = gs.chronicle
	h.world_seed = seed_v
	if years > 0:
		h.chronicle.call(&"run_years", years)
	var m := M9.new()
	m.item_ledger = ItemLedger.new(CraftingData.new(), seed_v)
	m.item_ledger.current_year = int(h.chronicle.call(&"get_year"))
	m.item_ledger.on_join_slot(0, 1000, 0)
	h.m9_world = m
	return h


## The faults of a thing's line against the raw event log ([] = all of it stands there).
static func untrue(h: Host, it: ItemModel) -> Array[String]:
	var out: Array[String] = []
	var m := SiteLootGrant.meta(it)
	var id := int(RealmRng.from_hex64(String(m.get("event", ""))).get("value", 0))
	var said := it.display_name + " " + SiteHistory.line_of(it)
	for e: Dictionary in h.chronicle.call(&"events_since", 0, 0.0, false):
		if int(e.id) != id:
			continue
		var log_text := String(e.text)
		for c: Dictionary in h.chronicle.call(&"why_events", id):   # the battle he fell in, the town that fell
			log_text += "\n" + String(c.text)
		@warning_ignore("integer_division")
		var year := int(e.tick) / 518400
		if String(m.year) != str(year) or not said.contains("Year %d:" % year):
			out.append("the log says year %d, the thing says %s: %s" % [year, m.year, said])
		for w: String in ["killer", "victim", "place"]:
			var nm := String(m.get(w, ""))
			if nm == "" and w == "place":
				continue
			if nm == "" or not log_text.contains(nm):
				out.append("%s '%s' is not in the log" % [w, nm])
			if w != "place" and not said.to_lower().contains(nm.to_lower()):
				out.append("%s '%s' is not on the card" % [w, nm])
		return out
	out.append("event %s is not in the log" % String(m.get("event", "?")))
	return out


static func made(h: Host, site: String) -> ItemModel:
	var r: Dictionary = SiteHistory.put(h.m9_world.item_ledger, 0, SiteHistory.find_for(h, site), site, "the Old Hold")
	if not bool(r.get("ok", false)):
		print("     not made: " + str(r))
	return h.m9_world.item_ledger.get_item(0, int((r.item_ids as Array)[0])) if bool(r.get("ok", false)) else null


func _initialize() -> void:
	SiteLootGrant.register_ops()
	var lines := {}
	var bad: Array[String] = []
	var same := 0
	var hows := {}
	var first: Host = null
	for s in range(1, SEEDS + 1):
		var h := host_for(s, HISTORY_YEARS)
		var it := made(h, "site_a")
		if it == null:
			bad.append("seed %d: no thing" % s)
			continue
		bad.append_array(untrue(h, it))
		var line := SiteHistory.line_of(it)
		lines[line] = true
		hows[SiteLootGrant.meta(it).get("how", "?")] = int(hows.get(SiteLootGrant.meta(it).get("how", "?"), 0)) + 1
		var card := " | ".join(PackedStringArray(ItemCard.story(it, 0)))
		if not card.contains(line.get_slice(": ", 1)) or card.contains("promot"):
			bad.append("the card does not say it: " + card)
		print("     seed %d: %s / %s" % [s, it.display_name, line])
		var again := made(host_for(s, HISTORY_YEARS), "site_a")
		same += 1 if again != null and again.display_name == it.display_name and SiteHistory.line_of(again) == line and again.base_id == it.base_id else 0
		if first == null and SiteHistory.killings(h.chronicle).size() >= 6:
			first = h
	_ok(lines.size() == SEEDS and bad.is_empty(), "HI1 %d seeds, %d different lines, every name, year and place in the log; %s %s" % [SEEDS, lines.size(), str(hows), str(bad.slice(0, 4))])
	_ok(same == SEEDS, "HI2 the same seed gives the same thing, %d of %d" % [same, SEEDS])

	if first == null:
		quit(1)
		return
	# HI3
	var save := SiteDungeonSave.of(first)
	var told := {}
	var n_kill := SiteHistory.killings(first.chronicle).size()
	for i in mini(n_kill, 8):
		var f := SiteHistory.find_for(first, "s%d" % i)
		if not (f.killing as Dictionary).is_empty():
			told[int(f.killing.event)] = true
		SiteHistory.mark_told(first, f, "s%d" % i)
	_ok(save != null and n_kill >= 4 and told.size() == mini(n_kill, 8), "HI3 %d dungeons of one world tell %d different killings (%d in its past)" % [mini(n_kill, 8), told.size(), n_kill])

	# HI4
	var led: ItemLedger = first.m9_world.item_ledger
	var it0 := led.list_items(0).back() as ItemModel
	var line0 := SiteHistory.line_of(it0)
	var js: Variant = JSON.to_native(JSON.parse_string(JSON.stringify(JSON.from_native(led.to_slot_save_dict(0)))))
	var led2 := ItemLedger.new(CraftingData.new(), 2)
	var lr := led2.from_slot_save_dict(0, js as Dictionary)
	var it1 := led2.get_item(0, it0.item_id)
	var back := SiteDungeonSave.new()
	back.load_shared_dict(JSON.parse_string(JSON.stringify(save.save_shared_dict())) as Dictionary)
	_ok(bool(lr.get("ok", false)) and it1 != null and SiteHistory.line_of(it1) == line0 and it1.display_name == it0.display_name and untrue(first, it1).is_empty()
		and back.loot_world.get("taken", {}) == save.loot_world.get("taken", {}) and not (back.loot_world.taken as Dictionary).is_empty(),
		"HI4 saved and loaded (%s): '%s', %d killings told" % [str(lr).left(200), SiteHistory.line_of(it1), (back.loot_world.get("taken", {}) as Dictionary).size()])

	# HI5
	var plain := 0
	var plain_ok := true
	for s in range(1, SEEDS + 1):
		var h := host_for(s, DEFAULT_YEARS)
		var it := made(h, SiteHistory.VAULT)
		if SiteLootGrant.meta(it).has("event"):
			plain_ok = plain_ok and untrue(h, it).is_empty()
			print("     default world, seed %d: %s / %s" % [s, it.display_name, SiteHistory.line_of(it)])
		else:
			plain += 1
			plain_ok = plain_ok and SiteHistory.killings(h.chronicle).is_empty() and it.display_name == "A Sword That Has Killed" and not it.promoted \
				and it.history.back().details == SiteLootCatalog.get_default().row("history", SiteHistory.PLAIN).past
	_ok(plain_ok, "HI5 %d of %d default worlds (%d years old) hold no killing and give the catalogue's line; the others a true one" % [plain, SEEDS, DEFAULT_YEARS])

	# HI6
	var none: Array[String] = []
	var n := 0
	for kind: String in DelveBotRun.kinds():
		for sd in range(1, 9):
			for tier in [1, 3, 5]:
				var plan := {"site_id": "t%d" % sd, "kind": kind, "tier": tier, "has_boss": sd % 4 != 0, "mission": {"rewards": [
					{"room": "R1", "kind": "hoard"}, {"room": "R2", "kind": "relic", "secret": sd % 2 == 0}, {"room": "R3", "kind": "lore"}, {"room": "RB", "kind": "hoard", "boss": true}].slice(sd % 3)}}
				var m := SiteLootRoller.manifest(plan, sd, SiteLootCatalog.get_default())
				n += 1
				var c := 0
				for sl: Dictionary in (m.rooms as Dictionary).values() + [m.boss]:
					for f: Dictionary in sl.get("finds", []):
						c += 1 if String(f.cls) == "history" else 0
				if c != 1 or not SiteLootRoller.violations(m, SiteLootCatalog.get_default()).is_empty():
					none.append("%s s%d t%d: %d %s" % [kind, sd, tier, c, str(SiteLootRoller.violations(m, SiteLootCatalog.get_default()))])
	_ok(n > 0 and none.is_empty(), "HI6 %d dungeons, exactly one each, within every cap %s" % [n, str(none.slice(0, 3))])

	# HI7
	var hp := host_for(8, 0)
	var home := int((hp.chronicle.call(&"get_settlements") as Array)[0].id)
	hp.chronicle.call(&"player_join", 0, home, 0)
	hp.chronicle.call(&"run_years", HISTORY_YEARS)
	var after := 0
	for e: Dictionary in hp.chronicle.call(&"events_since", 0, 0.0, false):
		after += 0 if SiteHistory.read_line(String(e.text)).is_empty() else 1
	_ok(after > 0 and SiteHistory.killings(hp.chronicle).is_empty(), "HI7 a player joined in year 0: of %d killings after it none is told as the past" % after)

	# HI8
	var hv := host_for(1, DEFAULT_YEARS)
	var road := {"history": SiteHistory.find_for(hv, SiteHistory.VAULT)}
	SiteHistory.mark_told(hv, road.history, SiteHistory.VAULT)
	var other := SiteHistory.find_for(hv, "elsewhere")
	_ok(String(road.history.id) != SiteHistory.PLAIN and (other.killing as Dictionary).get("event", 0) != road.history.killing.event,
		"HI8 the vault of seed 1: %s" % SiteHistory.sentence(road.history))

	# planted
	SiteHistory.fault = "invent"
	var hf := host_for(3, HISTORY_YEARS)
	var made_up := untrue(hf, made(hf, "site_a"))
	SiteHistory.fault = ""
	_ok(made_up.size() == 1 and made_up[0].contains("Aldo"), "HP1 planted made-up name caught: %s" % str(made_up))
	var ly := made(hf, "site_a")
	(ly.craft_profile.db as Dictionary)["year"] = str(int(ly.craft_profile.db.year) + 1)
	(ly.history.back() as Dictionary)["year"] = int(ly.craft_profile.db.year)
	_ok(untrue(hf, ly).size() == 1, "HP2 planted wrong year caught: %s" % str(untrue(hf, ly)))
	print("SUMMARY test_db_history: %d passed, %d failed" % [passes, fails])
	quit(0 if fails == 0 else 1)
