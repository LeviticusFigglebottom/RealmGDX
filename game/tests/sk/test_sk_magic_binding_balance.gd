extends SceneTree
## Cloud SK magic, what a spell bound to a blade is worth (docs/cloud/sk/MAGIC.md): the duel bench (sk_duel_rig.gd: the
## valley's own fight code and foes, one player's habits), fighters three hours into their lives, with their weapon bare and
## with each school bound in it, fresh at the first blow and not filled again within a sequence.
##   XB0  a binding is worth having: over the sequence each school's best weapon does better than bare (Tide aside: it only
##        readies a body for the next spell, which no fighter here casts; test_sk_magic_binding_rules SB4)
##   XB1  and no more than about a fifth: seconds to win and health lost, all weapons together, against the same fights bare
##   XB2  the caster keeps his own ground: against mail and the dead he still loses less blood than any bound blade, and one
##        cast of his own Touch does more than one bound blow lays
##   XB3  planted: with bodies.blow.raw at 40 the same fights break XB1's bound
## Seeds: `SK_BIND="seeds=2;builds=sword,axe;schools=heat"` for a wider or a narrower look (no gates then).
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_binding_balance.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const Rig := preload("res://tests/sk/sk_duel_rig.gd")
const HOUR := 3.0
const SEQ := [["day", 2], ["three", 1], ["mail", 1], ["bones", 1]]
const FIFTH := 1.22                               # (a fifth, and the bench's own noise of a few seeds)

var checks := 0
var fails := 0
var rig: Rig


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## One life through the sequence with `school` in the weapon ("" bare): {t, left (health left, of 100, a fight), won, of, ground}
func _seq(build: String, school: String, seeds: int) -> Dictionary:
	rig.binding = school
	var out := {"t": 0.0, "left": 0.0, "won": 0, "of": 0, "ground": 0.0, "spent": 0}
	for f: Array in SEQ:
		for s in int(f[1]) * seeds:
			var r: Dictionary = await rig.fight(String(f[0]), s + 1)
			out.t += float(r.t)
			out.left += 100.0 - float(r.lost)
			out.won += int(r.win)
			out.of += 1
			out.spent += int(SpellBinding.rules().charges) - int(r.bound) if school != "" else 0
			if f[0] in ["mail", "bones"]:
				out.ground += float(r.lost) / (2.0 * int(f[1]) * seeds)
	return out


static func _sum(rows: Array, key: String) -> float:
	return rows.reduce(func(s: float, r: Dictionary) -> float: return s + float(r[key]), 0.0)


func _run() -> void:
	var opt := {}
	for kv: String in OS.get_environment("SK_BIND").split(";", false):
		opt[kv.get_slice("=", 0)] = kv.get_slice("=", 1)
	J.plant()                                          # (SK_MAGIC_FAULT, to try a number)
	rig = Rig.new()
	var err: String = await rig.setup(self)
	if err != "":
		_gate("XB0", false, "the field stands", err)
		quit(1)
		return
	var seeds := int(opt.get("seeds", "1"))
	var builds := Array(String(opt.get("builds", "sword,axe,spear,mace")).split(","))
	var schools := Array(String(opt.get("schools", "heat,cold,water,earth,rot,sanctity")).split(","))
	var rows := {}
	for b: String in builds:
		rig.binding = ""
		rig.become(b, HOUR)
		rows[b] = {}
		for sc: String in [""] + schools:
			rows[b][sc] = await _seq(b, sc, seeds)
			print("  %s %s %s" % [b, sc if sc != "" else "bare", rows[b][sc]])
	var all := func(sc: String) -> Array: return builds.map(func(b: String) -> Dictionary: return rows[b][sc])
	var bare: Array = all.call("")
	print("| bound | won | seconds | health left a fight | quicker | healthier | blows spent a fight |\n| --- | --- | --- | --- | --- | --- | --- |")
	var worth := {}
	for sc: String in [""] + schools:
		var r: Array = all.call(sc)
		var n := _sum(r, "of")
		worth[sc] = [_sum(bare, "t") / _sum(r, "t"), _sum(r, "left") / maxf(1.0, _sum(bare, "left")), _sum(r, "won"), _sum(r, "ground") / builds.size()]
		print("| %s | %d/%d | %.0f | %.0f | x%.2f | x%.2f | %.1f |" % [sc if sc != "" else "bare", worth[sc][2], n, _sum(r, "t") / n, _sum(r, "left") / n, worth[sc][0], worth[sc][1], _sum(r, "spent") / n])
	if not opt.is_empty():
		rig.close()
		quit(0)
		return
	var dull := schools.filter(func(sc: String) -> bool: return sc != "water" and not builds.any(func(b: String) -> bool:
		return float(rows[b][sc].t) < float(rows[b][""].t) or float(rows[b][sc].left) > float(rows[b][""].left)))
	_gate("XB0", dull.is_empty(), "every school is worth its iron to somebody", "none for %s" % str(dull))
	var over := schools.filter(func(sc: String) -> bool: return sqrt(float(worth[sc][0]) * float(worth[sc][1])) > FIFTH)
	_gate("XB1", over.is_empty(), "a bound blade is better by a fifth at most", "over: %s" % str(over))

	rig.binding = ""
	var ground := 0.0
	for b: String in ["flame", "storm", "stone"]:
		rig.become(b, HOUR)
		ground += (await _ground(b)) / 3.0
	var least := INF
	for sc: String in schools:
		least = minf(least, float(worth[sc][3]))
	var rule := SpellField.rules()
	var touch := float(rule.base.touch)
	_gate("XB2", ground < least and float(rule.blow.raw) * 3.0 < touch, "mail and the dead stay the caster's ground, his own Touch the stronger", "blood lost: casters %.0f, the best bound blade %.0f; a Touch %.0f, a bound blow %.0f" % [ground, least, touch, rule.blow.raw])

	var had: Variant = rule.blow.raw
	rule.blow["raw"] = 40.0
	rig.become("sword", HOUR)
	var broke := await _seq("sword", "heat", 1)
	rule.blow["raw"] = had
	var w := sqrt(float(rows["sword"][""].t) / float(broke.t) * float(broke.left) / maxf(1.0, float(rows["sword"][""].left)))
	_gate("XB3", w > FIFTH, "planted: a blow of 40 is seen", "x%.2f" % w)
	print("sk_magic_binding_balance: %d checks, %d failed" % [checks, fails])
	rig.close()
	quit(1 if fails > 0 else 0)


func _ground(_b: String) -> float:
	var out := 0.0
	for f: String in ["mail", "bones"]:
		out += float((await rig.fight(f, 1)).lost) / 2.0
	return out
