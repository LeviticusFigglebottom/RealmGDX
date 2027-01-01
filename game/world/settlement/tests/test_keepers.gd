extends SceneTree
## Cloud CT (docs/cloud/ct/TWENTY.md, rows 19 and 20): a court of law and a bathhouse, in a village too, are kept by somebody of the place, and
## there is something to do there. Countries laid as New Journey lays them (journey_country.gd), people cast as the crowd casts them.
##   KP1  every public house somebody could keep has its keeper: one of the place, grown, by the very name the crowd walks him under
##   KP2  the courts and the bathhouses among them open their card with an act on it, by day, for whoever comes in
##   KP3  PLANTED: the same places planned over the bare record (as house_census.gd did) leave courts and baths with nobody, and are found out
##   godot --headless --path game --script res://world/settlement/tests/test_keepers.gd [-- journeys=free_cities:2]   (a country takes 4 GB: one a run)

const Journey := preload("res://world/settlement/tools/journey_country.gd")
const ASKED := ["courthouse", "bathhouse"]      # theme-lint: ok, kinds of business

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, detail])
	fails += 0 if good else 1


static func cast_of(rec: Dictionary, sd: int) -> Dictionary:
	var cast := SettlementPeople.cast(rec, sd)
	if CityDay.has_day(rec) or VillageDay.has_day(rec):      # (SettlementCrowd)
		CityDay.appoint(rec, cast, sd)
	return cast


## The public houses of `rec` nobody keeps by the plan `biz`: ["town: type (role)"].
static func dark(rec: Dictionary, biz: Array) -> Array:
	var kept := {}
	for z: Dictionary in biz:
		kept[String(z["building_id"])] = String(z["keeper"])
	var out: Array = []
	for b: Dictionary in rec["buildings"]:
		if not String(b["role"]) in ["home", "ruin"] and not TownCatalog.kinds_for_type(String(b["type"])).is_empty() and String(kept.get(String(b["id"]), "")) == "":
			out.append("%s: %s (%s)" % [rec["name"], b["type"], b["role"]])
	return out


func _run() -> void:
	var which := "free_cities:2"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("journeys="):
			which = a.get_slice("=", 1)
	var empty: Array = []
	var strangers: Array = []
	var idle: Array = []
	var bare: Array = []
	var seen: Array = []
	var n := 0
	for j: String in which.split(","):
		var sd := int(j.get_slice(":", 1))
		var d := Journey.lay(sd, j.get_slice(":", 0))
		for rec: Dictionary in d.settlement_recs:
			if rec.has("of"):                            # a hamlet of a parish is planned with its village (TownLife.region_towns)
				continue
			n += 1
			var cast := cast_of(rec, d.seed_val)
			var names := {}
			for r: Dictionary in cast["residents"]:
				if String(r["age_band"]) != "child":
					names[String(r["name"]).replace("~", "").replace("  ", " ").strip_edges()] = String(r["work"])
			var biz := TownModel.plan_town(d.seed_val, TownSizes.as_met(rec, cast))
			empty.append_array(dark(rec, biz))
			bare.append_array(dark(rec, TownModel.plan_town(d.seed_val, TownSizes.from_record(rec))))
			var type := {}
			for b: Dictionary in rec["buildings"]:
				type[String(b["id"])] = String(b["type"])
			for z: Dictionary in biz:
				if not String(type.get(String(z["building_id"]), "")) in ASKED:
					continue
				var who := String(z["keeper"])
				seen.append("%s %s, %s of %s: %s, %s" % [j, rec["name"], rec["tier"], type[z["building_id"]], z["name"], who])
				if String(names.get(who, "-")) != String(z["building_id"]):
					strangers.append("%s: %s works at %s" % [seen[-1], who, names.get(who, "nobody of the place")])
				var acts := TownModel.acts_for(z, {"day": 1, "hour": 11.0, "friend": 0, "rank": 0, "done": {}, "open": true, "crises": [], "money": 0}).filter(func(e: Dictionary) -> bool: return String(e["role"]) == "acts" and bool(e["enabled"]))
				if not TownModel.is_open(z, 11.0) or acts.is_empty():
					idle.append(seen[-1])
	_ok("KP1", n >= 2 * which.split(",").size() and empty.is_empty(), "%d places: no public house without its keeper" % n, empty.slice(0, 6))
	_ok("KP1", not seen.is_empty() and strangers.is_empty(), "%d courts and baths, each kept by one who lives in the place and works there" % seen.size(), strangers.slice(0, 4) if not strangers.is_empty() else seen)
	_ok("KP2", idle.is_empty(), "each of them is open at eleven, with something to do in it for an empty purse", idle)
	_ok("KP3", bare.any(func(t: String) -> bool: return ASKED.any(func(k: String) -> bool: return t.contains(": " + k))), "PLANTED: over the bare record %d houses have nobody" % bare.size(), bare.slice(0, 6))
	print("test_keepers: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)
