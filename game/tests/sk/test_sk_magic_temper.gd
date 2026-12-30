extends SceneTree
## Cloud SK magic, spec G121 (docs/cloud/sk/MAGIC.md "Foes by the same rules"), the rules, without a valley: a hedge-caster's
## own temper and the realm's law weigh who of the band bears the staff, what he has and whether he throws it. The meeting
## itself is test_sk_magic_temper_live.gd.
##   MT1  a cruel, hot man casts first; a middling one holds it back; a kind, calm one refuses by nature; one the law stays
##        refuses for the law's sake (planted: a draw that asks nobody has all four cast first)
##   MT2  the harder the law, the fewer cast first and the more refuse; a man of honour breaks no law, and none is broken
##        where magic is free (planted: the same draw knows no law)
##   MT3  where only heat is free, the pair with heat to throw far is met oftener than where one law holds for all
##   MT4  the first of the band, who speaks, never bears the staff; the others all may; he who bears it is worse than his
##        fellows on the whole; the same seed gives the same man, spells and mind; a seat named by a save is kept
##   MT5  at ten metres the first casts, the second waits, and casts once hurt; the third comes with the staff, hurt or not
##   MT6  every line stands in both themes, with a name in it
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_temper.gd

const SEED := 11
const ONE := ["licensed", "feared", "free", "banned"]

var checks := 0
var fails := 0
var fs: Dictionary


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _law(regime: String, but: Dictionary = {}) -> Dictionary:
	return {"heat": regime, "cold": regime, "charge": regime}.merged(but, true)


## Of `n` bands of four under `law`: how many casters of each mind, and how many whose far spell is heat.
func _bands(law: Dictionary, n := 600) -> Dictionary:
	var out := {"first": 0, "holds": 0, "refuses": 0, "heat": 0, "seats": {}}
	for key in n:
		var one := FoeCaster.of_band(fs.caster, _whos(key), key, SEED, {}, law)
		var c := one.caster as FoeCaster
		out[c.stance()] += 1
		out.heat += int(String(c.spells[0].school) == "heat")
		out.seats[int(one.at)] = int(out.seats.get(int(one.at), 0)) + 1
	return out


static func _whos(key: int) -> Array:
	return range(4).map(func(i: int) -> int: return SEED * 131 + key * 17 + i)


func _run() -> void:
	fs = (WildEncounterDirector.doc().kinds as Dictionary).highwaymen.fighters
	var judge := M9CasterLawMorph.new()
	var men := {"cruel": {"kind": -70, "hot": 60, "bold": 30}, "middling": {"kind": -20, "hot": 10}, "kind": {"kind": 60, "hot": -50}, "stayed": {"kind": -10, "hot": 0}}
	var laws := {"cruel": "licensed", "middling": "licensed", "kind": "free", "stayed": "feared"}
	var minds := func() -> Array:
		return men.keys().map(func(k: String) -> String:
			var s := FoeCaster.stance_of(judge, men[k], "heat", laws[k])
			return "%s:%s" % [s.do, s.why])
	var got: Array = minds.call()
	FoeCaster.planted_blind = true
	var blind: Array = minds.call()
	FoeCaster.planted_blind = false
	_gate("MT1", got == ["first:", "holds:nature", "refuses:nature", "refuses:law"] and blind == ["first:", "first:", "first:", "first:"],
		"by nature and by law: one casts, one holds back, two refuse", "%s; planted %s" % [got, blind])

	var by := {}
	for r: String in ONE:
		by[r] = _bands(_law(r))
	FoeCaster.planted_blind = true
	var b_free := _bands(_law("free"))
	var b_ban := _bands(_law("banned"))
	FoeCaster.planted_blind = false
	var honour := {"kind": -80, "hot": 80, "bold": 80, "honest": 60, "loyal": 50}
	var upright := [String(FoeCaster.stance_of(judge, honour, "heat", "licensed").do), String(FoeCaster.stance_of(judge, honour, "heat", "free").do)]
	_gate("MT2", by.free.first > by.licensed.first and by.licensed.first > by.feared.first and by.banned.first == 0 and by.free.refuses < by.licensed.refuses
		and by.licensed.refuses < by.feared.refuses and mini(by.licensed.first, mini(by.licensed.holds, by.licensed.refuses)) > 90 and upright == ["refuses", "first"]
		and b_free.first == 600 and b_ban.first == 600, "a harder law stays more hands, and all three are met in a licensed realm",
		"of 600: %s; a man of honour %s; planted %d and %d" % [ONE.map(func(r: String) -> String: return "%s %d/%d/%d" % [r, by[r].first, by[r].holds, by[r].refuses]), upright, b_free.first, b_ban.first])

	var hot := _bands(_law("feared", {"heat": "free"}))
	_gate("MT3", hot.heat > by.licensed.heat + 60 and by.licensed.heat > 100, "he has what the law lets him dare", "heat to throw far: %d where only heat is free, %d where all are licensed" % [hot.heat, by.licensed.heat])

	var seats: Dictionary = by.licensed.seats
	var worse := 0.0
	var same := true
	var kept := true
	for key in 200:
		var one := FoeCaster.of_band(fs.caster, _whos(key), key, SEED, {}, _law("licensed"))
		var two := FoeCaster.of_band(fs.caster, _whos(key), key, SEED, {}, _law("licensed"))
		var c := one.caster as FoeCaster
		var d := two.caster as FoeCaster
		same = same and one.at == two.at and str(c.temper) == str(d.temper) and str(c.spells) == str(d.spells) and str(c.stances) == str(d.stances)
		for i in 3:
			worse += float(c.temper.kind) - float(FoeCaster.temper_of("outlaw_caster", _whos(key)[1 + i], SEED).kind) / 1.0
		var seat := 1 + key % 3
		var held := FoeCaster.of_band(fs.caster, _whos(key), key, SEED, {}, _law("licensed"), seat)
		kept = kept and int(held.at) == seat and str((held.caster as FoeCaster).temper) == str(FoeCaster.temper_of("outlaw_caster", _whos(key)[seat], SEED))
	_gate("MT4", not seats.has(0) and seats.size() == 3 and int(seats.values().min()) > 100 and worse / 600.0 < -4.0 and same and kept, "one of the others bears the staff, likelier the crueller; the same seed the same man",
		"seats %s, kinder than his fellows by %.1f, same %s, a save's seat kept %s" % [seats, worse / 600.0, same, kept])

	var acts := {}
	for want: String in ["first", "holds", "refuses"]:
		for key in 600:
			var c := FoeCaster.of_band(fs.caster, _whos(key), key, SEED, {}, _law("licensed")).caster as FoeCaster
			if c.stance() != want or (want != "refuses" and not c.stances.values().all(func(s: Dictionary) -> bool: return s.do == want)):
				continue
			var calm := String(c.decide(10.0, true, true)["do"])
			var near := String(c.decide(1.5, true, true)["do"])
			c.roused = true
			acts[want] = [calm, near, String(c.decide(10.0, true, true)["do"])]
			break
	_gate("MT5", acts == {"first": ["cast", "cast", "cast"], "holds": ["wait", "strike", "cast"], "refuses": ["strike", "strike", "strike"]},
		"one casts, one waits till he is hurt, one comes with the staff", "[at ten metres, at arm's length, hurt] %s" % acts)

	var lack: Array = []
	for theme: String in ["fantasy", "prehistoric"]:
		var w: Dictionary = (DataRoot.load_json("themes/%s/magic/walked.json" % theme) as Dictionary).foes
		for path: Array in [["holds", "nature"], ["holds", "law"], ["refuses", "nature"], ["refuses", "law"], ["roused"]]:
			var x: Variant = w
			for p: String in path:
				x = (x as Dictionary).get(p, "") if x is Dictionary else ""
			if not (x is String) or not String(x).contains("{name}") or String(x).length() > 110:
				lack.append([theme, path])
	_gate("MT6", lack.is_empty(), "every line is there, short, in both themes", str(lack))
	print("sk_magic_temper: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 6 else 0)
