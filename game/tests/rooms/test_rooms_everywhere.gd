extends SceneTree
## What a player finds behind the doors, in Belorgard and everywhere else: nothing is assumed, every row is grown as the game grows it.
## A journey of each of the six worlds is begun; each building their plans put down is taken with its people, wealth and trade, and of each
## kind of room in each form up to two are grown. A row: where, which form, who drew it, whether its rooms are worked finer than the voxel,
## its pieces, and whether the second house of the kind is another one than the first.
##   RE1  journeys are planned, and every row's building could be grown
##   RE2  the kinds of room that are finely worked somewhere, and where: printed (from the day the archetypes are in: nowhere alone)
##   godot --headless --path game --script res://tests/rooms/test_rooms_everywhere.gd -- [country=quarters]

const Craft := preload("res://world/grammar/voxel_craft.gd")
const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const WORLDS := [["old_empire", 1], ["frontier_colonies", 7], ["shattered_provinces", 11], ["dark_age", 5], ["free_cities", 3], ["daggerfall_classic", 2]]
const KEEPS := ["palace", "stone_keep", "fortified_manor", "manor_house", "broch", "khan_tent", "council_hall", "town_hall"]      # theme-lint: ok (ids of forms)
const HOLY := ["temple", "chapel", "cathedral", "podium_temple", "stave_hall", "dome_temple", "eel_house", "spirit_house", "grove_sanctuary"]      # theme-lint: ok (ids of forms)
const LOOSE := ["door", "timber_face", "half_timber", "wainscot", "panel", "mouse_hole", "cobweb"]

var fails := 0
var grown := 0
var rows := {}            # kind|form|people|where -> [[type, seed, ctx] ..]
var count := {}
var bare: Array = []


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, detail])
	fails += 0 if good else 1


func _initialize() -> void:
	_run.call_deferred()


func _note(where: String, kind: String, type: String, sd: int, ctx: Dictionary) -> void:
	var key := "%s|%s|%s|%s" % [kind, type, String(ctx.get("culture", "hearthfolk")), where]
	count[key] = int(count.get(key, 0)) + 1
	var l: Array = rows.get_or_add(key, [])
	if l.size() < 2 and not l.any(func(r: Array) -> bool: return int(r[1]) == sd):
		l.append([type, sd, ctx])


func _belorgard(s: ValleySession, land: ValleyLandscapeBuilder) -> void:
	RoomsSwitch.play(s.rooms_rev)
	var p: Object = SitePlan.new()
	p.call("compute", land, int(s.world_seed))
	for st: Dictionary in p.get("sites"):
		if not String(st["kind"]) in ["structure"]:
			continue
		var ctx := {"culture": "hearthfolk", "biome": "temperate_meadow"}
		for k: String in ["home", "rooms"]:
			if st.has(k):
				ctx[k] = st[k]
		var t := String(st["type"])
		var trade := String((st.get("home", {}) as Dictionary).get("trade", ""))
		_note("BELORGARD", "inn" if t == "tavern_hall" else (trade if trade != "" else ("home" if st.has("home") else t)), t, int(st["seed"]), ctx)


func _country(w: Array) -> int:
	var s := ValleySession.new()
	var boot := s.boot({"seed": int(w[1]), "player_slots": [0], "jump_in_year": 2, "preset": String(w[0])})
	if not bool(boot.get("ok", false)):
		print("no journey %s: %s" % [w, boot.get("error", "")])
		return 0
	var h: Dictionary = s.valley_map.hamlets[0]
	var land := ValleyLandscapeBuilder.new()
	land.prepare(int(s.world_seed), StringName(String(h["biome"])), false)
	if rows.is_empty():
		_belorgard(s, land)
	var plan := RegionDesign.plan_for(s, int(h["settlement_id"]), int(s.world_seed), {})
	var settle := SettlementPlanner.journey_inputs(s, plan)
	var d := RegionDesign.new()
	d.settlement_facts = settle.get("facts", {})
	d.settlement_knobs = settle.get("knobs", {})
	d.setup(land, int(s.world_seed), plan, true)
	var parts := {}
	for st: Dictionary in d.sites:
		for p: Dictionary in st["parts"]:
			parts[String(p["id"])] = p
	var n := 0
	for rec: Dictionary in d.settlement_recs:
		var row: Dictionary = (d.settlement_facts as Dictionary).get(int(rec.get("settlement_id", 0)), {})
		var t := TownSizes.from_record(rec, row)
		t["own_people"] = true
		var trade := {}
		for z: Dictionary in TownModel.plan_town(int(s.world_seed), t):
			trade[String(z["building_id"])] = String(z["kind"])
		print("PLACE %s %d: %s, %s, %s, wealth %d, %d buildings" % [w[0], w[1], rec["name"], rec.get("tier", "?"), rec["culture"], int(rec.get("wealth", 1)), (rec["buildings"] as Array).size()])
		for b: Dictionary in rec["buildings"]:
			if not parts.has(String(b["id"])) or String(b["role"]) in ["landmark", "ruin"] and not (String(b["type"]) in HOLY or String(b["type"]) in KEEPS):
				continue
			var p2: Dictionary = parts[String(b["id"])]
			if String(p2["kind"]) != "structure":
				continue
			n += 1
			var ctx: Dictionary = (p2.get("look", p2.get("style", {})) as Dictionary).duplicate(true)
			if not ctx.has("culture"):
				ctx["culture"] = String(rec["culture"])
			if p2.has("rooms"):
				ctx["rooms"] = p2["rooms"]
			var bid := String(b["id"])
			var kind := "inn" if String(b["role"]) == "inn" else String(trade.get(bid, trade.get("%s:%s" % [rec["id"], bid], "")))
			if kind == "":
				kind = "temple" if String(b["type"]) in HOLY else ("keep" if String(b["type"]) in KEEPS else ("home w%d" % int(ctx.get("wealth", 1)) if String(b["role"]) == "home" else String(b["type"])))
			_note("%s %s" % [w[0], rec.get("tier", "?")], kind, String(p2["type"]), int(p2["seed"]), ctx)
	return n


## Who draws the rooms of `type`, read the way VoxelCraft.grow_structure chooses.
func _drawer(type: String, meta: Dictionary) -> String:
	if type == "tavern_hall":
		return "VoxelCraft._tavern_hall + FlagonLook, FlagonUpper"
	if CultureForms.has_type(StringName(type)):
		return "CultureForms" + (" + HouseFill" if meta.has("filled") or meta.has("fill") else "")
	var c: int = Craft.civic_builder(StringName(type))
	if c != 0:
		return {7: "M7", 8: "M8 town", 9: "M8 city", 10: "M9", 11: "M12 craft", 12: "M12 grand"}.get(c, "?") + " builder"
	if StringName(type) in M4StructureBuilder.ALL_TYPES:
		return "M4 builder"
	if StringName(type) in M5StructureBuilder.ALL_TYPES:
		return "M5 builder"
	return "CottageInterior" + (" + HouseLook" if meta.has("fine") else "")


func _grow(r: Array) -> Dictionary:
	var type := String(r[0])
	var craft := Craft.new()
	if type == "tavern_hall":
		var pf: Dictionary = craft.build_prop(type, int(r[1]), int((r[2] as Dictionary).get("rooms", 0)))
		return {"by": _drawer(type, {}), "fine": int((r[2] as Dictionary).get("rooms", 0)) > 0 and not pf.is_empty(), "pieces": {"(its own, 6 rooms)": 1}, "at": "one"}
	var led := RoomPieces.new()
	var ctx: Dictionary = (r[2] as Dictionary).duplicate(true)
	ctx["pieces"] = led
	var g: Dictionary = craft.grow_structure(type, int(r[1]), ctx)
	if g.is_empty():
		return {}
	var has := {}
	var at: Array = []
	for p: Dictionary in led.list:
		if int(p["n"]) > 0 and not String(p["kind"]) in LOOSE:
			has[String(p["kind"])] = int(has.get(String(p["kind"]), 0)) + 1
			at.append("%s%s" % [p["kind"], p["lo"]])
	at.sort()
	var meta: Dictionary = g["meta"]
	return {"by": _drawer(type, meta), "fine": meta.has("fine"), "pieces": has, "at": ",".join(at)}


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	OS.set_environment("REALM_COUNTRY", "quarters")      # its towns too; what a New Journey has today is the near country, hamlets and villages
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("country="):
			OS.set_environment("REALM_COUNTRY", a.get_slice("=", 1))
	print("rooms number %d, country number %d" % [RoomsSwitch.for_new(), RegionSwitch.for_new()])
	var n := 0
	for w: Array in WORLDS:
		var t0 := Time.get_ticks_msec()
		var k := _country(w)
		n += k
		print("JOURNEY %s: %d buildings, %d s" % [w, k, (Time.get_ticks_msec() - t0) / 1000])
	var keys := rows.keys()
	keys.sort()
	var seen := {}            # the same form, people and wealth is the same house in every world
	var fine := {}
	for key: String in keys:
		var f := key.split("|")
		var l: Array = rows[key]
		var ctx: Dictionary = l[0][2]
		var same := "%s|%s|%d|%s|%s" % [f[0], f[1], int(ctx.get("wealth", -1)), f[2], "B" if f[3] == "BELORGARD" else "-"]
		if seen.has(same):
			continue
		seen[same] = true
		var a := _grow(l[0])
		if a.is_empty():
			bare.append(key)
			continue
		grown += 1
		var b := _grow(l[1]) if l.size() > 1 else {}
		if bool(a["fine"]):
			(fine.get_or_add(f[0], []) as Array).append(f[3])
		print("ROW|%s|%s|%s|%s|n%d|%s|%s|%s|%s" % [f[3], f[0], f[1], f[2], int(count[key]), a["by"], "FINE" if a["fine"] else "coarse", str(a["pieces"]).replace("|", "/"),
			"one only" if b.is_empty() else ("second the same" if a["at"] == b["at"] else ("second: same pieces, moved" if a["pieces"] == b["pieces"] else "second differs"))])
	_ok("RE1", n > 0 and grown > 0 and bare.is_empty(), "%d buildings in %d journeys, %d kinds of room grown" % [n, WORLDS.size(), grown], str(bare))
	_ok("RE2", not fine.is_empty(), "finely worked", str(fine))
	print("ROOMS_EVERYWHERE fails=%d" % fails)
	quit(1 if fails > 0 else 0)
