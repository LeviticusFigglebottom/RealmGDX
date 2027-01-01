extends SceneTree
## Lane N, what follows home to a town that is not Belorgard (docs/cloud/HOME_ANYWHERE.md, step 4; Z's REACH.md, N's rows). New Journey by its
## buttons with a town of the country as the place to begin in.
##   HM1 HOME   the journey's home is that town, and the yard his horse belongs to is its stable
##   HM2 WALKS  a horse nobody fed walks home: to that stable, and the words name the town and the horse, not Harrow's
##   HM3 SHOES  the stable's card, by E at its door, has a row for new shoes while the horse stands there: paid, shod, and the row is gone;
##              with the horse far off it says to bring her
##   HM4 HEIR   who takes up the road after a death stands before the inn of that town
##   HM5 NIGHT  no sleeper of Belorgard sets out for a fence of this town
## HARNESS: he is given the horse and some coin, its hunger and its shoes are set; the heir is set on his feet by the family's own call (the death
## itself is test_n_heirs_e2e's).
## Planted: N_HOME_PLANT=basin (everything of his is in Belorgard, as it was): HM1 to HM4 red. HM5 plants its own.
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_home_elsewhere_e2e.gd [-- preset=free_cities seed=1 place=hamlet_5]

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var passed := 0
var failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	OS.set_environment("REALM_COUNTRY", "towns")
	_run.call_deferred()


func _ok(gate: String, cond: bool, label: String, detail: Variant = "") -> void:
	passed += 1 if cond else 0
	failed += 0 if cond else 1
	print("  [%s] %s :: %s -- %s" % ["PASS" if cond else "FAIL", gate, label, str(detail).left(900)])


func _end() -> void:
	print("N_HOME_ELSEWHERE_SUMMARY: passed=%d failed=%d" % [passed, failed])
	await D.finish()
	quit(0 if failed == 0 and passed >= 6 else 1)


func flat(a: Vector3, b: Vector2) -> float:
	return Vector2(a.x, a.z).distance_to(b)


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	D = TD.new(self, "n_home_%d" % OS.get_process_id())
	var place := String(args.get("place", "hamlet_5"))
	var j: Dictionary = await D.boot("", int(args.get("seed", "1")), {"preset": String(args.get("preset", "free_cities")), "start.place": place})
	v = D.v
	if not bool(j.get("ok", false)) or v.world.region == null:
		_ok("HM0", false, "New Journey opens the valley", j)
		await _end()
		return
	v.enable_autosave = false
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	LJ.dry_sky(v)
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await D.frames(20)
	var h := HomePlace.of(v.session, v.world.region.design)
	if OS.get_environment("N_HOME_PLANT") == "basin":
		v.session.home_place = ""
	var sl := v.local_slot
	var mo := ValleyHorseDealings.mounts(v)
	var yard := mo.home_yard()
	var st: Dictionary = (h["places"] as Dictionary).get("stable", {})
	_ok("HM1", String(h["id"]).trim_prefix("settlement_") == place and not st.is_empty() and not yard.is_empty() and flat(yard.get("pos", Vector3.INF), st["door"]) < 0.5, "home is %s, a %s, and his horse's yard is its stable" % [h["name"], h["tier"]], [j.get("place"), yard])
	if st.is_empty():
		await _end()
		return
	# ---- to the town: before its stable
	var door: Vector2 = st["door"]
	var out: Vector2 = st["dir"]
	LJ.stand(v, Vector3(door.x + out.x * 3.0, 0, door.y + out.y * 3.0))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 300000 and v.world.is_held(v.player_actor):
		await physics_frame
	await D.frames(200)
	# ---- HM2
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	tl.pay(v, 300)
	mo.grant_horse(sl, "bramble", "bought")
	await D.frames(10)
	var hb := mo.body(sl, "bramble")
	var far := Vector3(door.x + out.x * 160.0, 0.0, door.y + out.y * 160.0)
	far.y = mo.terrain.ground_y(far.x, far.z)
	hb.mode = &"idle"
	hb.place(far, 0.0)
	var rec := mo.keep_of(sl, "bramble")
	rec["belly"] = 3
	rec["told"] = 1
	rec["fed"] = 0
	rec["day"] = mo._today() - 1
	ValleyHorseKeep.cfg()["leave_cp"] = 100000              # (no stall boy; and no grass where she stands)
	ValleyHorseKeep.cfg()["gain_a_day"] = 0
	mo.last_toast = ""
	mo._keep_days(sl, "bramble", hb, rec, mo._today()) if mo.pasture(hb) != "grass" else _starve(mo, sl, hb, rec)
	var said := mo.last_toast
	_ok("HM2", flat(hb.global_position, door) < 14.0 and said.contains(String(h["name"])) and not said.contains("Harrow") and not said.contains("{"), "nobody fed her: she walks home to the stable of %s" % h["name"], [snappedf(flat(hb.global_position, door), 0.1), said, String(hb.mode)])
	ValleyHorseKeep.cfg()["leave_cp"] = 20
	# ---- HM3
	ValleyOrientation.pass_minutes(v, int(fposmod(11.0 - TownLife.hour_of(v), 24.0) * 60.0))
	await D.frames(120)
	rec["belly"] = 100
	rec["shoes"] = 100
	var biz := {}
	for b: Dictionary in tl.businesses(v):
		if String(b.get("building_id", "")) == String(st["building_id"]) and String(b["kind"]) == "stable":
			biz = b
	ValleyHorseFetch.stand_by(mo, hb, yard.get("pos", Vector3(door.x, 0, door.y)))
	var ids := await _card(tl, biz)
	var id := ""
	for x: String in ids:
		if x.contains(":shoe:bramble"):
			id = x
	var coin := TownLife.money_of(v.session, sl)
	var clicked: bool = id != "" and await D.click(id)
	await D.frames(6)
	var paid := coin - TownLife.money_of(v.session, sl)
	var shod := int(mo.keep_of(sl, "bramble")["shoes"])
	_ok("HM3", clicked and paid == ValleyHorseKeep.num("shoes_cp") and shod == ValleyHorseKeep.num("shoes_m") and not Array(D.card_ids()).any(func(x: String) -> bool: return x.contains(":shoe:")), "her shoes are made new at that stable, by its card", [id, paid, shod, ids])
	rec["shoes"] = 100
	hb.place(far, 0.0)
	var off := mo.shoe_rows(sl, yard.get("pos", far), true)
	_ok("HM3", off.size() == 1 and not bool(off[0]["enabled"]), "with her far off he is told to bring her first", off)
	if tl.card_open():
		await D.press(&"ui_cancel")
	# ---- HM4
	var inn: Dictionary = (h["places"] as Dictionary).get("inn", h["places"]["square"])
	ValleyFamily.of(v).stand_at_home(sl)
	await D.frames(60)
	_ok("HM4", flat(v.player_actor.global_position, inn["door"]) < 4.0, "the heir stands before the inn of %s" % h["name"], [v.player_actor.global_position, inn["door"]])
	# ---- HM5
	await _night()
	await _end()


## The day she walks, on grass too: what `turn` does with one that stands on bare ground.
func _starve(mo: ValleyMounts, sl: int, hb: HorseBody, rec: Dictionary) -> void:
	var h := HomePlace.of(v.session, v.world.region.design)
	var best := Vector3.INF
	for role: String in ["square", "gate", "inn", "smith", "shop", "temple", "hall"]:
		if best.is_finite() or not (h["places"] as Dictionary).has(role):
			continue
		for i in 40:                                    # paved ground of the town, out of her stable's reach
			var p: Vector2 = h["places"][role]["door"]
			var q := Vector3(p.x + sin(i * 2.4) * i * 0.4, 0.0, p.y + cos(i * 2.4) * i * 0.4)
			q.y = mo.terrain.ground_y(q.x, q.z)
			hb.place(q, 0.0)
			if mo.pasture(hb) == "bare" and flat(q, h["places"]["stable"]["door"]) > 20.0:
				best = q
				break
	print("NOTE she stands hungry at %s, on %s ground" % [hb.global_position, mo.pasture(hb)])
	mo._keep_days(sl, "bramble", hb, rec, mo._today())


func _card(tl: TownLife, biz: Dictionary) -> Array:
	if biz.is_empty():
		return []
	for _i in 4:
		await D.go_to(biz)
		await D.press(&"interact")
		await D.frames(6)
		if tl.card_open():
			return Array(D.card_ids())
		await D.frames(40)
	return Array(D.card_ids())


func _night() -> void:
	var nl := ValleyNightLife.of(v)
	var pl := ValleyLawLife.of(v).places(v)
	ValleyOrientation.pass_minutes(v, int(fposmod(23.2 - TownLife.hour_of(v), 24.0) * 60.0))
	await D.frames(60)
	LJ.stand(v, pl["fence"] as Vector3)
	await D.frames(60)
	var got := []
	for plant: bool in [false, true]:
		ValleyNightLife.planted_anywhere = plant
		var aff: Dictionary = ValleyNight.state(v.session)["affair"]
		aff.clear()
		var ns := ValleyNight.state(v.session)          # (a night on which somebody sets out)
		ns["rolled"] = ValleyNight.night_of(nl.now(v))
		ns["on"] = true
		ns["last"] = int(ns["rolled"]) - 3
		nl._maybe_begin(v)
		got.append(not (ValleyNight.state(v.session)["affair"] as Dictionary).is_empty())
	ValleyNightLife.planted_anywhere = false
	_ok("HM5", not got[0] and got[1], "nobody of Belorgard sets out for a fence of this town", ["begun: %s; planted: %s" % got, "law here %d" % ValleyLaw.of(v.session).here_sid(), not pl.is_empty()])
