extends SceneTree
## Character creator -> journey (b-classes, docs/slice/creator/SCHEMA.md v1 section 5), on a booted ValleySession
## with two player slots, each with its own creator (per player_slot, no singletons):
##   CJ01  boot(opts.creator, opts.creator_slots) gives each slot its purse (all three purse readings agree)
##   CJ02  weapon skill levels are seeded in WeaponSkills; attributes and all 19 skills read back per slot
##   CJ03  the kit is in each slot's ItemLedger (kit.<id> items with provenance), once, even when ws7b's
##         JourneyPurse already put the same kit in as background stacks
##   CJ04  the Opening: the lead's journey.opening uses the creator's preset and tie kind, the second slot keeps its
##         own; the name replaces the background's character name
##   CJ05  apply_to_session again changes nothing (purse, kit count, journey bytes)
##   CJ06  apply_loadout puts the discipline's four rows on a WeaponLoadoutController, slot 1 active
##   CJ07  save -> load in a fresh session -> save: the creator chunk (TRVL journey) is byte-exact, and the purse,
##         weapon skills and kit come back
##   godot --headless --path game --script res://people/creator/tests/test_creator_journey.gd

const U := preload("res://people/tests/t_util.gd")
const RulesT := preload("res://people/creator/tests/test_creator_rules.gd")

var _tmp := ""


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var u = U.new("creator_journey")
	_tmp = OS.get_user_data_dir().path_join("creator_journey_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(_tmp)
	var a := CreatorRules.finalize(RulesT.SET_A)
	var b := CreatorRules.finalize(RulesT.set_b())
	var s := ValleySession.new()
	var boot := s.boot({"seed": 7, "jump_in_year": 1, "threads": 2, "player_slots": [0, 1], "opening_start": true,
		"creator": a, "creator_slots": {"1": b},
		# P5 also hands the creator's purse and kit through the background (ws7b JourneyPurse); 12 crowns on purpose.
		"background": {"id": "creator_bg", "archetype": "market_craft", "character_name": "Someone Else",
			"starting_coin": 12, "starting_gear": RulesT.DERIVED_A["kit"]}})
	u.check(bool(boot.get("ok", false)), "CJ00 the session boots with two creators", boot.get("error", ""))
	if not bool(boot.get("ok", false)):
		_finish(u, [s])
		return

	# CJ01 purse
	for sl: int in [0, 1]:
		var want := int(RulesT.DERIVED_A["coin_cp"]) if sl == 0 else int(RulesT.DERIVED_B["coin_cp"])
		var r: Dictionary = s.purse.readings(sl)
		u.check(s.surfaces.coin_of(sl) == want and int(r["ledger"]) == want and int(r["deeds"]) == want,
			"CJ01 slot %d purse is %d cp on every surface" % [sl, want], r)

	# CJ02 skills and attributes
	var ws: WeaponSkills = s.progression.weapon_skills
	u.check(int(ws.get_skill(0, "blade")["level"]) == 25 and int(ws.get_skill(0, "unarmed")["level"]) == 5
		and int(ws.get_skill(0, "ranged")["level"]) == 0, "CJ02 slot 0 weapon skills seeded (blade 25, unarmed 5)",
		[ws.get_skill(0, "blade")["level"], ws.get_skill(0, "unarmed")["level"]])
	u.check(int(ws.get_skill(1, "blade")["level"]) == 0 and String(ws.get_skill(0, "blade")["rank_tier"]) == "apprentice",
		"CJ02 slot 1 has no blade levels; slot 0's blade is apprentice rank")
	u.check(RealmRng.canonical_json(CreatorRules.attributes_for(s, 0)) == RealmRng.canonical_json(RulesT.DERIVED_A["attributes"])
		and RealmRng.canonical_json(CreatorRules.attributes_for(s, 1)) == RealmRng.canonical_json(RulesT.DERIVED_B["attributes"]),
		"CJ02 attributes read back per slot", [CreatorRules.attributes_for(s, 0), CreatorRules.attributes_for(s, 1)])
	var sk1 := CreatorRules.skills_for(s, 1)
	u.check(sk1.size() == 19 and int(sk1["lore"]) == 30 and int(sk1["skill.magic.water"]) == 20 and int(sk1["blade"]) == 0,
		"CJ02 all 19 skills read back for slot 1", sk1)
	u.check(CreatorRules.attributes_for(s, 3)["might"] == 50, "CJ02 a slot without a creator reads base attributes")

	# CJ03 kit
	var led: ItemLedger = s.m9_world.item_ledger
	for sl: int in [0, 1]:
		var want: Array = RulesT.DERIVED_A["kit"] if sl == 0 else RulesT.DERIVED_B["kit"]
		var got := _kit_ids(led, sl)
		u.check(str(got) == str(want.filter(func(k: Variant) -> bool: return String(k) != "gambeson")), "CJ03 slot %d pack carries its creator kit (the gambeson is on his back)" % sl, got)
	var stacks: Array = []
	for key: Variant in (led.slot_state(0).get("commodities", {}) as Dictionary):
		if String(key).begins_with("kit."):
			stacks.append(String(key))
	u.check(stacks.is_empty() and str(s.journey.get("background_start", {}).get("kit", [])) != "[]",
		"CJ03 the background's kit stacks became the creator's items (no double kit)", stacks)
	var gam: ItemModel = null
	gam = PlayerGear.new(led, 0).worn("torso:under")
	u.check(gam != null and gam.template_kind == "armour" and gam.display_name == "Padded gambeson"
		and gam.base_id == "arm.gambeson" and gam.holder_id != 0 and gam.history.size() >= 1, "CJ03 the gambeson is armour held by the player, with provenance")

	# CJ04 Opening and name
	var j: Dictionary = s.journey
	var op: Dictionary = j.get("opening", {})
	u.check(String(op.get("preset", "")) == "sellsword" and String(op.get("kind", "")) == "debt_owed"
		and s.opening_preset_id() == "sellsword", "CJ04 the lead's Opening is the drive's (sellsword, debt owed)", op)
	u.check(int(op.get("partner_id", 0)) != 0 and String(op.get("hook", "")) != "", "CJ04 the tie has a partner in the settlement", op.get("partner_name", ""))
	var op1: Dictionary = (j.get("creator_slots", {}) as Dictionary).get("1", {}).get("opening", {})
	u.check(String(op1.get("preset", "")) == "nobody" and String(op1.get("kind", "")) == "heirloom",
		"CJ04 slot 1 keeps its own tie (heirloom)", op1)
	u.check(String((j.get("background", {}) as Dictionary).get("character_name", "")) == "Wynn Ashby"
		and String(CreatorRules.creator_for(s, 1).get("name", "")) == "Isolde Marrow", "CJ04 the creators' names replace the background's")
	u.check(String(CreatorRules.creator_for(s, 0).get("digest", "")) == String(a["digest"]) and int(j.get("creator_slot", -1)) == 0,
		"CJ04 journey.creator is the lead's chunk")

	# CJ05 idempotent
	var before_j := RealmRng.canonical_json(s.journey)
	var before_n := led.list_items(0).size()
	var again := CreatorRules.apply_to_session(s, 0, a)
	u.check(bool(again["ok"]) and led.list_items(0).size() == before_n and s.surfaces.coin_of(0) == 130
		and RealmRng.canonical_json(s.journey) == before_j, "CJ05 applying again changes nothing", again.get("applied"))
	var bad := CreatorRules.apply_to_session(s, 0, {"name": "", "lifepath": {}, "discipline": "axe"})
	u.check(not bool(bad["ok"]) and RealmRng.canonical_json(s.journey) == before_j, "CJ05 an invalid creator is refused untouched", bad.get("error", ""))

	# CJ06 loadout
	var lo := WeaponLoadoutController.new(0)
	lo.fill_test_arms()
	lo.select_slot(3)
	CreatorRules.apply_loadout(lo, b)
	var ex := lo.export_state_dict()
	var rows: Array = []
	for k in WeaponLoadoutController.SLOT_COUNT:
		var e: Dictionary = ex["slots"][str(k + 1)]
		if String(e["archetype"]) == WeaponLoadoutController.UNARMED:
			continue
		rows.append([e["archetype"], e["material_tier"], e["shield_kind"]])
	u.check(str(rows) == str(RulesT.DERIVED_B["loadout"]) and lo.get_active_slot() == 1, "CJ06 staff loadout on the controller, slot 1 active", rows)


	# CJ07 save -> load -> save
	var p1 := _tmp.path_join("creator_a.rlmsav")
	var p2 := _tmp.path_join("creator_b.rlmsav")
	var sv := s.save_valley(p1)
	u.check(bool(sv.get("ok", false)), "CJ07 the valley saves", sv.get("error", ""))
	var s2 := ValleySession.new()
	var ld := s2.load_valley(p1)
	u.check(bool(ld.get("ok", false)), "CJ07 a fresh session loads it", ld.get("error", ""))
	var sv2 := s2.save_valley(p2)
	var j1 := _journey_bytes(p1)
	var j2 := _journey_bytes(p2)
	u.check(bool(sv2.get("ok", false)) and j1 != "" and j1 == j2, "CJ07 the TRVL journey (creator chunk) is byte-exact after load and re-save", "%d bytes" % j1.length())
	u.check(RealmRng.canonical_json(CreatorRules.creator_for(s2, 0)) == RealmRng.canonical_json(a)
		and RealmRng.canonical_json(CreatorRules.creator_for(s2, 1)) == RealmRng.canonical_json(b), "CJ07 both slots' creators load back exactly")
	u.check(j1.contains("\"appearance\":{\"beard\"") and j1.contains("\"skin\":\"umber\""), "CJ07 the appearance is in the save")
	u.check(s2.surfaces.coin_of(0) == 130 and s2.surfaces.coin_of(1) == 120, "CJ07 purses come back")
	u.check(int(s2.progression.weapon_skills.get_skill(0, "blade")["level"]) == 25, "CJ07 seeded blade level comes back")
	u.check(str(_kit_ids(s2.m9_world.item_ledger, 1)) == str(RulesT.DERIVED_B["kit"]), "CJ07 slot 1 kit comes back")
	_finish(u, [s, s2])


func _kit_ids(led: ItemLedger, sl: int) -> Array:
	var items := led.list_items(sl)
	var ids: Array = []
	for it: ItemModel in items:
		if it.base_id.begins_with("kit."):
			ids.append([it.item_id, it.base_id.substr(4)])
	ids.sort_custom(func(x: Array, y: Array) -> bool: return (int(x[0]) >> 22) & 0xFFFFF < (int(y[0]) >> 22) & 0xFFFFF)
	return ids.map(func(x: Array) -> String: return String(x[1]))


## The canonical JSON of the `journey` in the TRVL chunk's shared section of the save at `path`.
func _journey_bytes(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var rd := SaveGame.read_envelope(f.get_buffer(f.get_length()))
	if not bool(rd.get("ok", false)):
		return ""
	for ch: Dictionary in (rd["envelope"] as Dictionary).get("chunks", []):
		if String(ch.get("tag", "")) != "TRVL":
			continue
		var secs := SaveGame.unpack_sections(ch["payload"])
		for sec: Dictionary in secs.get("sections", []):
			if int(sec["key"]) != SaveGame.SHARED_SECTION:
				continue
			var dec := SaveGame.decode_json_payload(sec["payload"])
			var jv: Variant = _find_key(dec.get("value"), "journey")
			if jv is Dictionary:
				return RealmRng.canonical_json(jv)
	return ""


static func _find_key(v: Variant, key: String) -> Variant:
	if v is Dictionary:
		if (v as Dictionary).has(key):
			return (v as Dictionary)[key]
		for k: Variant in (v as Dictionary):
			var r: Variant = _find_key((v as Dictionary)[k], key)
			if r != null:
				return r
	return null


func _finish(u, sessions: Array) -> void:
	for s: Variant in sessions:
		if s != null and (s as Object).has_method(&"shutdown"):
			(s as Object).call(&"shutdown")
	_rm(_tmp)
	quit(u.finish())


static func _rm(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	for f: String in d.get_files():
		DirAccess.remove_absolute(path.path_join(f))
	for sub: String in d.get_directories():
		_rm(path.path_join(sub))
	DirAccess.remove_absolute(path)
