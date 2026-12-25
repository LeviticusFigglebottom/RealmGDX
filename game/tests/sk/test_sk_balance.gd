extends SceneTree
## Cloud SK magic, the balance (docs/cloud/sk/MAGIC_CURVES.md): casters and fighters three hours into their lives, each
## with the levels, perks, coin, gear and spells he can have by then, meet the same foes on a bare field (sk_duel_rig.gd:
## the valley's own fight code, the valley's own foes, one player's habits for both). "Different, neither better."
##   BL0  a life is lived: every build has paid for what it carries out of what it earned, and every caster has his own
##        school's spell by the third hour
##   BL1  the same fight twice is the same fight
##   BL2  nobody is useless: each build wins its single fights; both sides win nearly all of theirs
##   BL3  the caster's ground: a man in mail and the dead cost him less blood than they cost a fighter
##   BL4  the fighter's ground: three at once fall to him sooner, the caster comes out of it with his Will gone, and a day of
##        three fights is over sooner for the fighter, leaves the caster without Will, and costs the fighter no more blood
##   BL5  neither is better: over the same fights the blood lost and the fights won lie close together
##   BL6  no school is always right and none is useless: no caster is the quickest everywhere, none needs too long for one man
##   BL7  what must cost, costs: Rot bites its own hand every cast; a mending touch is no cheaper than a bolt
##   BL8  planted: with the walked prices taken away the caster leaves the same three with Will in hand, and BL4 sees it
## Planted faults: SK_BALANCE="fault=<paths in data/magic/walked.json, comma between>" takes those rules out before the run:
## will fails BL7 and BL8 (nothing left to take away), bodies.schools.rot.bite_hp BL7, bodies.schools.earth.hurt BL5 and BL6; with a value
## it sets the rule: bodies.base.cone:60.0 fails BL4, bodies.known_bolt.damage_mult:0.15 BL6.
## The wide sweep, by argument: SK_BALANCE="hours=0,1,3,6,10;seeds=4;out=<file>" (builds=, fights=, from=, sees=, feet=,
## practice=live, walked=<another walked.json>, set=<path>:<value>|..., hear=1, serve=<directory of jobs>): one JSON line a
## fight, no gates; an hour and more. The tables of the document are these.
## Run: godot --headless --path game --script res://tests/sk/test_sk_balance.gd   (about eight minutes)

const Rig := preload("res://tests/sk/sk_duel_rig.gd")

## [build, fight, how many seeds]. Three at once and a day of fights swing the most (some 20 blood from seed to seed), so
## they are met five times, a duel three times, a man in mail twice. Eight seeds of each on next6 (2026-12-24): fighters
## lose 27 a fight and casters 17, a day costs 34 and 48. With one to three seeds this very balance came out red one time
## in three. Red here: run the wide sweep before believing it (docs/cloud/sk/MAGIC_CURVES.md).
const CARD := [
	["sword", "one", 3], ["sword", "three", 5], ["sword", "mail", 2], ["sword", "bones", 1], ["sword", "day", 5],
	["axe", "one", 3], ["axe", "three", 5], ["axe", "mail", 2], ["axe", "bones", 1], ["axe", "day", 5],
	["mace", "one", 3], ["mace", "three", 5], ["mace", "mail", 2], ["mace", "bones", 1], ["mace", "day", 5],
	["flame", "one", 3], ["flame", "three", 5], ["flame", "mail", 2], ["flame", "bones", 1], ["flame", "day", 5],
	["storm", "one", 3], ["storm", "three", 5], ["storm", "mail", 2], ["storm", "bones", 1], ["storm", "day", 5],
	["stone", "one", 3], ["stone", "three", 5], ["stone", "mail", 2], ["stone", "bones", 1],
	["frost", "one", 3], ["frost", "mail", 2], ["tide", "one", 3], ["tide", "mail", 2],
	["rot", "one", 3], ["rot", "mail", 2], ["sanctity", "one", 3], ["sanctity", "mail", 2], ["sanctity", "bones", 1],
]
const HOUR := 3.0
## A day's blood swings by 20 from seed to seed (80 fights, 2026-12-24), so the means of 15 and 10 fights lie 6 to 8 apart by chance
## alone; with a plain "less than" this gate was red on 44 against 44 while eight seeds said 43 against 48. It asks the blood within
## that error, and beside it two things that do not swing: the caster takes a third longer over his day, and ends it with his Will gone.
const DAY_ERR := 6.5
const OWN := {"flame": "heat", "frost": "cold", "storm": "charge", "tide": "water", "stone": "earth", "rot": "rot", "sanctity": "sanctity"}

var opt := {}
var rig: Rig
var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _opts(text: String) -> Dictionary:
	var out := {}
	for kv: String in text.strip_edges().split(";", false):
		out[kv.get_slice("=", 0)] = kv.get_slice("=", 1)
	return out


func _run() -> void:
	opt = _opts(OS.get_environment("SK_BALANCE"))
	rig = Rig.new()
	var err: String = await rig.setup(self, float(opt.get("k", "100")))
	if err != "":
		_gate("BL0", false, "the field stands", err)
		quit(1)
		return
	if opt.has("serve"):
		await _serve(String(opt.serve))
	elif opt.has("hours"):
		await _sweep()
	else:
		await _gates()
		print("sk_balance: %d checks, %d failed" % [checks, fails])
	rig.close()
	quit(1 if fails > 0 else 0)


# ------------------------------------------------------------------ the gates

static func _mean(rows: Array, key: String) -> float:
	var s := 0.0
	for r: Dictionary in rows:
		s += float(r[key])
	return s / maxf(1.0, rows.size())


func _gates() -> void:
	for rule: String in String(opt.get("fault", "")).split(",", false):
		var d := SpellCraft.rules()
		var parts := rule.get_slice(":", 0).split(".")
		for i in parts.size() - 1:
			d = d.get(parts[i], {})
		var there := d.erase(parts[-1])
		if rule.contains(":"):
			d[parts[-1]] = str_to_var(rule.get_slice(":", 1))
		print("planted fault: %s (the rule was there: %s)" % [rule, there])
	var got: Array[Dictionary] = []
	var lives := {}
	var last := ""
	for row: Array in CARD:
		var b := String(row[0])
		if b != last:
			lives[b] = rig.become(b, HOUR)
			lives[b]["own"] = _own_spell(b)
			last = b
		for s in int(row[2]):
			var r: Dictionary = await rig.fight(String(row[1]), s + 1)
			r.merge({"b": b, "f": String(row[1]), "fighter": b in Rig.FIGHTERS})
			got.append(r)
	var broke: Array = lives.keys().filter(func(b: String) -> bool: return int(lives[b].spent) > int(lives[b].earned) or int(lives[b].spent) <= 0 or not bool(lives[b].own))
	_gate("BL0", broke.is_empty() and lives.size() == 10, "three hours of a life pay for what each carries", "%s; %s" % [broke, _lives_line(lives)])

	rig.become("flame", HOUR)
	await rig.fight("one", 5)                        # (his body has moved: the first fight of a life starts from another pose)
	var a: Dictionary = await rig.fight("one", 5)
	var b2: Dictionary = await rig.fight("one", 5)
	_gate("BL1", absf(a.t - b2.t) < 0.1 and absf(a.lost - b2.lost) < 0.1 and str(a.casts) == str(b2.casts), "the same fight twice is the same fight",
		"%.2f s %.1f lost, %.2f s %.1f lost" % [a.t, a.lost, b2.t, b2.lost])

	var weak: Array = []
	for b: String in lives:
		var alone := got.filter(func(r: Dictionary) -> bool: return r.b == b and r.f in ["one", "mail"])
		if not alone.all(func(r: Dictionary) -> bool: return bool(r.win)):
			weak.append(b)
	var side := func(fighter: bool, fights: Array) -> Array: return got.filter(func(r: Dictionary) -> bool: return bool(r.fighter) == fighter and r.f in fights)
	var every := ["one", "three", "mail", "bones", "day"]
	var won := [_mean(side.call(true, every), "win"), _mean(side.call(false, every), "win")]
	_gate("BL2", weak.is_empty() and won[0] >= 0.85 and won[1] >= 0.85, "nobody is useless", "single fights lost by %s; fighters won %.0f%%, casters %.0f%%" % [weak, won[0] * 100.0, won[1] * 100.0])

	var ground := ["mail", "bones"]
	var gf := _mean(side.call(true, ground), "lost")
	var gc := _mean(side.call(false, ground), "lost")
	_gate("BL3", gc < gf - 2.0, "mail and the dead are the caster's ground", "blood lost: fighters %.0f, casters %.0f" % [gf, gc])

	var ft := side.call(true, ["three"]) as Array
	var ct := side.call(false, ["three"]) as Array
	var fd := side.call(true, ["day"]) as Array
	var cd := side.call(false, ["day"]) as Array
	_gate("BL4", _mean(ft, "t") < 0.75 * _mean(ct, "t") and _mean(ct, "will") < 0.0 \
		and _mean(fd, "t") < 0.75 * _mean(cd, "t") and _mean(cd, "will") < 0.0 and _mean(fd, "lost") < _mean(cd, "lost") + DAY_ERR, "three at once, and a day of fights, are the fighter's ground",
		"three: %.0f s against %.0f s, the casters' Will at the end %.2f of the pool; a day: %.0f s against %.0f s, his Will %.2f, blood %.0f against %.0f" % [_mean(ft, "t"), _mean(ct, "t"), _mean(ct, "will"), _mean(fd, "t"), _mean(cd, "t"), _mean(cd, "will"), _mean(fd, "lost"), _mean(cd, "lost")])

	# (the same fights for three of each side: the four schools met by one man only are BL6's)
	var three := ["flame", "storm", "stone"]
	var ca := got.filter(func(r: Dictionary) -> bool: return r.b in three)
	var fa := side.call(true, every) as Array
	var by := func(rows: Array) -> float: return every.reduce(func(s: float, f: String) -> float: return s + _mean(rows.filter(func(r: Dictionary) -> bool: return r.f == f), "lost") / every.size(), 0.0)
	var lf: float = by.call(fa)
	var lc: float = by.call(ca)
	_gate("BL5", absf(lf - lc) <= 12.0 and absf(_mean(fa, "win") - _mean(ca, "win")) <= 0.15, "neither is better over the same fights",
		"blood lost a fight: fighters %.0f, casters %.0f; won %.0f%% and %.0f%%" % [lf, lc, _mean(fa, "win") * 100.0, _mean(ca, "win") * 100.0])

	var firsts := {}
	var slow: Array = []
	for f: String in ["one", "mail"]:
		var best := ""
		var bt := INF
		for b: String in OWN:
			var t := _mean(got.filter(func(r: Dictionary) -> bool: return r.b == b and r.f == f), "t")
			if t < bt:
				bt = t
				best = b
			if t > 20.0:  # the slowest of them takes 13 s, the quickest 5
				slow.append("%s %s %.0f s" % [b, f, t])
		firsts[f] = best
	for b: String in ["flame", "stone", "storm", "sanctity"]:
		var dead := _mean(got.filter(func(r: Dictionary) -> bool: return r.b == b and r.f == "bones"), "t")
		if not firsts.has("bones") or dead < float(firsts.bones[1]):
			firsts["bones"] = [b, dead]
	firsts["bones"] = firsts.bones[0]
	var crowd := {}
	for b: String in three:
		crowd[b] = _mean(got.filter(func(r: Dictionary) -> bool: return r.b == b and r.f == "three"), "lost")
	firsts["three"] = three.reduce(func(x: String, y: String) -> String: return x if crowd[x] <= crowd[y] else y)
	var names := {}
	for f: String in firsts:
		names[firsts[f]] = true
	_gate("BL6", slow.is_empty() and names.size() >= 2, "no school is always right and none is useless", "first at each: %s; too slow: %s" % [firsts, slow])

	var rot := got.filter(func(r: Dictionary) -> bool: return r.b == "rot")
	var bites := 0
	var bitten := true
	for r: Dictionary in rot:
		var n := 0
		for k: String in r.casts:
			n += int(r.casts[k]) if k.begins_with("rot") else 0
		bites += n
		bitten = bitten and n > 0 and float(r.lost) >= 5.0 * n
	var mend := SpellCraft.will_cost("sanctity", "touch")
	var bolt := SpellCraft.will_cost("heat", "bolt")
	_gate("BL7", bitten and mend > 0.0 and mend >= bolt * 0.8, "what must cost, costs", "%d Rot casts, blood %.0f and %.0f; a mending touch %.0f Will, a Flame bolt %.0f" % [
		bites, rot[0].lost, rot[1].lost, mend, bolt])

	var had: Variant = SpellCraft.rules().get("will", null)
	SpellCraft.rules().erase("will")
	rig.become("flame", 0.0)
	var free: Dictionary = await rig.fight("three", 1)
	if had != null:
		SpellCraft.rules()["will"] = had
	rig.become("flame", 0.0)
	var paid: Dictionary = await rig.fight("three", 1)
	_gate("BL8", float(free.will) > 0.2 and float(paid.will) < 0.0, "planted: without the walked prices three outlaws do not empty him", "Will at the end: free %.2f, paid %.2f" % [free.will, paid.will])
	_table(got)


func _own_spell(b: String) -> bool:
	return b in Rig.FIGHTERS or rig.craft.bridge().spellbook_of(Rig.SLOT).any(func(r: Dictionary) -> bool: return String(r.substance) == String(OWN[b]))


func _lives_line(lives: Dictionary) -> String:
	return ", ".join(lives.keys().map(func(b: String) -> String: return "%s %d of %d cp, level %d" % [b, lives[b].spent, lives[b].earned, lives[b].level]))


func _table(got: Array[Dictionary]) -> void:
	print("| build | fight | won | seconds | blood lost | Will left |")
	print("| --- | --- | --- | --- | --- | --- |")
	var seen := {}
	for r: Dictionary in got:
		seen[[r.b, r.f]] = true
	for k: Array in seen:
		var rows := got.filter(func(r: Dictionary) -> bool: return r.b == k[0] and r.f == k[1])
		print("| %s | %s | %d/%d | %.0f | %.0f | %.2f |" % [k[0], k[1], rows.filter(func(r: Dictionary) -> bool: return bool(r.win)).size(), rows.size(), _mean(rows, "t"), _mean(rows, "lost"), _mean(rows, "will")])


# ------------------------------------------------------------------ the wide sweep

func _list(key: String, all: Array) -> Array:
	return Array((opt[key] as String).split(",")) if opt.has(key) else all


## Takes one job after another out of a directory (a file holding the options), until there has been none for a while.
func _serve(dir: String) -> void:
	var idle := 0
	while idle < 1500:
		var jobs := Array(DirAccess.get_files_at(dir)).filter(func(f: String) -> bool: return f.ends_with(".job"))
		jobs.sort()
		if jobs.is_empty():
			idle += 1
			OS.delay_msec(1000)
			await process_frame
			continue
		idle = 0
		opt = _opts(FileAccess.get_file_as_string(dir + "/" + String(jobs[0])))
		DirAccess.remove_absolute(dir + "/" + String(jobs[0]))
		await _sweep()


func _sweep() -> void:
	SpellCraft._rules = JSON.parse_string(FileAccess.get_file_as_string(opt.get("walked", ProjectSettings.globalize_path("res://").path_join("../data/magic/walked.json"))))
	for kv: String in String(opt.get("set", "")).split("|", false):       # set=will.forms.bolt:9|bodies.known_bolt.poise:10
		var d := SpellCraft.rules()
		var parts := kv.get_slice(":", 0).split(".")
		for i in parts.size() - 1:
			d = d[parts[i]]
		d[parts[-1]] = str_to_var(kv.get_slice(":", 1))
	rig.hear = opt.has("hear")
	rig.live_caps = opt.get("practice", "") == "live"
	var out := FileAccess.open(opt.out, FileAccess.WRITE) if opt.has("out") else null
	var style := {}
	for k: String in ["sees", "feet"]:
		if opt.has(k):
			style[k] = float(opt[k])
	for h: String in _list("hours", []):
		for b: String in _list("builds", Rig.FIGHTERS + Rig.CASTERS):
			_tell(out, {"life": rig.become(b, float(h)), "h": float(h), "b": b})
			for f: String in _list("fights", Rig.FIGHT_IDS):
				for s in int(opt.get("seeds", "4")):
					var t0 := Time.get_ticks_msec()
					var r: Dictionary = await rig.fight(f, s + int(opt.get("from", "1")), style)
					r.merge({"h": float(h), "b": b, "f": f, "s": s, "ms": Time.get_ticks_msec() - t0})
					_tell(out, r)
	_tell(out, {"done": true, "cost_us": rig.cost})


func _tell(out: FileAccess, d: Dictionary) -> void:
	if out == null:
		print(JSON.stringify(d))
	else:
		out.store_line(JSON.stringify(d))
		out.flush()
