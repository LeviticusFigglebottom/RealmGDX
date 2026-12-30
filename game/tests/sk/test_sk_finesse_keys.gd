extends SceneTree
## Cloud SK part finesse: the consumers of the finesse keys that a walked test reaches too slowly (a live foe nearly
## dead, a war band, a blow on a rider in a war saddle), called as the game calls them with a book that chose the
## perk and one that chose the other side of the same tier (the planted fault). No valley.
##   FINK1 short.backstab_arc_deg (short_1b): a stab 75 degrees off his back counts as from behind (x2); 1a: it does not
##   FINK2 short.backstab_mult (short_3b): a stab in the back x2.6; 3a: x2
##   FINK3 short.finish_frac (short_2b): a living bandit at 10% health takes x3; 2a: x1; a training post never
##   FINK4 short.band_flank_rate (short_5a, scope band): a member strikes 1.25x sooner at a foe turned on the leader,
##         not at one turned on someone else; 5b: 1.0
##   FINK5 riding.band_pace_mult (riding_3b, band): the band's follow pace x1.25 while the leader rides, x1 on foot; 3a: 1
##   FINK6 riding.speed_mult / drain_mult / call_radius_mult (riding_1a, 1b, 2a) in ValleyMounts.rider_skill, and
##         HorseBody's gallop drain falls with rider_drain (1b) and not with 1a
##   FINK7 riding.seat_add (riding_2b): a 30-damage blow in the stock saddle throws a rider without it, not with it
##         (MountGear.fall_check with ValleySaddle.rider_tree's seat); 2a: thrown
##   FINK8 riding.saddle_fight (riding_3a): ValleySaddle.can_fight in the stock saddle; 3b: refused.
##         riding.mounted_dmg_mult (riding_4a): x1.2; 4b: x1
##   FINK9 ranged.headshot_mult (ranged_3b): an arrow with the perk's head-shot bonus (1.5 x 1.25) does that on a head shot
##         (RangedArrowProjectile.lodge_at); 3a: the default 1.5
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_finesse_keys.gd

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("SK finesse keys: %d/%d checks passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## A book whose slot 0 has every finesse skill at 250 and chose `perks`.
func _book(perks: Array) -> SkillBook:
	var b := SkillBook.new()
	b.load_data()
	b.register_slot(0)
	b.seed_slot(0, {"levels": {"short": 250, "ranged": 250, "riding": 250}})
	for pid_v: Variant in perks:
		var p: Dictionary = b.perks[String(pid_v)]
		b.choose(0, String(p["skill"]), int(p["tier"]), String(pid_v))
	return b


func _run() -> void:
	var bs := {"arc_deg": 60.0, "damage_mult": 2.0}
	var row := {"hp": 80.0, "max_hp": 80.0, "kind": "bandit"}
	var side75 := cos(deg_to_rad(75.0))

	var b1b := _book(["short_1b"])
	var b1a := _book(["short_1a"])
	var r0 := DungeonFight.short_blade_rule(null, 0, row, side75, bs)
	var rb := DungeonFight.short_blade_rule(b1b, 0, row, side75, bs)
	var ra := DungeonFight.short_blade_rule(b1a, 0, row, side75, bs)
	_gate("FINK1", not bool(r0["backstab"]) and bool(rb["backstab"]) and is_equal_approx(float(rb["mult"]), 2.0)
		and not bool(ra["backstab"]) and is_equal_approx(float(ra["mult"]), 1.0),
		"From the Flank: 75 degrees off his back is a stab in the back; 1a leaves it a plain blow",
		"none %s / 1b %s / 1a %s" % [str(r0), str(rb), str(ra)])

	var b3b := _book(["short_3b"])
	var b3a := _book(["short_3a"])
	var m3b := float(DungeonFight.short_blade_rule(b3b, 0, row, 1.0, bs)["mult"])
	var m3a := float(DungeonFight.short_blade_rule(b3a, 0, row, 1.0, bs)["mult"])
	_gate("FINK2", is_equal_approx(m3b, 2.6) and is_equal_approx(m3a, 2.0), "Deep Cut: a stab in the back x2.6; 3a x2", "%.3f / %.3f" % [m3b, m3a])

	var b2b := _book(["short_2b"])
	var b2a := _book(["short_2a"])
	var low := {"hp": 8.0, "max_hp": 80.0, "kind": "bandit"}
	var post := {"hp": 8.0, "max_hp": 80.0, "kind": "dummy"}
	var f2b := DungeonFight.short_blade_rule(b2b, 0, low, -1.0, bs)
	var f2a := DungeonFight.short_blade_rule(b2a, 0, low, -1.0, bs)
	var fpost := DungeonFight.short_blade_rule(b2b, 0, post, -1.0, bs)
	var fhale := DungeonFight.short_blade_rule(b2b, 0, row, -1.0, bs)
	_gate("FINK3", bool(f2b["finish"]) and is_equal_approx(float(f2b["mult"]), 3.0) and not bool(f2a["finish"]) and is_equal_approx(float(f2a["mult"]), 1.0)
		and not bool(fpost["finish"]) and not bool(fhale["finish"]),
		"Mercy Stroke: a bandit at 10% health takes x3; not with 2a, not a post, not a hale foe",
		"2b %s 2a %s post %s hale %s" % [str(f2b), str(f2a), str(fpost), str(fhale)])

	var b5a := _book(["short_5a"])
	var b5b := _book(["short_5b"])
	var k_on := ValleyWarBand.flank_rate(b5a, 0, 0)
	var k_other := ValleyWarBand.flank_rate(b5a, 0, 3)
	var k_fault := ValleyWarBand.flank_rate(b5b, 0, 0)
	_gate("FINK4", is_equal_approx(k_on, 1.25) and is_equal_approx(k_other, 1.0) and is_equal_approx(k_fault, 1.0)
		and is_equal_approx(b5a.fx(0, "short.band_flank_rate", "self"), 1.0),
		"Cutthroats (band): members strike 1.25x sooner at a foe turned on the leader only; 5b leaves them as they were",
		"on %.2f other %.2f 5b %.2f" % [k_on, k_other, k_fault])

	var r3b := _book(["riding_3b"])
	var r3a := _book(["riding_3a"])
	var p_ride := ValleyWarBand.band_pace(r3b, 0, true)
	var p_foot := ValleyWarBand.band_pace(r3b, 0, false)
	var p_fault := ValleyWarBand.band_pace(r3a, 0, true)
	_gate("FINK5", is_equal_approx(p_ride, 1.25) and is_equal_approx(p_foot, 1.0) and is_equal_approx(p_fault, 1.0),
		"Outriders (band): the band closes up 1.25x faster while the leader rides; on foot and with 3a, as before",
		"ride %.2f foot %.2f 3a %.2f" % [p_ride, p_foot, p_fault])

	var r1a := _book(["riding_1a", "riding_2a"])
	var r1b := _book(["riding_1b", "riding_2b"])
	var s1a := ValleyMounts.rider_skill(r1a, 0)
	var s1b := ValleyMounts.rider_skill(r1b, 0)
	var s0 := ValleyMounts.rider_skill(null, 0)
	var drain_a := _gallop_drain(float(s1a["drain"]))
	var drain_b := _gallop_drain(float(s1b["drain"]))
	_gate("FINK6", is_equal_approx(float(s1a["speed"]), 1.12) and is_equal_approx(float(s1a["drain"]), 1.0) and is_equal_approx(float(s1a["call"]), 2.0)
		and is_equal_approx(float(s1b["speed"]), 1.0) and is_equal_approx(float(s1b["drain"]), 0.8) and is_equal_approx(float(s1b["call"]), 1.0)
		and str(s0) == str({"speed": 1.0, "drain": 1.0, "call": 1.0})
		and is_equal_approx(drain_b, drain_a * 0.8) and is_equal_approx(drain_a, float(MountData.gait(&"gallop").get("drain", 0.0))),
		"Long Stride / Easy on Her / Far Whistle: each moves only its own number; a ridden gallop costs her less wind with 1b",
		"1a %s 1b %s; a second's gallop costs %.2f (1a) vs %.2f (1b)" % [str(s1a), str(s1b), drain_a, drain_b])

	var r2b := _book(["riding_2b"])
	var r2a := _book(["riding_2a"])
	var stock := {}
	var fc_b := MountGear.fall_check(stock, 30.0, false, float(ValleySaddle.rider_tree(r2b, 0)["seat"]))
	var fc_a := MountGear.fall_check(stock, 30.0, false, float(ValleySaddle.rider_tree(r2a, 0)["seat"]))
	_gate("FINK7", not bool(fc_b["thrown"]) and bool(fc_a["thrown"]), "Deep Seat: a 30-damage blow does not throw the rider; with 2a it does",
		"2b %s / 2a %s" % [str(fc_b), str(fc_a)])

	var sd := ValleySaddle.new()
	var t3a := ValleySaddle.rider_tree(r3a, 0)
	var t3b := ValleySaddle.rider_tree(r3b, 0)
	var r4a := _book(["riding_4a"])
	var r4b := _book(["riding_4b"])
	var stock_fight := bool(MountGear.stats({})["saddle_combat"])
	_gate("FINK8", not stock_fight and bool(t3a["fight"]) and not bool(t3b["fight"]) and not sd.can_fight(0)
		and is_equal_approx(float(ValleySaddle.rider_tree(r4a, 0)["dmg"]), 1.2) and is_equal_approx(float(ValleySaddle.rider_tree(r4b, 0)["dmg"]), 1.0),
		"Rough Rider: fight from the stock saddle (3b cannot); Weight of the Horse: x1.2 from the saddle (4b x1)",
		"3a %s 3b %s 4a %s" % [str(t3a), str(t3b), str(ValleySaddle.rider_tree(r4a, 0))])
	sd.free()

	var h5a := _book(["ranged_3b"])
	var h5b := _book(["ranged_3a"])
	var hs_a := _headshot(1.5 * h5a.fx(0, "ranged.headshot_mult"))
	var hs_b := _headshot(1.5 * h5b.fx(0, "ranged.headshot_mult"))
	_gate("FINK9", is_equal_approx(hs_a, 20.0 * 1.875) and is_equal_approx(hs_b, 30.0),
		"Eye for the Head: a head shot does 1.875x (3a: the default 1.5x)", "%.2f / %.2f" % [hs_a, hs_b])


## One second of a ridden gallop's wind with `rider_drain` (HorseBody._stamina).
func _gallop_drain(rider_drain: float) -> float:
	MountData.gait_speed(&"gallop")            # her numbers at hand, as her first step takes them before she spends any wind
	var hb := HorseBody.new()
	hb.gait = &"gallop"
	hb.stamina = 100.0
	hb.rider_drain = rider_drain
	hb._stamina(1.0)
	var spent := 100.0 - hb.stamina
	hb.free()
	return spent


func _headshot(mult: float) -> float:
	var p := RangedArrowProjectile.new("arrow")
	p.base_damage = 20.0
	p.headshot_mult = mult
	var info := p.lodge_at(Vector3.ZERO, Vector3.UP, null, "flesh", true)
	var dmg := float(info.get("damage", 0.0))
	p.free()
	return dmg
