extends SceneTree
## Cloud SK, 30 December: a spell cast in the street is seen and answered (StreetEyes). From New Journey with a sword and a staff.
## Seeded, said here: Elements and Mysteries at 12, four spells written, Will filled before a cast, the hour is ten, dry weather.
##   SE0  New Journey; four spells in the book; people about the square
##   SE1  the rules alone (StreetEyes.answer): feared and near they run, the bold start back; a harmful one near starts them; a harmless
##        one is looked at; in the yard nobody minds
##   SE2  the ring of Tide's water (free here) before their eyes: some walk up to look, no more than three, and go back to their day
##   SE3  Flame past them, by licence here: who stands near starts back out of its way
##   SE4  Rot, banned here: they run
##   SE5  after four shows in a day nobody comes to look; tomorrow they do
##   SE6  the town's own law: a town of the wellfolk fears Storm where Belorgard licenses it. PLANTED: planted_one_law
##   SE8  a cast taken for a wound that meets nobody is judged by the law a moment later. PLANTED: planted_no_second
##   SE7  PLANTED: with planted_blind the same casts move nobody, as until 30 December
## Run: godot --headless --path game --script res://tests/sk/test_sk_street_eyes.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var fails := 0
var checks := 0
var v: LivingValley = null
var tf: TownFighters = null
var res: ValleyResidents = null
var names := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog: past 900 s")
		quit(2))
	_run.call_deferred()


func ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += int(not good)
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, str(detail).left(600)])


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


## Where the most people out of doors stand within `far` of him and none nearer than `near`, with their eyes on it.
func _spot(near: float, far: float) -> Vector3:
	var pr := v._deeds_presenter()
	var obs: Array = pr.observers().filter(func(o: Dictionary) -> bool: return res.agent(String(o.key)) != null and not tf._is_guard(res.agent(String(o.key))))
	var best := Vector3.INF
	var most := 0
	for ix in range(-14, 15):
		for iz in range(-14, 15):
			var p := LJ.ground(v, Vector3(ix * 2.0, 0.0, iz * 2.0))
			if MagicLaw.in_yard(v, p) or (res.nav != null and res.nav.box_index_at(Vector2(p.x, p.z), 0.5) >= 0) or StreetEyes._by(v, p, ["shrine"]):
				continue
			var n := 0
			for o: Dictionary in obs:
				var d := (o["pos"] as Vector3).distance_to(p + Vector3.UP * 1.5)
				if d < near - 0.8:
					n -= 3
				elif d < far and pr._los(o["pos"], p + Vector3.UP * 1.3):
					n += 1
			if n > most:
				most = n
				best = p
	return best


## `beside`: somebody he steps up to at the last moment, wherever they have gone meanwhile, 2.6 m off, and casts past them.
func _cast(spell: String, at: Vector3, to: Vector3, beside: ValleyResidents.Agent = null) -> Dictionary:
	ValleyLaw.of(v.session).answer_all(0)
	if v._deeds_presenter().is_card_open():
		v._deeds_presenter().close_card()
	StreetEyes.of(v)._again.clear()
	StreetEyes.of(v).last = {}
	LJ.stand(v, at, to)
	await _physics(4)
	await J.staff(self, v)
	var there := await J.ready(self, v, names.get(spell, spell))
	J.fill(v)
	if beside != null:
		at = _by(beside)
		to = at + (at - beside.pos).normalized() * 6.0 + Vector3.UP
		LJ.stand(v, at, to)
		off0 = beside.pos.distance_to(at)
	await J.look(self, v, to)
	var r := await J.cast(self, v, 5000)
	var out := StreetEyes.of(v).last.duplicate(true)
	from0 = at
	out["cast"] = [there, r.get("ok"), ValleyMagicLife.of(v).last_law.get("what")]
	return out


func _clear_of_all(p: Vector3, x: ValleyResidents.Agent) -> bool:
	var way := (p - x.pos).normalized()
	way.y = 0.0
	for a: ValleyResidents.Agent in res.agents:
		var to := a.pos - p
		to.y = 0.0
		if a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and to.length() < 6.5 and (to.length() < 1.0 or to.normalized().dot(way) > 0.5):
			return false
	return true


var off0 := 0.0
var from0 := Vector3.ZERO


## Free ground 2.6 m from them, in their sight, from where a fan past them meets nobody (it caught a third one now and then: that is a
## wound and TownFighters' alarm, and the street has nothing to say to it; INTERFACE, 30 December).
func _by(x: ValleyResidents.Agent) -> Vector3:
	for k in 16:
		var p := LJ.ground(v, x.pos + Vector3(sin(k * TAU / 16.0), 0.0, cos(k * TAU / 16.0)) * 2.6)
		if v._deeds_presenter()._los(x.pos + Vector3.UP * 1.6, p + Vector3.UP * 1.3) and (res.nav == null or res.nav.box_index_at(Vector2(p.x, p.z), 0.5) < 0) and _clear_of_all(p, x):
			return p
	return Vector3.INF


func _settle() -> void:
	for e: int in tf.runs.keys():
		var x: ValleyResidents.Agent = tf.runs[e]["a"]
		tf.runs.erase(e)
		res.back_to_day(x)
	await _physics(4)


func _run() -> void:
	var ans := [StreetEyes.answer("banned", true, 6.0, 0), StreetEyes.answer("feared", false, 3.0, 60), StreetEyes.answer("licensed", true, 3.0, 0), StreetEyes.answer("licensed", true, 3.0, -50),
		StreetEyes.answer("free", false, 8.0, 0), StreetEyes.answer("licensed", true, 3.0, 0, true), StreetEyes.answer("free", false, 40.0, 0), StreetEyes.answer("banned", true, 30.0, 0)]
	ok("SE1", ans == ["flee", "back", "back", "flee", "look", "", "", ""], "who does what", ans)
	var j: Dictionary = await J.begin(self, "sk_street_eyes")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		ok("SE0", false, "the journey opens", j.get("error"))
		quit(1)
		return
	await _physics(20)
	tf = v.town_fighters()
	res = v.ai_director.residents
	v.ai_director.set_hour(10.0)
	LJ.dry_sky(v)
	J.grant(v, 12, 400, ["heat", "water", "rot", "sanctity"], ["aura", "cone"])
	var c := ValleyMagicLife.craft(v)
	for w: Array in [["water", "aura"], ["heat", "cone"], ["rot", "cone"], ["sanctity", "aura"]]:
		var r := c.write(v.local_slot, w[0], w[1])
		if bool(r.get("ok", false)):
			names["%s %s" % w] = ValleyMagicLife.spell_name(r["recipe"])
		else:
			print("INFO not written: %s" % str(r).left(200))
	await _physics(240)
	var far := _spot(4.5, 13.0)
	ok("SE0", names.size() == 4 and far != Vector3.INF, "the book is written, people are about", [names, far])

	var d := await _cast("water aura", far, far + Vector3(0.0, 1.2, 4.0))
	var who: Array = d.get("look", [])
	var before := {}
	for k: String in who:
		before[k] = Vector2(res.agent(k).pos.x, res.agent(k).pos.z).distance_to(Vector2(far.x, far.z))
	await _physics(240)
	var came := who.filter(func(k: String) -> bool: return Vector2(res.agent(k).pos.x, res.agent(k).pos.z).distance_to(Vector2(far.x, far.z)) < maxf(4.6, float(before[k]) - 1.5))
	ok("SE2", who.size() >= 1 and who.size() <= 3 and came.size() >= 1 and not (d.said as Array).is_empty(), "some come up to look", [d, before, came])
	await _physics(900)
	ok("SE2", who.all(func(k: String) -> bool: return not tf.runs.has(res.agent(k).eid)), "... and go back to their day", tf.runs.size())

	await _settle()
	var near := Vector3.INF
	var a: ValleyResidents.Agent = null
	for x: ValleyResidents.Agent in res.agents:
		if x.age != "child" and x.phase == ValleyResidents.PH_AT and not x.hidden_as_duelist and not res.external_hold.has(x.eid) and not tf._is_guard(x) \
				and not MagicLaw.in_yard(v, x.pos) and tf._pid(x) != 0 and not StreetEyes._by(v, x.pos, ["shrine"]):
			near = _by(x)
			a = x if near != Vector3.INF else null
		if a != null:
			break
	if a != null:
		var past := near + (near - a.pos).normalized() * 6.0 + Vector3.UP
		StreetEyes.planted_blind = true
		var blind := await _cast("heat cone", near, past, a)
		var moved := tf.runs.size()
		StreetEyes.planted_blind = false
		ok("SE7", (blind.get("back", []) as Array).is_empty() and (blind.get("fled", []) as Array).is_empty() and moved == 0, "PLANTED: as it was, nobody takes notice", [blind, moved])
		await _settle()
		d = await _cast("heat cone", near, past, a)
		await _physics(60)
		ok("SE3", a.key in (d.back as Array) + (d.fled as Array) and a.pos.distance_to(from0) > off0 + 0.8 and String(d.mood) == "licensed", "Flame beside them: they start back", [a.key, off0, a.pos.distance_to(from0), d])
		await _settle()
		d = await _cast("rot cone", near, past, a)
		await _physics(150)
		ok("SE4", String(d.mood) == "banned" and not (d.fled as Array).is_empty(), "Rot before their eyes: they run", [a.key, off0, a.pos.distance_to(from0), d])
	else:
		ok("SE3", false, "somebody stands where one can stand by them")

	await _settle()
	var after: Array = []
	for planted: bool in [true, false]:
		StreetEyes.planted_no_second = planted
		near = _spot(2.0, 12.0)
		LJ.stand(v, near, near + Vector3(0.0, 0.0, 5.0))
		await _physics(4)
		c._st(v.local_slot)["warned"] = true
		ValleyMagicLife.of(v).last_law = {"what": "harm"}
		StreetEyes.of(v)._again.clear()
		StreetEyes.of(v).taken_for_harm(v, v.local_slot, ValleyMagicLife.plain_recipe("heat", "bolt"), near + Vector3.UP * 1.3, near + Vector3.UP * 30.0, {}, tf.came_to_them)
		await _physics(130)
		after.append(ValleyMagicLife.of(v).last_law.get("what"))
	StreetEyes.planted_no_second = false
	ok("SE8", after[0] == "harm" and after[1] in ["warned", "charged", "unseen"], "a cast that met nobody is a cast, and the law's", after)

	await _settle()
	await _physics(200)
	var shows: Array = []
	for _i in 5:
		await _settle()
		far = _spot(4.5, 13.0)
		d = await _cast("water aura", far, far + Vector3(0.0, 1.2, 4.0))
		shows.append((d.get("look", []) as Array).size())
	StreetEyes.of(v)._shows["day"] = -5
	await _settle()
	far = _spot(4.5, 13.0)
	d = await _cast("water aura", far, far + Vector3(0.0, 1.2, 4.0))
	ok("SE5", shows[0] > 0 and shows[4] == 0 and not (d.look as Array).is_empty(), "the fifth show of a day draws nobody, the next day's does", [shows, d.look])

	var well := MagicLaw.regime_for("culture", "wellfolk", "charge")
	var towns := ValleyLawLife.of(v).towns_of(v)
	var tw: SettlementCrowd.Town = null
	for x: SettlementCrowd.Town in SettlementTalk.crowd_of(v).towns:
		if int(x.rec.get("settlement_id", 0)) != 0:
			tw = x
			break
	if tw != null:
		var cul: Variant = tw.rec.get("culture")
		tw.rec["culture"] = "wellfolk"
		towns._here = {"sid": int(tw.rec["settlement_id"]), "name": ""}
		towns._here_ms = Time.get_ticks_msec() + 100000
		var there := MagicLaw.regime_here(v, "charge")
		MagicLaw.planted_one_law = true
		var one := MagicLaw.regime_here(v, "charge")
		MagicLaw.planted_one_law = false
		towns._here_ms = 0
		towns._here = {}
		tw.rec["culture"] = cul
		ok("SE6", well == "feared" and there == "feared" and one == "licensed" and MagicLaw.regime_here(v, "charge") == "licensed", "each town keeps its own people's law on magic", [well, there, one])
	else:
		ok("SE6", false, "a town in the country")
	await LJ.finish(self, j)
	print("sk_street_eyes: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 10 else 0)
