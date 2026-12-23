extends SceneTree
## Cloud Y part 2, VR: villains cast from a real Chronicle (ValleySession booted headless, old_empire seed 13: the
## valley's ruler is greedy and the town restless) and their life (game/world/wild/villains/villain_roll.gd).
##   VR1  cast: a tyrant (the valley realm's ruler), an outlaw bound to a Chronicle lair, a cult leader who is a
##        priest; every villain a living notable; at most MAX_ACTIVE
##   VR2  ignored, the outlaw's band rises, peaks and settles near the named mean (MEAN_POWER)
##   VR3  bounded: followers stay within [0, cap] and live villains within MAX_ACTIVE over 400 days
##   VR4  exposed (with evidence), the realm's response pulls the outlaw down until they fall
##   VR5  after the vacuum a new outlaw rises from another person
##   VR6  deterministic: the same snapshots and acts give the same state; save/load keeps it
##   VR7  hooks: a grudge sends highwaymen with the chief's name; a won fight costs the band men
##   VR8  planted faults: expose without evidence is refused; a kind ruler of a calm town is no tyrant; a save with
##        a bad state is refused; a band pushed over its cap is pulled back inside it
##   godot --headless --path game --script res://tests/wild/test_villain_roll.gd   (exit = failures)

const SEED := 13

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	var d := str(detail)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + d + "]") if d != "" else ""])


func _snap_at(base: Dictionary, d: int) -> Dictionary:
	var s := base.duplicate()
	s["day"] = d
	return s


func _run() -> void:
	var s := ValleySession.new()
	var boot := s.boot({"preset": "old_empire", "seed": SEED, "jump_in_year": 2, "player_slots": [0], "threads": 2})
	_gate("VR0", bool(boot.get("ok", false)), "a real Chronicle boots headless", boot.get("error", ""))
	if not bool(boot.get("ok", false)):
		_end(s)
		return
	var snap := ValleyVillains.snapshot(s)
	var d0 := int(snap["day"])
	var r := VillainRoll.new()
	r.advance(snap)

	# ---- VR1 cast
	var ruler := 0
	for rl: Dictionary in snap["realms"]:
		if int(rl["id"]) == int(snap["realm"]):
			ruler = int(rl["leader"])
	var lair_ids := {}
	for l: Dictionary in snap["lairs"]:
		lair_ids[int(l["id"])] = true
	var people := {}
	for n: Dictionary in snap["notables"]:
		people[int(n["id"])] = n
	var ty := r.live_of("tyrant")
	var ol := r.live_of("outlaw")
	var cu := r.live_of("cult")
	_gate("VR1a", ty != "" and int(r.villains[ty]["person"]) == ruler, "the valley realm's ruler is cast a tyrant",
		"%s why=%s" % [str(r.villains.get(ty, {}).get("name", "")), str(r.villains.get(ty, {}).get("why", ""))])
	_gate("VR1b", ol != "" and lair_ids.has(int(r.villains[ol]["lair"]["site"])), "an outlaw chief bound to a Chronicle lair site",
		"%s %s lair=%s" % [str(r.villains.get(ol, {}).get("name", "")), str(r.villains.get(ol, {}).get("kind", "")), str(r.villains.get(ol, {}).get("lair", {}).get("site", 0))])
	var us := r.live_of("usurper")
	var third_ok := false
	if cu != "":
		third_ok = String((people.get(int(r.villains[cu]["person"]), {}) as Dictionary).get("role", "")) == "priest"
	elif us != "":
		var un: Dictionary = people.get(int(r.villains[us]["person"]), {})
		var ut: Array = VillainRoll._traits(un)
		third_ok = String(r.villains[us]["why"]) == "claimant" or (int(un.get("liege", 0)) == int(snap["realm"])
			and int(ut[VillainRoll.T_AMBITIOUS]) - int(ut[VillainRoll.T_LOYAL]) >= VillainRoll.USURP_MARGIN)
	_gate("VR1c", third_ok, "the third is a usurper plotting in the realm (ambition over loyalty) or a priest leading a cult",
		"%s %s" % [str(r.villains.get(us if us != "" else cu, {}).get("name", "")), str(r.villains.get(us if us != "" else cu, {}).get("kind", ""))])
	var all_real := true
	for id: String in r.order:
		all_real = all_real and people.has(int(r.villains[id]["person"]))
	_gate("VR1d", all_real and r.active_ids().size() <= VillainRoll.MAX_ACTIVE and r.active_ids().size() == 3,
		"every villain is a living notable; three live, the bound", r.active_ids().size())

	# ---- VR2 / VR3: ignored, 400 days
	var f0 := float(r.villains[ol]["followers"])
	var peaked := false
	var bounded := true
	var max_live := 0
	var p_tail: Array[float] = []
	var ol_alive_all := true
	for k in range(1, 401):
		r.advance(_snap_at(snap, d0 + k))
		for id: String in r.order:
			var v: Dictionary = r.villains[id]
			bounded = bounded and float(v["followers"]) >= 0.0 and float(v["followers"]) <= float(v["cap"]) + 1e-6
		max_live = maxi(max_live, r.active_ids().size())
		if r.is_active(ol):
			peaked = peaked or String(r.villains[ol]["state"]) == "peak"
			if k > 300:
				p_tail.append(r.power(ol))
		else:
			ol_alive_all = false
	var f60 := 0.0
	var mean_tail := 0.0
	for p in p_tail:
		mean_tail += p
	mean_tail = mean_tail / maxf(1.0, float(p_tail.size()))
	_gate("VR2", peaked and (not ol_alive_all or absf(mean_tail - VillainRoll.MEAN_POWER) < 0.12),
		"ignored, the band rose from %.1f, peaked and settles near the mean %.2f" % [f0, VillainRoll.MEAN_POWER],
		"tail mean power %.3f, alive all 400 days: %s" % [mean_tail, str(ol_alive_all)])
	_gate("VR3", bounded and max_live <= VillainRoll.MAX_ACTIVE, "bounded: followers within the cap, live villains <= 3", max_live)

	# ---- VR4 / VR5: expose and fall, then the vacuum
	var r2 := VillainRoll.new()
	r2.advance(snap)
	var o2 := r2.live_of("outlaw")
	for k in range(1, 41):
		r2.advance(_snap_at(snap, d0 + k))
	var refused := r2.act(0, o2, "expose")
	r2.act(0, o2, "talk")
	var exposed := r2.act(0, o2, "expose")
	var fell_day := -1
	for k in range(41, 141):
		r2.advance(_snap_at(snap, d0 + k))
		if fell_day < 0 and String(r2.villains[o2]["state"]) == "fallen":
			fell_day = k
	_gate("VR4", bool(exposed.get("ok", false)) and fell_day > 0 and fell_day - 41 <= 60,
		"exposed, the realm's response pulls the outlaw down until they fall", "fell %d days after" % (fell_day - 41))
	var person_before := int(r2.villains[o2]["person"])
	var o3 := ""
	var live_in_vacuum := 0
	for v: Dictionary in r2.villains.values():
		if v["id"] != o2 and int(v["since"]) > d0 + fell_day and int(v["since"]) < d0 + fell_day + VillainRoll.VACUUM_DAYS:
			live_in_vacuum += 1
	for id: String in r2.order:
		if id != o2 and VillainRoll.role_slot_of(String(r2.villains[id]["kind"])) == "outlaw" and int(r2.villains[id]["since"]) > d0 + fell_day:
			o3 = id
	_gate("VR5", live_in_vacuum == 0 and o3 != "" and o3 != o2 and int(r2.villains[o3]["person"]) != person_before and int(r2.villains[o3]["since"]) >= d0 + fell_day + VillainRoll.VACUUM_DAYS,
		"after the vacuum a new outlaw rises from another person", "%s since day %d" % [str(r2.villains.get(o3, {}).get("name", "")), int(r2.villains.get(o3, {}).get("since", 0)) - d0])

	# ---- VR6 determinism and save
	var ra := VillainRoll.new()
	var rb := VillainRoll.new()
	for rr: VillainRoll in [ra, rb]:
		rr.advance(snap)
		var oo := rr.live_of("outlaw")
		rr.act(0, oo, "talk")
		rr.act(1, oo, "pay")
		for k in range(1, 91):
			rr.advance(_snap_at(snap, d0 + k))
	_gate("VR6a", ra.digest() == rb.digest(), "same snapshots and acts, same villains", ra.digest().substr(0, 12))
	var rc := VillainRoll.new()
	var lr: Dictionary = rc.load_shared_dict(JSON.parse_string(JSON.stringify(ra.save_shared_dict())))
	for sl in [0, 1]:
		rc.from_dict(sl, JSON.parse_string(JSON.stringify(ra.to_dict(sl))))
	_gate("VR6b", bool(lr.get("ok", false)) and rc.digest() == ra.digest(), "save and load through JSON keeps every villain and grudge", lr.get("error", ""))
	for k in range(91, 121):
		ra.advance(_snap_at(snap, d0 + k))
		rc.advance(_snap_at(snap, d0 + k))
	_gate("VR6c", rc.digest() == ra.digest(), "and the loaded world lives on the same")

	# ---- VR7 hooks
	var rh := VillainRoll.new()
	rh.advance(snap)
	var oh := rh.live_of("outlaw")
	var w0 := 0.0
	for h: Dictionary in rh.hooks(0):
		if String(h["ref"]) == oh:
			w0 = float(h["weight"])
	rh.act(0, oh, "refuse")
	rh.act(0, oh, "leave")
	rh._grudge_add(0, oh, 2.0)
	var hk := {}
	for h: Dictionary in rh.hooks(0):
		if String(h["ref"]) == oh:
			hk = h
	_gate("VR7a", String(hk.get("kind", "")) == "highwaymen" and float(hk.get("weight", 0.0)) > w0 and String((hk.get("facts", {}) as Dictionary).get("chief", "")) == String(rh.villains[oh]["name"]),
		"a grudge sends highwaymen with the chief's name, and more of them", "%.2f -> %.2f %s" % [w0, float(hk.get("weight", 0.0)), str(hk.get("facts", {}))])
	var fb := float(rh.villains[oh]["followers"])
	rh.on_outcome(0, oh, "fight", {"won": true, "killed": 2})
	_gate("VR7b", float(rh.villains[oh]["followers"]) <= fb - 2.0 + 1e-6 and rh.grudge(0, oh) > 2.0, "a won fight on the road costs the band men and deepens the grudge",
		"%.1f -> %.1f" % [fb, float(rh.villains[oh]["followers"])])

	# ---- VR8 planted faults
	_gate("VR8a", not bool(refused.get("ok", true)) and String(refused.get("why", "")) == "no_evidence", "planted: expose without evidence is refused", refused)
	var calm := snap.duplicate(true)
	for n: Dictionary in calm["notables"]:
		if int(n["id"]) == ruler:
			var t: PackedInt32Array = n["traits"]
			t[VillainRoll.T_KIND] = 30
			t[VillainRoll.T_GREEDY] = -30
			n["traits"] = t
	(calm["settlements"][int(calm["home"])] as Dictionary)["unrest"] = 0.0
	var rk := VillainRoll.new()
	rk.advance(calm)
	_gate("VR8b", rk.live_of("tyrant") == "" and r.live_of("tyrant") != "", "planted: a kind ruler of a calm town is no tyrant")
	var bad: Dictionary = JSON.parse_string(JSON.stringify(ra.save_shared_dict()))
	(bad["villains"][String(bad["order"][0])] as Dictionary)["state"] = "dancing"
	var rbad := VillainRoll.new()
	_gate("VR8c", not bool(rbad.load_shared_dict(bad).get("ok", true)), "planted: a save with a bad state is refused")
	var rover := VillainRoll.new()
	rover.advance(snap)
	var ov := rover.live_of("outlaw")
	rover.villains[ov]["followers"] = float(rover.villains[ov]["cap"]) * 3.0
	rover.advance(_snap_at(snap, d0 + 1))
	_gate("VR8d", float(rover.villains[ov]["followers"]) <= float(rover.villains[ov]["cap"]), "planted: a band pushed over its cap is pulled back inside it",
		rover.villains[ov]["followers"])
	_end(s)


func _end(s: ValleySession) -> void:
	if s != null:
		s.release()
	print("VILLAIN ROLL: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
