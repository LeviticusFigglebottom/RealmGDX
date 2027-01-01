extends SceneTree
## Cloud SK magic, part law (game/magic/magic_law.gd): the rules alone, no valley.
##   LR0  the data: every number and word the law reads is there, and the fines fall inside ValleyLaw's band
##   LR1  the regime table: hearthfolk's seven schools; a named knob beats the culture; an unknown culture takes the
##        data's default. Fault: reading magic_law at the culture file's root (it is under "law") makes rot licensed
##   LR2  the verdict table: warning class, forbidden class and lawful, for every regime. Fault: harm judged by the
##        composer's class alone lets a Frost Bolt pass ("utility"), and a kindling touch be a crime ("harmful")
##   LR3  the bridge asks the town's law while it is set: a site cast is judged by it and makes no second deed; without
##        it the bridge's own regime still emits one. Fault: leaving the bridge's emission on gives two deeds a cast
##   LR4  the composer's law badge agrees with the regime school by school. Fault: the badge reading bridge.law_regime
##   LR5  IllegalCasting is a crime with its own words on the sheet, and forbidden magic is judged harder than a missing
##        licence by the canonical table. Fault: no subkind row in deed_surfacing.json
##   LR6  SpellCraft keeps the warning and the licence through a save, per slot; an old save is not warned; buying a
##        licence wipes the warning
##   LR6b a slot that was only asked what it knows saves nothing (it was written, or not, by whether a screen had asked);
##   LR7  eyes(): whoever stands past the spell's radius cannot witness it but stays on the list for the hue and cry
##   LR9  the same for a few seconds after he breaks off, while he is near; not for one far off or long after
##   LR8  a foe within reach that is fighting this slot makes a cast a defence; a far one, a friend or a quiet street
##        does not (a stand-in for the valley's foes)
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_law_rules.gd

const Rig := preload("res://scenes/valley/tests/valley_magic_rig.gd")

var checks := 0
var fails := 0


class Foes extends RefCounted:
	var on := true
	var rows: Array = []

	func is_player_in_combat(slot: int = -1) -> bool:
		return on and slot == 0

	func get_lock_on_candidates(_slot: int = 0, _l := true) -> Array:
		return rows


class Valley extends Node:
	var foes := Foes.new()

	func _melee_foes() -> Variant:
		return foes


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _rec(school: String, form: String, extra := {}) -> Dictionary:
	var r := {"ok": true, "substance": school, "form": form, "legality_class": "utility"}
	r.merge(extra, true)
	return r


func _run() -> void:
	var L := MagicLaw.rules()
	var w: Dictionary = (SpellCraft.new().words()).get("law", {})
	var fines := {}
	for k: String in ["unlicensed", "forbidden"]:
		fines[k] = 10 + int(float((L.get("magnitude", {}) as Dictionary).get(k, 0.0)) * 20.0)
	_gate("LR0", fines["unlicensed"] > ValleyLaw.FINE_MIN_CP and fines["unlicensed"] < fines["forbidden"] and fines["forbidden"] <= ValleyLaw.FINE_MAX_CP
		and MagicLaw.price() > 0 and MagicLaw._days() > 0 and (w.get("held", {}) as Dictionary).size() == 4 and (w.get("crime", {}) as Dictionary).size() == 2
		and not (w.get("cries", []) as Array).is_empty(), "numbers and words are there, the fines inside the band", str(fines))

	var want := {"heat": "licensed", "cold": "licensed", "charge": "licensed", "water": "free", "earth": "free", "rot": "banned", "sanctity": "free"}
	var got := {}
	for sc: String in M9SpellComposer.M9_SCHOOLS:
		got[sc] = MagicLaw.regime_for("culture", "hearthfolk", sc)
	var knobs := MagicLaw.regime_for("free", "hearthfolk", "rot") == "free" and MagicLaw.regime_for("banned", "hearthfolk", "water") == "banned" \
		and MagicLaw.regime_for("feared", "hearthfolk", "heat") == "feared" and MagicLaw.regime_for("licensed", "hearthfolk", "water") == "licensed"
	_gate("LR1", got == want and knobs and MagicLaw.regime_for("culture", "no_such_people", "rot") == String(L["default_regime"])
		and MagicLaw.regime_for("culture", "canopy_kin", "heat") == "feared", "the regime of each school", str(got))

	var bad: Array = []
	var rows := [
		["free", _rec("rot", "bolt", {"legality_class": "feared"}), false, ""],
		["free", _rec("heat", "wave", {"legality_class": "destructive"}), false, ""],
		["licensed", _rec("heat", "bolt", {"legality_class": "harmful"}), false, "unlicensed"],
		["licensed", _rec("cold", "bolt"), false, "unlicensed"],
		["licensed", _rec("cold", "bolt"), true, ""],
		["licensed", _rec("heat", "touch", {"legality_class": "harmful"}), false, ""],
		["licensed", _rec("cold", "ward"), false, ""],
		["licensed", _rec("heat", "ward", {"legality_class": "destructive"}), false, "unlicensed"],
		["licensed", _rec("water", "bolt", {"legality_class": "benign"}), false, ""],
		["licensed", _rec("sanctity", "bolt", {"profane": true, "legality_class": "forbidden"}), true, "forbidden"],
		["feared", _rec("charge", "cone"), true, "forbidden"],
		["feared", _rec("water", "touch"), false, ""],
		["banned", _rec("rot", "touch"), true, "forbidden"],
		["banned", _rec("water", "touch"), true, "forbidden"],
	]
	for r: Array in rows:
		var v := MagicLaw.verdict(r[0], r[1], r[2])
		if v != r[3]:
			bad.append([r[0], r[1]["substance"], r[1]["form"], r[2], v, r[3]])
	for f: String in M9SpellComposer.M9_FORMS:
		if f in ["touch", "bolt"] and (MagicLaw.verdict("licensed", ValleyMagicLife.plain_recipe("heat", f), false) == "unlicensed") != (f == "bolt"):
			bad.append(["plain", f])
	_gate("LR2", bad.is_empty(), "%d verdicts" % (rows.size() + 2), str(bad))

	var rig: RefCounted = Rig.new()
	rig.setup()
	var caster: ValleySpellCaster = rig.caster
	caster.m9_bridge = ValleyM9SpellBridge.new(7) if caster.m9_bridge == null else caster.m9_bridge
	var br: ValleyM9SpellBridge = caster.m9_bridge
	rig.player(0, 1001, rig.yard(-1.5, 4.5))
	rig.run(5)
	var town := func(_slot: int, r: Dictionary) -> Dictionary:
		var reg := MagicLaw.regime_for("culture", "hearthfolk", String(r.get("substance", "")))
		return {"regime": reg, "crime": MagicLaw.verdict(reg, r, false)}
	var emitted := func(school: String) -> Array:
		caster.will_of(1001)["cur"] = float(caster.will_of(1001)["max"])
		var n0 := caster.deed_log.size()
		var res := caster.cast_composed(0, rig.yard(-1.5, 4.5, 1.4), rig.yard(-1.5, 3.0, 0.4), br.compose_for_slot(0, school, "bolt", [], {}, false))
		var n := caster.deed_log.slice(n0).filter(func(d: Dictionary) -> bool: return int(d.get("kind", -1)) == MatterDeeds.Kind.ILLEGAL_CASTING).size()
		var ex: Dictionary = res.get("exec", {})
		return [bool(res.get("matter", false)), bool(ex.get("illegal", false)), bool(ex.get("law_deed", false)), n]
	br.law_fn = town
	var a: Array = emitted.call("rot")
	var b: Array = emitted.call("water")
	br.law_fn = Callable()
	caster.knobs["magic.legality"] = "banned"
	var d0: Array = emitted.call("rot")
	caster.knobs.erase("magic.legality")
	br.set_law_regime("free")
	_gate("LR3", a == [true, true, false, 0] and b == [true, false, false, 0] and d0 == [true, true, true, 1], "one cast on a site, at most one deed", "%s %s, without the town's law %s" % [a, b, d0])

	br.law_fn = town
	var m := SpellComposerModel.new(br, 0)
	var off: Array = []
	for sc: String in M9SpellComposer.M9_SCHOOLS:
		var bd := m.law_badge(br.compose_for_slot(0, sc, "bolt", [], {}, false))
		var reg := String(want[sc])
		if bool(bd["legal_here"]) != (reg == "free") or bool(bd["needs_licence"]) != (reg == "licensed"):
			off.append([sc, bd])
	_gate("LR4", off.is_empty(), "the composer's badge agrees with the town, school by school", str(off))
	rig.free_all()

	var jt: Dictionary = (DeedJudge.row(MagicLaw.DEED).get("subkind_override", {}) as Dictionary).get(MagicLaw.SUB_FORBIDDEN, {})
	var words := [ValleyLaw._crime_word("IllegalCasting", MagicLaw.SUB_UNLICENSED), ValleyLaw._crime_word("IllegalCasting", MagicLaw.SUB_FORBIDDEN),
		MagicLaw.sheet_kind({"deed_kind": "Theft"}), MagicLaw.sheet_kind({"deed_kind": "IllegalCasting", "subtype": MagicLaw.SUB_FORBIDDEN})]
	_gate("LR5", DeedJudge.is_crime(MagicLaw.DEED) and words == ["casting without a licence", "forbidden magic", "Theft", "Forbidden magic"]
		and int(jt.get("base", 0)) < int(DeedJudge.row(MagicLaw.DEED).get("base", 0)), "a crime the sheet can name, forbidden magic judged harder", str(words))

	var c := SpellCraft.new()
	c.warn(0)
	c.grant_licence(1, 5)
	var c2 := SpellCraft.new()
	c2.from_dict(0, JSON.parse_string(JSON.stringify(c.to_dict(0))))
	c2.from_dict(1, JSON.parse_string(JSON.stringify(c.to_dict(1))))
	var old := c.to_dict(0)
	old.erase("warned")
	c2.from_dict(2, old)
	var kept := c2.warned(0) and not c2.licensed(0) and c2.licensed(1) and not c2.warned(1) and not c2.warned(2)
	c2.grant_licence(0, 5)
	_gate("LR6", kept and not c2.warned(0) and c2.licensed(0), "the warning and the licence are saved, per slot")
	var asked := SpellCraft.new()
	var before := asked.to_dict(0)
	asked.known(0, "schools")
	asked.owed(0)
	_gate("LR6b", before.is_empty() and asked.to_dict(0).is_empty() and not c.to_dict(0).is_empty(),
		"being asked what a slot knows writes nothing into its save", str(asked.to_dict(0)))

	var obs := [{"id": 1, "pos": Vector3(3, 0, 0), "awake": true}, {"id": 2, "pos": Vector3(15, 0, 0), "awake": true}]
	var near := MagicLaw.eyes(obs, Vector3.ZERO, 10.0)
	_gate("LR7", near.size() == 2 and bool(near[0]["awake"]) and not bool(near[1]["awake"]) and bool(obs[1]["awake"]), "a quiet spell has fewer eyes")

	var lv := Valley.new()
	var foe := func(at: float, extra := {}) -> Array:
		var r := {"valid": true, "hostile": true, "pos": Vector3(at, 0, 0)}
		r.merge(extra, true)
		return [r]
	var out: Array = []
	for rs: Array in [foe.call(4.0), foe.call(60.0), foe.call(4.0, {"friendly": true}), foe.call(4.0, {"hostile": false}), foe.call(4.0, {"valid": false})]:
		lv.foes.rows = rs
		out.append(MagicLaw.defending(lv, 0, Vector3.ZERO))
	lv.foes.rows = foe.call(4.0)
	out.append(MagicLaw.defending(lv, 1, Vector3.ZERO))
	lv.foes.on = false
	out.append(MagicLaw.defending(lv, 0, Vector3.ZERO))
	_gate("LR8", out == [true, false, false, false, false, false, false], "defence is a foe on this caster", str(out))
	# LR9: he has just turned for home, still near; then far; then long after; planted: without the look nothing is known of the fight
	var after: Array = []
	after.append(MagicLaw.defending(lv, 0, Vector3.ZERO))
	lv.foes.on = true
	MagicLaw.tick(lv, 0.1)
	lv.foes.on = false
	MagicLaw.tick(lv, 3.0)
	after.append(MagicLaw.defending(lv, 0, Vector3.ZERO))
	lv.foes.rows = foe.call(60.0)
	after.append(MagicLaw.defending(lv, 0, Vector3.ZERO))
	lv.foes.rows = foe.call(4.0)
	MagicLaw.tick(lv, 30.0)
	after.append(MagicLaw.defending(lv, 0, Vector3.ZERO))
	_gate("LR9", after == [false, true, false, false], "a foe who has just broken off is still the fight's while he is near", str(after))
	lv.free()
	print("sk_magic_law_rules: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 10 else 0)
