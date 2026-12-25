extends SceneTree
## Cloud PR: what two hours of road cost, by day and by night, in one world. A tool, NOT a CI test (it is in no list).
##
##   godot --headless --fixed-fps 60 --path game --script res://tests/pr/pr_hungry_night_probe.gd -- --preset=dark_age --seeds=1,2 --out=/dir/x.json [--light]
##
## New Journey by the wizard, then two hours on Belorgard's roads outside its streets: out to a road's end and back, the next
## road, at a walk (LifeJourney's stepping). He answers the road's own encounters with the mildest thing on the card, fights
## what comes for him with the left mouse button, and is healed before each walk. --light: he has a torch and lights it when he
## is warned. A danger is one he met: the night's own that came near (HungryNight.met), the wolves on his heels, or an
## encounter of outlaws, beasts or the dead on the road.

const LJ := preload("res://tests/life/life_journey.gd")
const HOSTILE := ["highwaymen", "deserters", "beast_on_kill", "ghost", "looters", "cultists"]
const MILD := ["wait", "hide", "pay", "give", "pass", "leave", "back_away", "walk_on"]

var opt := {"preset": "dark_age", "seeds": "11", "out": "", "hours": "2"}
var light := false
var v: LivingValley
var lost := 0.0
var _hp := -1.0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		if a == "--light":
			light = true
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var out: Array = []
	for sd: String in String(opt["seeds"]).split(","):
		var j: Dictionary = await LJ.begin(self, "hn_%s_%s" % [opt["preset"], sd], String(opt["preset"]), int(sd))
		v = j.get("v")
		if not bool(j.get("ok", false)):
			print("no journey: ", j.get("error", ""))
			continue
		var row := {"preset": opt["preset"], "seed": int(sd), "home": _home()}
		row["day"] = await _walk(10)
		row["night"] = await _walk(20)
		out.append(row)
		print("PROBE ", JSON.stringify(row))
		if String(opt["out"]) != "":
			var f := FileAccess.open(String(opt["out"]), FileAccess.WRITE)
			f.store_string(JSON.stringify(out, " "))
			f.close()
		await LJ.finish(self, j)
	quit(0)


func _home() -> Dictionary:
	var ch: Object = v.session.chronicle
	var sid := int(v.session.active_settlement_id)
	var big := 0
	var me := {}
	for t: Dictionary in ch.call(&"get_settlements"):
		big = maxi(big, int(t["population"]))
		if int(t["id"]) == sid:
			me = t
	var pr := {}
	for g: Dictionary in (v.session.price_board(sid) as Dictionary).get("goods", []):
		pr[String(g["theme_id"])] = [snappedf(float(g["index_ratio"]), 0.01), v.session.surfaces.buy_price_for(v.local_slot, StringName(String(g["theme_id"]))) if ValleySurfaces.BASE_PRICES.has(StringName(String(g["theme_id"]))) else 0]
	return {"people": int(me["population"]), "largest": big, "food_security": snappedf(float(me["food_security"]), 0.01), "prices": pr}


## Two hours of road from `hour`:45. {met: [...], hp_lost, downed, coin, warned}.
func _walk(hour: int) -> Dictionary:
	var now := int(WildEncounters.hour_of(v) * 60.0)
	FlagonDoor.of(v).pass_time(now, posmod(hour * 60 + 45 - now, 1440))      # the sky and the Chronicle together
	for _i in 30:
		await physics_frame
	var a := v.player_actor
	a.vitals.hp = a.vitals.max_hp
	var hn := HungryNight.of(v)
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	var n0 := hn.met.size()
	var met: Array = []
	var seen := {}
	lost = 0.0
	_hp = -1.0
	var coin0 := int(v.session.surfaces.coin_of(v.local_slot))
	var roads := wild.roads(v)
	var ids := roads.keys()
	ids.sort()
	var t0 := WildEncounters.now_min(v)
	var until := t0 + 60.0 * float(opt["hours"])
	var k := 0
	var downs := 0
	var warned := 0
	if light:
		for _i in 4:
			var it := GearMaker.make(v.valley_gear.gear.ledger.data, "torch", GearMaker.context(v.session, 1, "poor", 7 + _i), {})
			v.valley_gear.gear.take_new(it, false)
	while WildEncounters.now_min(v) < until:
		var r: Dictionary = roads[ids[k % ids.size()]]
		k += 1
		var s0 := 0.0
		while s0 < float(r["s1"]) and WildEncounters._road_xz(r, s0).length() < 92.0:
			s0 += 4.0
		if s0 + 20.0 > float(r["s1"]) - 3.0:
			continue
		var from := WildEncounters._road_xz(r, s0)
		LJ.stand(v, Vector3(from.x, 0.0, from.y))
		await physics_frame
		for leg: Array in [[s0, float(r["s1"]) - 3.0], [float(r["s1"]) - 3.0, s0]]:
			var s := float(leg[0])
			var dir := signf(float(leg[1]) - s)
			while (float(leg[1]) - s) * dir > 0.0 and WildEncounters.now_min(v) < until:
				var foe := _foe()
				var live := wild.live_of(v.local_slot)
				if v._is_any_modal_open():
					_answer()
					await _step(2)
					continue
				if a.is_down() or a.dead or v._downed_t >= 0.0:
					downs += 1
					for _i in 900:
						await _step(1)
						if not a.is_down() and v._downed_t < 0.0:
							break
					a.vitals.hp = a.vitals.max_hp
					break
				if String(live.get("kind", "")) in HOSTILE and not seen.has(int(live["id"])) and (live["pos"] as Vector3).distance_to(a.global_position) < 4.0:
					seen[int(live["id"])] = true
					met.append({"kind": live["kind"], "min": roundi(WildEncounters.now_min(v) - t0)})
					LJ.face(v, live["pos"])
					await LJ.press(self, v, &"interact")
					continue
				if not foe.is_empty():
					var fp: Vector3 = foe["pos"]
					if String(foe["kind"]) == "wolf" and not seen.has("wolf"):
						seen["wolf"] = true
						met.append({"kind": "wolf", "min": roundi(WildEncounters.now_min(v) - t0)})
					if light and not HungryNight._is_lit(v, v.local_slot) and hn._packs.has(v.local_slot):
						await LJ.press(self, v, &"interact")
					LJ.face(v, fp)
					if fp.distance_to(a.global_position) < 2.3:
						await _click()
						await _step(10)
					else:
						await _step(3)
					if not light or not HungryNight._is_lit(v, v.local_slot):
						continue
				s += dir * LJ.WALK_MPS / float(Engine.physics_ticks_per_second)
				var q := WildEncounters._road_xz(r, s)
				var to := WildEncounters._road_xz(r, s + dir * 3.0)
				LJ.stand(v, Vector3(q.x, 0.0, q.y), Vector3(to.x, 0.0, to.y))
				await _step(1)
			if WildEncounters.now_min(v) >= until:
				break
	for m: Dictionary in hn.met.slice(n0):
		warned += 1
		if bool(m["near"]):
			met.append({"kind": "night:" + String(m["kind"]), "how": m["how"], "min": roundi(float(m["min"]) - t0)})
	if hn._packs.has(v.local_slot):
		warned += 1
		met.append({"kind": "night:still"})
	# the night's own do not follow him into the next walk
	hn._drop(v, v.local_slot)
	HungryNight.record(v.session, v.local_slot).erase("live") if not HungryNight.kinds_for(HungryNight.JK.overrides_of(v.session)).is_empty() else null
	var h := v.player_actor.global_position
	LJ.stand(v, Vector3(6.5, 0.0, -20.0))
	await _step(20)
	return {"met": met, "warned": warned, "hp_lost": roundi(lost), "downed": downs, "coin": int(v.session.surfaces.coin_of(v.local_slot)) - coin0, "roads": k, "at": [roundi(h.x), roundi(h.z)]}


## Whoever hunts him within reach of a few steps: the night's, a lair's, the wolves, bandits.
func _foe() -> Dictionary:
	var best := {}
	var bd := 11.0
	for r: Variant in v._lock_on_candidates(v.local_slot):
		var f: Dictionary = r
		if not bool(f.get("valid", true)) or not bool(f.get("aggro", false)) or not bool(f.get("hostile", true)):
			continue
		var d := (f["pos"] as Vector3).distance_to(v.player_actor.global_position)
		if d < bd:
			bd = d
			best = f
	return best


func _answer() -> void:
	var ids := LJ.card_ids(v)
	for m: String in MILD:
		if ids.has(m) and LJ.press_card(v, m):
			return
	for i: String in ids:
		if i != "fight" and LJ.press_card(v, i):
			return
	if v.hud_orchestrator != null and not ids.is_empty():
		LJ.press_card(v, ids[ids.size() - 1])
	else:
		v._unhandled_input(LJ.action_event(&"menu_back", true))


func _click() -> void:
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		Input.parse_input_event(ev)
		await _step(3)


func _step(n: int) -> void:
	for _i in n:
		await physics_frame
		var h := float(v.player_actor.vitals.hp)
		if _hp >= 0.0 and h < _hp - 0.05:
			lost += _hp - h
		_hp = h
