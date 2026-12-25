class_name RoadParties
extends RefCounted
## Cloud U part 1: where every party on a road is, as a pure function of the valley time, the world's state and a
## few saved deltas (no scene, no state of its own). Cheap at any distance: nothing is simulated between calls.
##
## A road record: {id, key (int), klass, len, s0, s1 (the stretch where parties are shown), tags (what its places
## are: "mill", "hamlet", "settlement", ... or "*"), inner_words, outer: [{tag, words, dist_m}]}. s runs from the
## road's inner end (the market cross, or a region road's first node) to its outer end.
##
## Each road has two streams of parties, outward (dir 0: they come onto the road at its inner end) and inward
## (dir 1: they come onto it at its outer end, from beyond). Stream n comes onto the road at about n * headway
## (a seeded jitter); whether it exists, what kind it is, how many, where it is bound and its people's names are
## RealmRng draws keyed by (seed, road, dir, n), and how many set out is the mix's density at that hour and in
## that world (RoadLifeMix.per_km): the departure rate is the density times the mean speed, so the measured
## parties per km sit on the named mean. A party walks at its kind's speed in valley minutes, except while it
## camps (night, for the kinds that camp), shelters (while it rains, for the kinds that shelter: `pauses`), has
## stopped to talk (`halts`, minutes) or has fled (`fled`: it runs back the way it came). A round trip (farmer to
## market and home, shepherd to the pasture and back) is the same party both ways.
##
## The Chronicle's caravans and armies are not drawn here: chronicle_on_road() turns a Chronicle party at its
## true distance from the market cross into a party on the road that bears its way.

const SALT_ACCEPT := 0x41434350       # "ACCP"
const SALT_JITTER := 0x4A495454       # "JITT"
const SALT_KIND := 0x4B494E44         # "KIND"
const SALT_SIZE := 0x53495A45         # "SIZE"
const SALT_PLACE := 0x504C4345        # "PLCE"
const SALT_STOCK := 0x53544F4B        # "STOK"
const STREAM := RealmRng.STREAM_TRV_ENCOUNTER
const NAME_STREAM := RealmRng.STREAM_GEN_NAME
## A reference walking speed (m/s) for the headway: departures come at most this often for the headway cap.
const REF_SPEED_MPS := 1.2
const ID_SPAN := 1000000
## The departure mix (weights, acceptance) per road class, half hour, day and world state, shared across calls.
const MIX_BUCKET_MIN := 30.0
const MIX_CACHE_CAP := 6000

static var _mix_cache: Dictionary = {}
## Who set out on a stream, by everything it hangs on but the hour of asking: {"n0", "n1", "out": [[n, tau, kind], ...]}. It holds no
## more than parties_on would draw again; forget() empties it with a journey.
const SET_OUT_CAP := 400
static var _set_out: Dictionary = {}


static func forget() -> void:
	var _qt := ValleyLife.QB()
	forget_q121()
	ValleyLife.QE("road_parties.forget", _qt)


static func forget_q121() -> void:
	_mix_cache.clear()
	_set_out.clear()


## Everyone who came onto stream `ent` with a number in [n0, n1], in that order. A party's coming hangs on its number, the seed, the
## world's facts and the road's reports, never on the minute it is asked in: the next look draws only the numbers that are new.
static func _who_set_out(key: String, n0: int, n1: int, draw: Callable) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _who_set_out_q121(key, n0, n1, draw)
	ValleyLife.QE("road_parties._who_set_out", _qt)
	return _qr


static func _who_set_out_q121(key: String, n0: int, n1: int, draw: Callable) -> Array:
	var row: Dictionary = _set_out.get(key, {})
	if row.is_empty() or n0 < int(row["n0"]) or n1 < int(row["n1"]) or n0 > int(row["n1"]) + 1:
		if _set_out.size() >= SET_OUT_CAP:
			_set_out.clear()
		row = {"n0": n0, "n1": n1, "out": draw.call(n0, n1)}
		_set_out[key] = row
		return row["out"]
	var out: Array = row["out"]
	if n1 > int(row["n1"]):
		out.append_array(draw.call(int(row["n1"]) + 1, n1))
		row["n1"] = n1
	if n0 > int(row["n0"]):
		var gone := 0
		while gone < out.size() and int(out[gone][0]) < n0:
			gone += 1
		if gone > 0:
			out = out.slice(gone)
			row["out"] = out
		row["n0"] = n0
	return out


## A stable small integer for a road id (its streams' RNG entity).
static func road_key(id: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = road_key_q121(id)
	ValleyLife.QE("road_parties.road_key", _qt)
	return _qr


static func road_key_q121(id: String) -> int:
	return RealmRng.hash_string("roadlife:" + id) & 0xFFFFFF


static func party_id(key: int, dir: int, n: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = party_id_q121(key, dir, n)
	ValleyLife.QE("road_parties.party_id", _qt)
	return _qr


static func party_id_q121(key: int, dir: int, n: int) -> int:
	return (key * 2 + dir) * ID_SPAN + posmod(n, ID_SPAN)


static func headway_min(d: Dictionary) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = headway_min_q121(d)
	ValleyLife.QE("road_parties.headway_min", _qt)
	return _qr


static func headway_min_q121(d: Dictionary) -> float:
	var cap := float((d.get("time", {}) as Dictionary).get("headway_cap_per_km", 18.0))
	var lam := (cap * 0.5) * RoadLifeMix.m_per_game_min(REF_SPEED_MPS) / 1000.0
	return 1.0 / maxf(lam, 0.000001)


## How far back in time a party that is on the road now could have come onto it (valley minutes).
static func lookback_min(d: Dictionary, road: Dictionary) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = lookback_min_q121(d, road)
	ValleyLife.QE("road_parties.lookback_min", _qt)
	return _qr


static func lookback_min_q121(d: Dictionary, road: Dictionary) -> float:
	var ks := RoadLifeMix.kinds(d)
	var vmin := INF
	var dwell := 0.0
	var tags: Array = road.get("tags", []) as Array
	for id: String in ks.keys():
		var spec: Dictionary = ks[id]
		if float((spec.get("roads", {}) as Dictionary).get(String(road.get("klass", "")), 0.0)) <= 0.0 or not RoadLifeMix.goes_to(spec, tags):
			continue
		vmin = minf(vmin, RoadLifeMix.m_per_game_min(float(spec.get("speed_mps", 1.0))))
		dwell = maxf(dwell, float(spec.get("dwell_min", 0.0)))
	if vmin == INF:
		return 0.0
	var far := float(road.get("len", 0.0))
	for o: Variant in road.get("outer", []) as Array:
		far = maxf(far, minf(float((o as Dictionary).get("dist_m", 0.0)), 3000.0))
	return (2.0 * far + float(road.get("len", 0.0))) / vmin + dwell + float((d.get("time", {}) as Dictionary).get("lookback_extra_min", 960.0))


## Minutes of [a, b] that fall in the camp hours (every night).
static func night_overlap(d: Dictionary, a: float, b: float, spec: Dictionary = {}) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = night_overlap_q121(d, a, b, spec)
	ValleyLife.QE("road_parties.night_overlap", _qt)
	return _qr


static func night_overlap_q121(d: Dictionary, a: float, b: float, spec: Dictionary = {}) -> float:
	if b <= a:
		return 0.0
	var ch := RoadLifeMix.camp_h(d, spec)
	var from := ch.x * 60.0
	var to := ch.y * 60.0
	var span := fposmod(to - from, 1440.0)
	var out := 0.0
	var day0 := int(floor(a / 1440.0)) - 1
	var day1 := int(floor(b / 1440.0))
	for day in range(day0, day1 + 1):
		var n0 := float(day) * 1440.0 + from
		var n1 := n0 + span
		out += maxf(0.0, minf(b, n1) - maxf(a, n0))
	return out


## Minutes a party that came onto the road at `t0` has walked by `t1`: less the nights (if it camps), the rain
## spells (if it shelters; not counted twice inside a night) and its halts.
static func moving_min(d: Dictionary, t0: float, t1: float, camps: bool, shelters: bool, pauses: Array, halt: float, spec: Dictionary = {}) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = moving_min_q121(d, t0, t1, camps, shelters, pauses, halt, spec)
	ValleyLife.QE("road_parties.moving_min", _qt)
	return _qr


static func moving_min_q121(d: Dictionary, t0: float, t1: float, camps: bool, shelters: bool, pauses: Array, halt: float, spec: Dictionary = {}) -> float:
	if t1 <= t0:
		return 0.0
	var m := t1 - t0
	if camps:
		m -= night_overlap(d, t0, t1, spec)
	if shelters:
		for p_v: Variant in pauses:
			var p: Array = p_v
			var a := maxf(t0, float(p[0]))
			var b := minf(t1, float(p[1]))
			if b > a:
				m -= (b - a) - (night_overlap(d, a, b, spec) if camps else 0.0)
	return maxf(0.0, m - maxf(halt, 0.0))


## Danger on this road at `t` from the reports [[t_report, level], ...] (each fades over danger_hours).
static func danger_at(d: Dictionary, reports: Array, t: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = danger_at_q121(d, reports, t)
	ValleyLife.QE("road_parties.danger_at", _qt)
	return _qr


static func danger_at_q121(d: Dictionary, reports: Array, t: float) -> float:
	var hours := float((d.get("talk", {}) as Dictionary).get("danger_hours", 12.0))
	var out := 0.0
	for r_v: Variant in reports:
		var r: Array = r_v
		var age := t - float(r[0])
		if age >= 0.0 and age < hours * 60.0:
			out += float(r[1]) * (1.0 - age / (hours * 60.0))
	return clampf(out, 0.0, 1.0)


## The facts at valley minute `t`: the static world facts plus the day's (fair, market day) and the road's danger.
static func facts_at(d: Dictionary, base: Dictionary, ctx: Dictionary, t: float) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = facts_at_q121(d, base, ctx, t)
	ValleyLife.QE("road_parties.facts_at", _qt)
	return _qr


static func facts_at_q121(d: Dictionary, base: Dictionary, ctx: Dictionary, t: float) -> Dictionary:
	var f := base.duplicate()
	var day := int(floor(t / 1440.0))
	f["fair"] = 1.0 if RoadLifeMix.is_fair(d, day) else 0.0
	var every := maxi(1, int(ctx.get("market_every", 7)))
	f["market_day"] = 1.0 if posmod(day, every) == posmod(int(ctx.get("market_offset", 6)), every) else 0.0
	f["danger"] = danger_at(d, ctx.get("danger", []) as Array, t)
	return f


## Every party on `road` at valley minute ctx.T. ctx: {seed, T, knob, facts, market_every, market_offset,
## danger: [[t, level]], pauses: [[t0, t1]], rain_now, halts: {sid: min}, fled: {sid: {t, s, heading}},
## chronicle: [party, ...] (from chronicle_on_road)}. Returns [{id, sid, kind, road, s, heading, state, from, to,
## people, names, animals, species, outfit, dog, rides, trades, chronicle, speed_mps, round_trip}], sorted by id.
static func parties_on(d: Dictionary, road: Dictionary, ctx: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = parties_on_q121(d, road, ctx)
	ValleyLife.QE("road_parties.parties_on", _qt)
	return _qr


static func parties_on_q121(d: Dictionary, road: Dictionary, ctx: Dictionary) -> Array:
	var out: Array = []
	var T := float(ctx.get("T", 0.0))
	var seed := int(ctx.get("seed", 1))
	var knob := RoadLifeMix.clamp_knob(d, float(ctx.get("knob", 1.0)))
	var klass := String(road.get("klass", "lane"))
	var key := int(road.get("key", road_key(String(road.get("id", "")))))
	var tags: Array = road.get("tags", []) as Array
	var len_m := float(road.get("len", 0.0))
	var s0 := float(road.get("s0", 0.0))
	var s1 := float(road.get("s1", len_m))
	var base: Dictionary = ctx.get("facts", {}) as Dictionary
	var pauses: Array = ctx.get("pauses", []) as Array
	var halts: Dictionary = ctx.get("halts", {}) as Dictionary
	var fled: Dictionary = ctx.get("fled", {}) as Dictionary
	var rain_now := bool(ctx.get("rain_now", false))
	var hard_now := bool(ctx.get("hard_now", false))
	var ks := RoadLifeMix.kinds(d)
	var camp_now := RoadLifeMix.in_camp_hours(d, fposmod(T, 1440.0) / 60.0)
	if knob > 0.0 and len_m > 1.0:
		var H := headway_min(d)
		var lam_max := 1.0 / H
		var back := lookback_min(d, road)
		var n0 := int(floor((T - back) / H))
		var n1 := int(floor(T / H))
		if _mix_cache.size() > MIX_CACHE_CAP:
			_mix_cache.clear()
		var danger_list: Array = ctx.get("danger", []) as Array
		var fp := "%s|%d|%d|%s|%d|%d|%d" % [klass, tags.hash(), base.hash(), str(knob), int(ctx.get("market_every", 7)), int(ctx.get("market_offset", 6)), d.hash()]
		for dir in 2:
			var ent := key * 2 + dir
			var draw := func(from: int, to: int) -> Array:
				var came: Array = []
				var last_ck := ""
				var last_b := -0x7FFFFFFF
				var last_dg := -1
				var mix: Dictionary = {}
				for n in range(from, to + 1):
					var tau := (float(n) + 0.8 * (RealmRng.draw_f01(seed, ent, STREAM, n, SALT_JITTER) - 0.5)) * H
					var bucket := int(floor(tau / MIX_BUCKET_MIN))
					var dg := roundi(danger_at(d, danger_list, tau) * 20.0) if not danger_list.is_empty() else 0
					if bucket != last_b or dg != last_dg:
						last_b = bucket
						last_dg = dg
						last_ck = "%s|%d|%d|%d" % [fp, dir, bucket, dg]
						mix = _mix_cache.get(last_ck, {})
					if mix.is_empty():
						var tb := (float(bucket) + 0.5) * MIX_BUCKET_MIN
						var hour := fposmod(tb, 1440.0) / 60.0
						var f := facts_at(d, base, ctx, tb)
						var w := RoadLifeMix.weights(d, klass, hour, f, tags, dir)
						var mpm := RoadLifeMix.mean_min_per_m(d, w)
						var lam := (RoadLifeMix.per_km(d, klass, hour, f, knob) * 0.5) / 1000.0 / maxf(mpm, 0.000001) if mpm > 0.0 else 0.0
						mix = {"w": w, "p": clampf(lam / lam_max, 0.0, 1.0)}
						_mix_cache[last_ck] = mix
					if RealmRng.draw_f01(seed, ent, STREAM, n, SALT_ACCEPT) >= float(mix["p"]):
						continue
					var kind := RoadLifeMix.pick(mix["w"] as Dictionary, RealmRng.draw_f01(seed, ent, STREAM, n, SALT_KIND))
					if kind != "":
						came.append([n, tau, kind])
				return came
			for c: Array in _who_set_out("%s|%d|%d|%s|%d" % [fp, seed, ent, str(H), danger_list.hash()], n0, n1, draw):
				if float(c[1]) > T:
					continue
				var spec: Dictionary = ks[c[2]]
				var p := _place(d, road, spec, String(c[2]), dir, int(c[0]), float(c[1]), T, seed, ent, pauses, halts, fled, rain_now, RoadLifeMix.in_camp_hours(d, fposmod(T, 1440.0) / 60.0, spec), hard_now)
				if p.is_empty():
					continue
				var s := float(p["s"])
				if s < s0 or s > s1:
					continue
				out.append(p)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	for c_v: Variant in ctx.get("chronicle", []) as Array:
		var c: Dictionary = (c_v as Dictionary).duplicate()
		var held := float(halts.get(String(c.get("sid", "")), 0.0))
		var on := maxf(0.0, T - float(c.get("t_at", T)) - held)
		var whole := bool(c.get("whole", false))       # on a way of the country (RoadRoutes): it camps at night and walks the whole road
		if whole:
			on = moving_min(d, float(c.get("t_at", T)), T, true, false, pauses, held)
		var cs := float(c.get("s_at", 0.0)) + float(c.get("heading", 1.0)) * RoadLifeMix.m_per_game_min(float(c.get("speed_mps", 1.0))) * on
		if whole:
			# On the crossroads itself it belongs to the road it goes on by, so it never stands there twice.
			var last := cs >= len_m if float(c.get("heading", 1.0)) > 0.0 else cs <= 0.0
			if cs < 0.0 or cs > len_m or last:
				continue
		elif cs < s0 or cs > s1:
			continue
		c["s"] = cs
		c["state"] = "halt" if bool(halts.get(String(c.get("sid", "")) + ":now", false)) else ("camp" if camp_now else "moving")
		c["road"] = String(road.get("id", ""))
		out.push_front(c)
	# The hard bound: never more than cap_per_km on any km of the shown stretch (each km counted from the road's
	# inner end; a stretch shorter than a km holds its share, rounded up, and one more). The Chronicle's own come first.
	var cap_km := RoadLifeMix.cap_per_km(d, klass)
	var bins: Dictionary = {}
	var kept: Array = []
	for p: Dictionary in out:
		var b := int(floor(float(p["s"]) / 1000.0))
		var lo := maxf(s0, float(b) * 1000.0)
		var hi := minf(s1, float(b + 1) * 1000.0)
		var cap := int(ceil(cap_km * clampf((hi - lo) / 1000.0, 0.0, 1.0))) + (1 if hi - lo < 999.0 else 0)
		if int(bins.get(b, 0)) >= cap and not bool(p.get("chronicle", false)):
			continue
		bins[b] = int(bins.get(b, 0)) + 1
		kept.append(p)
	out = kept
	return out


static func _place(d: Dictionary, road: Dictionary, spec: Dictionary, kind: String, dir: int, n: int, tau: float, T: float, seed: int,
		ent: int, pauses: Array, halts: Dictionary, fled: Dictionary, rain_now: bool, camp_now: bool, hard_now := false) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _place_q121(d, road, spec, kind, dir, n, tau, T, seed, ent, pauses, halts, fled, rain_now, camp_now, hard_now)
	ValleyLife.QE("road_parties._place", _qt)
	return _qr


static func _place_q121(d: Dictionary, road: Dictionary, spec: Dictionary, kind: String, dir: int, n: int, tau: float, T: float, seed: int,
		ent: int, pauses: Array, halts: Dictionary, fled: Dictionary, rain_now: bool, camp_now: bool, hard_now := false) -> Dictionary:
	var len_m := float(road["len"])
	var id := party_id(int(road.get("key", 0)), dir, n)
	var sid := str(id)
	var v := RoadLifeMix.m_per_game_min(float(spec.get("speed_mps", 1.0)))
	var camps := bool(spec.get("camps", true))
	var shelters := bool(spec.get("shelters", false))
	var halt := float(halts.get(sid, 0.0))
	if not shelters and bool(spec.get("shelters_hard", true)):      # cloud WE: hard weather stops all who have no need to go on
		pauses = pauses.filter(func(x: Array) -> bool: return x.size() > 2 and bool(x[2]))
		shelters = hard_now or not pauses.is_empty()
		rain_now = hard_now
	if camps and camp_now and bool(spec.get("indoors", false)):
		return {}                                        # behind a door till morning; then it goes on from there
	var a := moving_min(d, tau, T, camps, shelters, pauses, halt, spec)
	var place := pick_place(road, spec, seed, ent, n)
	var rt := bool(spec.get("round_trip", false))
	var s := -1.0
	var heading := 1.0
	if not rt:
		var x := v * a
		if x > len_m:
			return {}
		s = x if dir == 0 else len_m - x
		heading = 1.0 if dir == 0 else -1.0
	else:
		var a1 := len_m / v
		var dwell := float(spec.get("dwell_min", 0.0))
		var gap := dwell
		if dir == 0:
			gap += 2.0 * maxf(0.0, float(place.get("dist_m", len_m)) - len_m) / v
		if a < a1:
			s = v * a if dir == 0 else len_m - v * a
			heading = 1.0 if dir == 0 else -1.0
		elif a < a1 + gap:
			return {}                                # at the market, the pasture or the woods: off this road
		elif a < 2.0 * a1 + gap:
			var back := v * (a - a1 - gap)
			s = len_m - back if dir == 0 else back
			heading = -1.0 if dir == 0 else 1.0
		else:
			return {}
	var state := "moving"
	if fled.has(sid):
		var fd: Dictionary = fled[sid]
		var fv := RoadLifeMix.m_per_game_min(float((d.get("talk", {}) as Dictionary).get("flee_speed_mps", 2.6)))
		var hd := float(fd.get("heading", -heading))
		s = float(fd.get("s", s)) + hd * fv * maxf(0.0, T - float(fd.get("t", T)))
		heading = hd
		state = "flee"
		if s < 0.0 or s > len_m:
			return {}
	elif halt > 0.0 and bool(halts.get(sid + ":now", false)):
		state = "halt"
	elif camps and camp_now:
		state = "camp"
	elif shelters and rain_now:
		state = "shelter"
	if s < float(road.get("s0", 0.0)) or s > float(road.get("s1", len_m)):
		return {}                                    # off the stretch that is shown: neither named nor counted
	var outbound_leg := heading > 0.0
	var inner := String(road.get("inner_words", ""))
	var far := String(place.get("words", ""))
	var from := inner if outbound_leg else far
	var to := far if outbound_leg else inner
	var people_r: Array = spec.get("people", [1, 1]) as Array
	var people := RealmRng.draw_int_range(seed, ent, STREAM, n, SALT_SIZE, int(people_r[0]), int(people_r[1]))
	var an: Dictionary = spec.get("animals", {}) as Dictionary
	var animals := 0
	if not an.is_empty():
		var ar: Array = an.get("count", [0, 0]) as Array
		animals = RealmRng.draw_int_range(seed, ent, STREAM, n, SALT_SIZE + 1, int(ar[0]), int(ar[1]))
	return {"id": id, "sid": sid, "kind": kind, "road": String(road.get("id", "")), "s": s, "heading": heading, "state": state,
		"from": from, "to": to, "place_tag": String(place.get("tag", "")), "dist_m": float(place.get("dist_m", len_m)),
		"people": people, "names": names_of(seed, id, people), "animals": animals, "species": String(an.get("species", "")),
		"outfit": String(an.get("outfit", "")), "dog": bool(an.get("dog", false)), "rides": bool(spec.get("rides", false)),
		"trades": bool(spec.get("trades", false)), "chronicle": false, "speed_mps": float(spec.get("speed_mps", 1.0)),
		"round_trip": rt, "came_on": tau, "role": String(spec.get("role", "commoner")), "prop": String(spec.get("prop", "")),
		"teller": String(spec.get("teller", "traveller")), "walk_pose": String(spec.get("walk_pose", "")), "walk_pose_all": bool(spec.get("walk_pose_all", false)),
		"night_pose": String(spec.get("night_pose", "")), "lantern": bool(spec.get("lantern", false))}


## Which of the road's places a party of this kind is bound for (or comes from).
static func pick_place(road: Dictionary, spec: Dictionary, seed: int, ent: int, n: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = pick_place_q121(road, spec, seed, ent, n)
	ValleyLife.QE("road_parties.pick_place", _qt)
	return _qr


static func pick_place_q121(road: Dictionary, spec: Dictionary, seed: int, ent: int, n: int) -> Dictionary:
	var fits: Array = []
	var want: Array = spec.get("places", []) as Array
	for o_v: Variant in road.get("outer", []) as Array:
		var o: Dictionary = o_v
		if String(o.get("tag", "")) == "*" or String(o.get("tag", "")) in want:
			fits.append(o)
	if fits.is_empty():
		return {}
	return fits[RealmRng.draw_int_range(seed, ent, STREAM, n, SALT_PLACE, 0, fits.size() - 1)]


## The people's names (data/ai/ambient_barks.json road_names), stable per party.
static func names_of(seed: int, id: int, count: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = names_of_q121(seed, id, count)
	ValleyLife.QE("road_parties.names_of", _qt)
	return _qr


static func names_of_q121(seed: int, id: int, count: int) -> Array:
	var rn: Dictionary = AiData.load_doc("ambient_barks").get("road_names", {}) as Dictionary
	var given: Array = rn.get("given", ["Aldous"]) as Array
	var family: Array = rn.get("family", ["Ashby"]) as Array
	var out: Array = []
	var fam := String(RealmRng.pick_from(family, seed, id, NAME_STREAM, 1, 0))
	for i in maxi(1, count):
		out.append("%s %s" % [String(RealmRng.pick_from(given, seed, id, NAME_STREAM, 0, i)), fam])
	return out


## A pedlar's or a caravan's pack: [{id, words, price, stock}] (stock less what `bought` says was taken).
static func pack_of(d: Dictionary, seed: int, id: int, bought: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = pack_of_q121(d, seed, id, bought)
	ValleyLife.QE("road_parties.pack_of", _qt)
	return _qr


static func pack_of_q121(d: Dictionary, seed: int, id: int, bought: Dictionary) -> Array:
	var g: Dictionary = d.get("goods", {}) as Dictionary
	var all: Array = g.get("list", []) as Array
	var out: Array = []
	for i in all.size():
		var it: Dictionary = all[i]
		var r: Array = it.get("stock", [0, 1]) as Array
		var st := RealmRng.draw_int_range(seed, id, STREAM, SALT_STOCK, i, int(r[0]), int(r[1])) - int(bought.get(String(it["id"]), 0))
		if st > 0:
			out.append({"id": String(it["id"]), "words": String(it.get("words", it["id"])), "price": int(it.get("price", 1)), "stock": st})
		if out.size() >= int(g.get("per_pack", 3)):
			break
	return out


## A Chronicle party (caravan or army; x, z in voxels) as a party on `road` when its true distance from the
## market cross (`home_vox`) lies on the road and its bearing matches the road's (`road.bearing`, a unit Vector2
## from the inner end outward). Returns {} otherwise. `t_at`: the valley minute of this reading.
static func chronicle_on_road(d: Dictionary, road: Dictionary, cp: Dictionary, home_vox: Vector2, home_sid: int, t_at: float, names: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = chronicle_on_road_q121(d, road, cp, home_vox, home_sid, t_at, names)
	ValleyLife.QE("road_parties.chronicle_on_road", _qt)
	return _qr


static func chronicle_on_road_q121(d: Dictionary, road: Dictionary, cp: Dictionary, home_vox: Vector2, home_sid: int, t_at: float, names: Dictionary) -> Dictionary:
	var kind := String(cp.get("kind", ""))
	var cd: Dictionary = (d.get("chronicle", {}) as Dictionary).get(kind, {}) as Dictionary
	if cd.is_empty():
		return {}
	var rel := (Vector2(float(cp.get("x", 0)), float(cp.get("z", 0))) - home_vox) / 16.0
	var dist := rel.length()
	if dist > float(road.get("len", 0.0)):
		return {}
	var bearing: Vector2 = road.get("bearing", Vector2.ZERO)
	if dist > 1.0 and bearing != Vector2.ZERO and rel.normalized().dot(bearing) < float((d.get("chronicle", {}) as Dictionary).get("bearing_dot_min", 0.3)):
		return {}
	var out := chronicle_rec(d, cp, t_at, names)
	out["road"] = String(road.get("id", ""))
	out["s_at"] = dist
	out["dist_m"] = dist
	out["heading"] = -1.0 if int(cp.get("destination", cp.get("goal", 0))) == home_sid else 1.0
	return out


## What is the same of a Chronicle party wherever it is drawn: who they are, whence, whither and what they carry. {} for a kind
## the roads do not show.
static func chronicle_rec(d: Dictionary, cp: Dictionary, t_at: float, names: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = chronicle_rec_q121(d, cp, t_at, names)
	ValleyLife.QE("road_parties.chronicle_rec", _qt)
	return _qr


static func chronicle_rec_q121(d: Dictionary, cp: Dictionary, t_at: float, names: Dictionary) -> Dictionary:
	var kind := String(cp.get("kind", ""))
	var cd: Dictionary = (d.get("chronicle", {}) as Dictionary).get(kind, {}) as Dictionary
	if cd.is_empty():
		return {}
	var from := String(names.get(int(cp.get("origin", cp.get("home", 0))), names.get(0, "")))
	var to := String(names.get(int(cp.get("destination", cp.get("goal", 0))), names.get(0, "")))
	var id := int(cp.get("id", 0))
	var people_r: Array = cd.get("people", [2, 4]) as Array
	var people := clampi(int(cp.get("troops", people_r[0])), int(people_r[0]), int(people_r[1]))
	var an: Dictionary = cd.get("animals", {}) as Dictionary
	var animals := 0
	if not an.is_empty():
		animals = int((an.get("count", [1, 1]) as Array)[0])
	var out := {"id": -id, "sid": "c%d" % id, "kind": kind, "road": "", "s_at": 0.0, "t_at": t_at, "heading": 1.0,
		"from": from, "to": to, "place_tag": "settlement", "dist_m": 0.0, "people": people, "names": names_of(int(cp.get("id", 1)), id, people),
		"animals": animals, "species": String(an.get("species", "")), "outfit": String(an.get("outfit", "")), "dog": false, "rides": false,
		"trades": bool(cd.get("trades", false)), "chronicle": true, "chronicle_id": id, "speed_mps": float(cd.get("speed_mps", 1.0)), "round_trip": false,
		"role": String(cd.get("role", "merchant")), "prop": "", "teller": String(cd.get("teller", "traveller"))}
	if kind == "army":
		out["troops"] = int(cp.get("troops", people))   # as many as march; the road shows the head of the column
	return out
