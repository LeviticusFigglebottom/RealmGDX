class_name ValleyWaking
extends Node
## Lane N (docs/cloud/n/reach/waking.md): a night in the open that a real party near him breaks. One node under
## LivingValley (`ValleyWaking.of(valley)`, built by the lane-N hook in ValleyEconomyBinding.after_world_ready).
##   when    a night slept on his plot (ValleyHomestead.sleep_at_home, camp) or waited out under the sky
##           (ValleyRest.wait), away from the town's streets. About one such night in ten when a party is in hearing; never
##           the journey's first, never two in a row. A paid room and his own bed are never disturbed: that is what they
##           are for.
##   who     only a party the world has there at that minute: the road's (RoadLife.parties_near, the Chronicle's caravans
##           and hosts among them) or the band of the outlaw chief who holds the lookout (ValleyVillains' hook). None in
##           hearing: the night is whole. After the hours have passed the party is looked up again; gone is gone.
##   answer  hide (light, distance, the sneaking skill, hound, horse, weather; it may fail), speak (news, food, a toll),
##           fight (ValleyCombatEncounters' fighters through WildEncounters; travellers are robbed as on the road). Leaving
##           the card is hiding.
##   then    sleep on with what is left of the night, or stay up. Sleep mends only for the hours slept.
## Time moves only through ValleyOrientation.pass_minutes and after_rest. Drawn from the world's seed, the slot and the night
## (RealmRng); saved by ValleyWakingSave; words and numbers in data/ai/night_waking.json. Per player slot.

const NODE_NAME := "ValleyWaking"
const STREAM := RealmRng.STREAM_TRV_ENCOUNTER
const SALT := 0x57414B45              # "WAKE": the night's draw
const SALT_AT := 0x57414B41           # "WAKA": the minute the scan begins at
const SALT_HIDE := 0x57414B48         # "WAKH"
const SALT_WHO := 0x57414B57          # "WAKW": the band or the road; what they ask for
const TICK_S := 0.25

## Planted faults for the tests: "" | "first" (the first night too) | "row" (any night) | "stranger" (somebody when nobody is
## there) | "sky" (the Chronicle passes the hours, the sky does not) | "mend" (a broken night mends like a whole one) |
## "day" (a load does not bring the road's day back).
static var planted := ""
static var _doc: Dictionary = {}

var host: Node = null
var slots: Dictionary = {}             # slot -> {first, last, over} (ValleyWakingSave.make_slot's shape)
var last_line := ""
var last_result: Dictionary = {}
var card_choices: Array = []
var _card: InteractionCardPresenter = null
var _seen_load := -1
var _accum := 0.0


static func of(p_host: Node) -> ValleyWaking:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd of:45")
	if n is ValleyWaking:
		return n as ValleyWaking
	zzt = LoadTrace.zz(zzt, "valley_waking.gd of:47")
	var w := ValleyWaking.new()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd of:48")
	w.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_waking.gd of:49")
	w.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_waking.gd of:50")
	p_host.add_child(w)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd of:51")
	return w


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		_doc = AiData.load_doc("night_waking")
	zzt = LoadTrace.zz(zzt, "valley_waking.gd doc:57")
	return _doc


static func num(key: String) -> float:
	var zzt := Time.get_ticks_usec()
	return float(doc().get(key, 0.0))


## A line of the data's words; `sub` picks from a group of them ("other" when it has none of its own).
static func word(key: String, args: Dictionary = {}, sub := "") -> String:
	var zzt := Time.get_ticks_usec()
	var v: Variant = (doc().get("words", {}) as Dictionary).get(key, key)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd word:67")
	if v is Dictionary:
		v = (v as Dictionary).get(sub, (v as Dictionary).get("other", ""))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd word:69")
	return String(v).format(args)


# ------------------------------------------------------------------ the rules (pure)

## The night `minute` belongs to: noon to noon, by the day it began on.
static func night_of(minute: int) -> int:
	var zzt := Time.get_ticks_usec()
	return floori(float(minute - 720) / 1440.0)


## The first night of a journey that begins at `minute`: the one it is in, or the next.
static func first_night(minute: int) -> int:
	var zzt := Time.get_ticks_usec()
	return floori(float(minute - ValleyOrientation.WAKE_HOUR * 60) / 1440.0)


## Whether `night` is one that breaks if somebody is near: not among the first, not on the heels of the last, by the draw.
static func rolled(seed_v: int, slot: int, night: int, rec: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var first := int(rec.get("first", night))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd rolled:87")
	var last := int(rec.get("last", -1))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd rolled:88")
	if night < first + int(num("quiet_first_nights")) and planted != "first":
		return false
	zzt = LoadTrace.zz(zzt, "valley_waking.gd rolled:90")
	if last >= 0 and night - last < maxi(2, int(num("min_gap_nights"))) and planted != "row":
		return false
	zzt = LoadTrace.zz(zzt, "valley_waking.gd rolled:92")
	return RealmRng.draw_f01(seed_v, 9100 + slot, STREAM, night, SALT) < (0.5 if planted == "row" else num("chance"))


## The minutes of the passage [now, target] a waking may fall on, in the order they are looked at (from a drawn one on,
## round the window): some sleep before it, some night left after it, in the dark.
static func minutes_to_try(seed_v: int, slot: int, now: int, target: int) -> PackedInt32Array:
	var zzt := Time.get_ticks_usec()
	var out := PackedInt32Array()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd minutes_to_try:99")
	var night := night_of(now)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd minutes_to_try:100")
	var lo := maxi(now + int(num("after_min")), night * 1440 + int(num("from_h") * 60.0))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd minutes_to_try:101")
	var hi := mini(target - int(num("before_min")), (night + 1) * 1440 + int(num("to_h") * 60.0))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd minutes_to_try:102")
	var step := maxi(1, int(num("scan_min")))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd minutes_to_try:103")
	if hi < lo:
		return out
	zzt = LoadTrace.zz(zzt, "valley_waking.gd minutes_to_try:105")
	var n := (hi - lo) / step + 1
	zzt = LoadTrace.zz(zzt, "valley_waking.gd minutes_to_try:106")
	var from := RealmRng.draw_int_range(seed_v, 9100 + slot, STREAM, night, SALT_AT, 0, n - 1)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd minutes_to_try:107")
	for i in n:
		out.append(lo + ((from + i) % n) * step)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd minutes_to_try:109")
	return out


## Who wakes him, and when: {minute, ...the party} or {}. `near`: Callable(minute) -> the parties in hearing then, nearest
## first ({src, sid, kind, grp, dist, ...}).
static func plan(seed_v: int, slot: int, now: int, target: int, rec: Dictionary, near: Callable) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var night := night_of(now)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd plan:116")
	if target - now < int(num("min_passage_min")) or not rolled(seed_v, slot, night, rec):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd plan:118")
	for m: int in minutes_to_try(seed_v, slot, now, target):
		var ps: Array = near.call(m)
		if ps.is_empty() and planted == "stranger":
			ps = [{"src": "road", "sid": "0", "kind": "carter", "grp": "cart", "dist": 10.0}]
		if ps.is_empty():
			continue
		var p: Dictionary = ps[0]
		if ps.size() > 1 and String((ps[ps.size() - 1] as Dictionary)["src"]) == "band" and RealmRng.draw_f01(seed_v, 9100 + slot, STREAM, night, SALT_WHO) < num("band_share"):
			p = ps[ps.size() - 1]
		var out := p.duplicate()
		out["minute"] = m
		return out
	zzt = LoadTrace.zz(zzt, "valley_waking.gd plan:130")
	return {}


## The chance to lie unseen. `at`: {grp, dist, hour, hound, horse, weather, awake, sneak}.
static func hide_chance(at: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	var h: Dictionary = doc().get("hide", {})
	zzt = LoadTrace.zz(zzt, "valley_waking.gd hide_chance:136")
	var c := float((h.get("base", {}) as Dictionary).get(String(at["grp"]), 0.5)) + float(h.get("per_m", 0.0)) * float(at.get("dist", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd hide_chance:137")
	var hour := float(at.get("hour", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd hide_chance:138")
	if hour >= float(h.get("light_after_h", 5.0)) and hour < float(h.get("light_before_h", 21.0)):
		c += float(h.get("light", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd hide_chance:140")
	for k: String in ["hound", "horse", "weather", "awake"]:
		if bool(at.get(k, false)):
			c += float(h.get(k, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd hide_chance:143")
	return clampf(c + float(at.get("sneak", 0.0)), float(h.get("min", 0.1)), float(h.get("max", 0.95)))


## Health after `part` minutes of a night `total` long, when `miss` was missing as he lay down.
static func mended(hp: float, max_hp: float, miss: float, part: int, total: int) -> float:
	var zzt := Time.get_ticks_usec()
	return minf(max_hp, hp + miss * (1.0 if planted == "mend" else clampf(float(part) / float(maxi(1, total)), 0.0, 1.0)))


# ------------------------------------------------------------------ the world

func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	return host.get("session") as ValleySession if host != null else null


func _slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get("local_slot")) if host != null else 0


func _seed() -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _seed:163")
	return int(s.world_seed) if s != null else 0


func _actor() -> Node3D:
	var zzt := Time.get_ticks_usec()
	var a: Variant = host.get(&"player_actor") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _actor:168")
	return a as Node3D if a is Node3D and is_instance_valid(a) else null


func _provider(n: String) -> Object:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(host)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _provider:173")
	return vl.provider(n) if vl != null else null


func _roads() -> RoadLife:
	var zzt := Time.get_ticks_usec()
	return _provider("roadlife") as RoadLife


func _wild() -> WildEncounters:
	var zzt := Time.get_ticks_usec()
	return _provider("wild") as WildEncounters


func rec_of(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slots.has(slot):
		slots[slot] = {"first": first_night(ValleyOrientation.visible_minute(host)), "last": -1, "over": {}}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd rec_of:187")
	return slots[slot]


## Who stands over him, or the night still to be slept out ({} none).
func over(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return rec_of(slot)["over"]


func hound_near(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var a := _actor()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd hound_near:197")
	var fam := ValleyFamily.of(host)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd hound_near:198")
	for pk: Variant in fam.pets(slot):
		var sp := String((fam.pets(slot)[pk] as Dictionary).get("species", "hound"))
		var at: Vector3 = fam.pet_pos.get("%d:%s" % [slot, String(pk)], Vector3.INF)
		if sp != "cat" and at.is_finite() and a != null and at.distance_to(a.global_position) <= num("hound_near_m"):
			return true
	zzt = LoadTrace.zz(zzt, "valley_waking.gd hound_near:203")
	return false


func horse_near(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var a := _actor()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd horse_near:208")
	var m := ValleyMounts.of(host)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd horse_near:209")
	var hb := m.body(slot) if m.owns_horse(slot) else null
	zzt = LoadTrace.zz(zzt, "valley_waking.gd horse_near:210")
	return a != null and hb != null and hb.global_position.distance_to(a.global_position) <= num("horse_near_m")


## The outlaw chief's band, when it is on the lookout near him and not his own: its hook, {} otherwise.
func _band_hook(pos: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lk := ValleyVillains.LOOKOUT_POS
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _band_hook:216")
	var vil := _provider("villains") as ValleyVillains
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _band_hook:217")
	if vil == null or Vector2(lk.x - pos.x, lk.z - pos.z).length() > num("band_m") or AwayTown.is_away(_session()):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _band_hook:219")
	for h: Dictionary in vil.encounter_hooks(host, pos):
		if String(h.get("kind", "")) == "highwaymen" and int((h.get("facts", {}) as Dictionary).get("followers", 0)) >= 2:
			var out := h.duplicate(true)
			out["source"] = ValleyVillains.NAME
			return out
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _band_hook:224")
	return {}


## The parties in hearing of `pos` at the absolute minute `m`, nearest first, the band last.
func parties_at(slot: int, m: int, hear_m: float) -> Array:
	var zzt := Time.get_ticks_usec()
	var a := _actor()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd parties_at:230")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_waking.gd parties_at:231")
	if a == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_waking.gd parties_at:233")
	var pos := a.global_position
	zzt = LoadTrace.zz(zzt, "valley_waking.gd parties_at:234")
	var rl := _roads()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd parties_at:235")
	if rl != null:
		var log := RoadLifeLog.of(_session())
		var t := RoadLife.now_min(host) + float(m - ValleyOrientation.visible_minute(host))
		for p: Dictionary in rl.parties_near(host, pos, hear_m, t):
			var grp := String((doc().get("groups", {}) as Dictionary).get(String(p.get("kind", "")), ""))
			if grp == "" or String(p.get("state", "")) == "flee" or bool(log.memory_of(slot, String(p["sid"])).get("harmed", false)):
				continue
			var pp: Vector3 = p["pos"]
			out.append({"src": "road", "sid": String(p["sid"]), "kind": String(p["kind"]), "grp": grp, "p": p, "count": int(p.get("people", 1)),
				"dist": Vector2(pp.x - pos.x, pp.z - pos.z).length()})
		out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["dist"]) < float(y["dist"]) or (float(x["dist"]) == float(y["dist"]) and String(x["sid"]) < String(y["sid"])))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd parties_at:246")
	var hook := _band_hook(pos)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd parties_at:247")
	if not hook.is_empty():
		out.append({"src": "band", "sid": String(hook.get("ref", "")), "kind": "highwaymen", "grp": "band", "hook": hook, "dist": num("band_off_m"),
			"count": mini(4, maxi(1, int((hook["facts"] as Dictionary)["followers"])))})
	zzt = LoadTrace.zz(zzt, "valley_waking.gd parties_at:250")
	return out


## Whether a night here is a night in the open: above ground, out of the town's streets, nobody else in play to ask.
func _in_the_open(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var a := _actor()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _in_the_open:256")
	if a == null or _session() == null or slot != _slot() or bool(host.get("_in_dungeon")):
		return false
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _in_the_open:258")
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return false
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _in_the_open:260")
	return Vector2(a.global_position.x, a.global_position.z).length() >= num("streets_m") and ValleyRest.fight_refusal(host, slot) == ""


# ------------------------------------------------------------------ the break

## ValleyHomestead.sleep_at_home's hook. {} when nobody comes: the night goes on as ever.
func break_sleep(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var now := ValleyOrientation.visible_minute(host)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd break_sleep:268")
	return _break(slot, "sleep", now, now + ValleyOrientation.sleep_minutes(posmod(now, 1440)))


## ValleyRest.wait's hook. {} when nobody comes. {passed} (no "ok"): they were gone by then, so many minutes are over already.
func break_wait(slot: int, minutes: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var now := ValleyOrientation.visible_minute(host)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd break_wait:274")
	return _break(slot, "wait", now, now + minutes)


func _break(slot: int, mode: String, now: int, target: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _in_the_open(slot) or not over(slot).is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:280")
	var hound := hound_near(slot)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:281")
	var hear := num("hear_m") + (num("hound_hears_m") if hound else 0.0)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:282")
	var pl := plan(_seed(), slot, now, target, rec_of(slot), func(m: int) -> Array: return parties_at(slot, m, hear))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:283")
	if pl.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:285")
	var part := int(pl["minute"]) - now
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:286")
	_pass(part)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:287")
	var a := _actor()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:288")
	if _roads() != null:
		_roads().read_now(host, a.global_position)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:290")
	if _wild() != null:
		_wild().on_valley_tick(host, 0.0)              # whoever stood on the road before the night has long gone
	# The world as it is now has the last word: only who is really there wakes him.
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:293")
	var who: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:294")
	for p: Dictionary in parties_at(slot, ValleyOrientation.visible_minute(host), hear * 1.5):
		if String(p["src"]) == String(pl["src"]) and String(p["sid"]) == String(pl["sid"]):
			who = p
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:297")
	if planted == "stranger" and who.is_empty():
		who = pl
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:299")
	var v := {"name": "", "kind": "", "from": "", "to": ""}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:300")
	if String(who.get("src", "")) == "band":
		var e := _wild().stand_at(host, "highwaymen", who["hook"], _beside(ValleyVillains.LOOKOUT_POS, num("band_off_m")), int(who["count"])) if _wild() != null else {}
		if e.is_empty():
			who = {}
		else:
			v["name"] = String((who["hook"]["facts"] as Dictionary).get("chief", ""))
	elif who.has("p"):
		v = _roads().vars_of(who["p"])
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:308")
	if who.is_empty():
		return {"passed": part}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:310")
	var miss := _missing(slot)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:311")
	rec_of(slot)["last"] = night_of(now)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:312")
	rec_of(slot)["over"] = {"stage": "woken", "mode": mode, "src": String(who["src"]), "sid": String(who["sid"]), "kind": String(who["kind"]), "grp": String(who["grp"]),
		"name": String(v["name"]), "what": String(v["kind"]), "from": String(v["from"]), "to": String(v["to"]), "text": "", "found": 0,
		"hound": int(hound), "horse": int(horse_near(slot)), "dist": roundi(float(who["dist"])), "count": int(who.get("count", 1)),
		"woke": now + part, "wake": target, "slept": part if mode == "sleep" else 0, "total": target - now, "miss": roundi(miss.x * 100.0), "miss_s": roundi(miss.y * 100.0),
		"food": int(String(who["grp"]) in (doc().get("asks_food", []) as Array) and RealmRng.draw_f01(_seed(), 9100 + slot, STREAM, night_of(now), SALT_WHO + 1) < num("want_food"))}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:317")
	if mode == "sleep":
		_mend(slot, miss, part, target - now)
		ValleyNeeds.of(host).after_sleep(slot, -1, float(part) / 60.0)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:320")
	_present.call_deferred()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:321")
	var line := word("woken" if mode == "sleep" else "disturbed")
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:322")
	last_line = line
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _break:323")
	return {"ok": true, "woken": true, "line": line}


## Minutes on the sky and the Chronicle; the valley's clock reads the sky at once, for the roads are asked by it.
func _pass(minutes: int) -> void:
	var zzt := Time.get_ticks_usec()
	if minutes > 0:
		if planted == "sky":
			_session().chronicle.call(&"run_to_tick", int(_session().chronicle.call(&"get_tick")) + minutes)
		else:
			ValleyOrientation.pass_minutes(host, minutes)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _pass:333")
	var ad: Variant = host.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _pass:334")
	if ad is AiDirector and is_instance_valid(ad) and (ad as AiDirector).clock != null:
		(ad as AiDirector).clock.advance(0.0)


## A spot `off` metres from him toward `to`, on the ground.
func _beside(to: Vector3, off: float) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var p := _actor().global_position
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _beside:341")
	var d := Vector2(to.x - p.x, to.z - p.z)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _beside:342")
	var q := Vector2(p.x, p.z) + d.normalized() * minf(off, d.length())
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _beside:343")
	return Vector3(q.x, float((host.get("world") as ValleyWorld).ground_y_at(q.x, q.y)), q.y)


## What his body (x) and the purse's record of it (y) lack of whole.
func _missing(slot: int) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var out := Vector2.ZERO
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _missing:349")
	var vit := _vitals()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _missing:350")
	if vit != null:
		out.x = maxf(0.0, float(vit.get(&"max_hp")) - float(vit.get(&"hp")))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _missing:352")
	var sf := _session().surfaces
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _missing:353")
	if sf.has_player(slot):
		var ps := sf.player_state(slot)
		out.y = maxf(0.0, float(ps.get("max_hp", 100)) - float(ps.get("hp", 100)))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _missing:356")
	return out


func _vitals() -> Object:
	var zzt := Time.get_ticks_usec()
	var a := _actor()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _vitals:361")
	return a.get(&"vitals") as Object if a != null and a.get(&"vitals") is Object else null


func _mend(slot: int, miss: Vector2, part: int, total: int, from := Vector2(-1.0, -1.0)) -> void:
	var zzt := Time.get_ticks_usec()
	var vit := _vitals()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _mend:366")
	if vit != null:
		var hp := float(vit.get(&"hp")) if from.x < 0.0 else from.x
		vit.set(&"hp", mended(hp, float(vit.get(&"max_hp")), miss.x, part, total))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _mend:369")
	var sf := _session().surfaces
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _mend:370")
	if sf.has_player(slot):
		var ps := sf.player_state(slot)
		var hp_s := float(ps.get("hp", 100)) if from.y < 0.0 else from.y
		sf.set_hp(slot, roundi(mended(hp_s, float(ps.get("max_hp", 100)), miss.y, part, total)))


# ------------------------------------------------------------------ the card

func card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


func choice_ids() -> PackedStringArray:
	var zzt := Time.get_ticks_usec()
	var out := PackedStringArray()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd choice_ids:384")
	for c: Dictionary in card_choices:
		out.append(String(c["id"]))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd choice_ids:386")
	return out


## The road's party over him as the road has it now ({} for the band, or when it has gone).
func _party(o: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if String(o["src"]) != "road" or _roads() == null or _actor() == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _party:393")
	for p: Dictionary in _roads().parties_near(host, _actor().global_position, num("hear_m") * 3.0):
		if String(p["sid"]) == String(o["sid"]) and String(p.get("state", "")) != "flee":
			return p
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _party:396")
	return {}


func hide_odds(slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	var o := over(slot)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd hide_odds:401")
	var wx: Dictionary = _roads().get(&"_facts") if _roads() != null else {}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd hide_odds:402")
	return hide_chance({"grp": o["grp"], "dist": o["dist"], "hour": float(posmod(ValleyOrientation.visible_minute(host), 1440)) / 60.0, "hound": int(o["hound"]) > 0,
		"horse": int(o["horse"]) > 0, "weather": float(wx.get("storm", 0.0)) > 0.0 or float(wx.get("fog", 0.0)) > 0.0, "awake": String(o["mode"]) == "wait",
		"sneak": ValleySiege.sneak_with(_session(), slot, 0.0)})


func _wanted(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var law := ValleyLaw.of(_session())
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _wanted:409")
	return law != null and law.refuses_rest(slot)


func _money(cp: int) -> String:
	var zzt := Time.get_ticks_usec()
	return "%d %s" % [cp, String(RoadLifeMix.doc().get("money_word", ""))]


func card_spec(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var o := over(slot)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:418")
	var now := ValleyOrientation.visible_minute(host)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:419")
	var grp := String(o["grp"])
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:420")
	if String(o["stage"]) == "after":
		var on := "sleep_on" if String(o["mode"]) == "sleep" else "wait_on"
		return {"title": word("after_title"), "subtitle": "", "body": String(o["text"]) if String(o["text"]) != "" else word("after_none"),
			"facts": [{"k": word("fact_time"), "v": ValleyRest.clock_text(now)}, {"k": word("fact_wake"), "v": ValleyRest.clock_text(int(o["wake"]))}],
			"choices": [{"id": on, "text": word(on, {"wake": ValleyRest.clock_text(int(o["wake"]))}), "enabled": true, "hint": word("sleep_on_hint") if on == "sleep_on" else ""},
				{"id": "stay_up", "text": word("stay_up"), "enabled": true, "hint": word("stay_up_hint")}]}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:426")
	var v := {"name": o["name"], "chief": o["name"], "kind": o["what"], "from": o["from"], "to": o["to"], "count": o["count"]}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:427")
	var body := [word("body", v, grp)]
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:428")
	if int(o["found"]) > 0:
		body.append(word("found_band" if grp == "band" else "found"))
	elif grp in ["cart", "folk", "traveller"]:
		body.append(word("asks_food" if int(o["food"]) > 0 else "asks_fire"))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:432")
	for k: String in ["hound", "horse"]:
		if int(o[k]) > 0 and int(o["found"]) == 0:
			body.append(word(k))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:435")
	var purse := int(_session().surfaces.coin_of(slot)) if _session().surfaces.has_player(slot) else 0
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:436")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:437")
	if int(o["found"]) == 0:
		choices.append({"id": "hide", "text": word("hide"), "enabled": true, "hint": word("hide_hint", {"p": roundi(hide_odds(slot) * 100.0)})})
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:439")
	var wanted := grp == "watch" and _wanted(slot)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:440")
	choices.append({"id": "talk", "text": word("talk"), "enabled": not wanted, "hint": word("talk_wanted") if wanted else word("talk_hint", {}, grp)})
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:441")
	if int(o["food"]) > 0:
		var cost := int(RoadLifeMix.doc().get("help_cost", 3))
		choices.append({"id": "share", "text": word("share", {"cost": _money(cost)}), "enabled": purse >= cost, "hint": word("share_hint")})
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:444")
	if grp == "band":
		var toll := int((_live(slot).get("vars", {}) as Dictionary).get("toll", 0))
		choices.append({"id": "pay", "text": word("pay", {"cost": _money(toll)}), "enabled": purse >= toll and toll > 0, "hint": word("pay_hint")})
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:447")
	choices.append({"id": "fight", "text": word("fight"), "enabled": grp != "host", "hint": word("fight_hint", {}, grp if grp in ["band", "watch", "host"] else "robbery")})
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:448")
	if int(o["found"]) > 0:
		choices.append({"id": "lie", "text": word("lie"), "enabled": true, "hint": word("lie_hint", {}, grp)})
	zzt = LoadTrace.zz(zzt, "valley_waking.gd card_spec:450")
	return {"title": word("title", {}, grp), "subtitle": word("subtitle_" + String(o["mode"])), "body": " ".join(PackedStringArray(body)),
		"facts": [{"k": word("fact_time"), "v": ValleyRest.clock_text(now)}, {"k": word("fact_far"), "v": word("far_v", {"m": o["dist"]})}, {"k": word("fact_count"), "v": str(int(o["count"]))}],
		"choices": choices}


## The slot's live encounter on the road's field (WildEncounters).
func _live(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _wild().live_of(slot) if _wild() != null else {}


func _present() -> void:
	var zzt := Time.get_ticks_usec()
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _present:462")
	if host == null or not is_inside_tree() or over(slot).is_empty() or String(over(slot)["stage"]) == "fight":
		return
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _present:464")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "WakingCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _present:470")
	_card.bind(host.get("hud_orchestrator"), slot)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _present:471")
	var spec := card_spec(slot)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _present:472")
	card_choices = spec["choices"]
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _present:473")
	spec["show_hints"] = true
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _present:474")
	spec["realm_material"] = "manuscript"
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _present:475")
	_card.present(spec)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _present:476")
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _on_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	for c: Dictionary in card_choices:
		if String(c["id"]) == id and bool(c["enabled"]):
			last_result = choose(_slot(), id)
			_after_choice()
			return


## Leaving the card: he lies still (found already, he says nothing); with the night to be slept out, he stays up.
func _on_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	var o := over(_slot())
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _on_dismissed:491")
	if o.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _on_dismissed:493")
	last_result = choose(_slot(), "stay_up" if String(o["stage"]) == "after" else ("lie" if int(o["found"]) > 0 else "hide"))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _on_dismissed:494")
	_after_choice()


func _after_choice() -> void:
	var zzt := Time.get_ticks_usec()
	var o := over(_slot())
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _after_choice:499")
	if o.is_empty() or String(o["stage"]) == "fight":
		if card_open():
			_card.dismiss()
		if host.has_method(&"sync_modal_input_state"):
			host.call(&"sync_modal_input_state", true)
	else:
		_present.call_deferred()


## Carries out `id` of the card now. Returns {ok, id, text, ...}.
func choose(slot: int, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var o := over(slot)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd choose:511")
	if o.is_empty():
		return {"ok": false, "error": "nobody"}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd choose:513")
	if String(o["stage"]) == "after":
		return _night_out(slot, id)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd choose:515")
	if String(o["stage"]) != "woken":
		return {"ok": false, "error": "a fight"}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd choose:517")
	var grp := String(o["grp"])
	zzt = LoadTrace.zz(zzt, "valley_waking.gd choose:518")
	match id:
		"hide":
			if int(o["found"]) > 0:
				return {"ok": false, "error": "found"}
			var p := hide_odds(slot)
			if not RealmRng.draw_chance(_seed(), 9100 + slot, STREAM, int(rec_of(slot)["last"]), SALT_HIDE, p):
				o["found"] = 1
				return {"ok": true, "id": id, "hid": false, "odds": p}
			if grp == "band" and _wild() != null:
				_wild().pass_by(host)
			var fire := String(_party(o).get("state", "")) == "camp"          # they lie by the road themselves tonight
			_pass(int(num("hide_min")))
			return _answered(slot, {"ok": true, "id": id, "hid": true, "odds": p, "text": word("hid", {}, "camp" if fire else grp)})
		"talk", "share":
			if grp == "band":
				return _answered(slot, _of_wild("talk", id))
			if grp == "watch" and _wanted(slot):
				return {"ok": false, "error": "wanted"}
			var p2 := _party(o)
			if p2.is_empty():
				return _answered(slot, {"ok": true, "id": id, "text": word("gone")})
			var r := _roads().answer(host, p2, "help" if id == "share" else "news")
			if not bool(r.get("ok", false)) and id == "share":
				return {"ok": false, "error": String(r.get("error", ""))}
			_pass(int(num("talk_min")))
			var text := word("fed", {"thanks": String(r.get("text", ""))}) if id == "share" else (word("sat", {"name": o["name"], "news": String(r["text"])}) if String(r.get("text", "")) != "" \
				else word("sat_plain", {"name": o["name"]}))
			return _answered(slot, {"ok": true, "id": id, "text": text, "money_delta": int(r.get("money_delta", 0))})
		"pay":
			if grp != "band":
				return {"ok": false, "error": "no toll"}
			var rp := _of_wild("pay", id)
			return _answered(slot, rp) if bool(rp.get("ok", false)) else rp
		"lie":
			if grp == "band":
				return _answered(slot, _of_wild("talk", id))
			return _answered(slot, {"ok": true, "id": id, "text": word("left_be")})
		"fight":
			return _fight(slot, o)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd choose:557")
	return {"ok": false, "error": "unknown_choice"}


## The band answered by the road encounter's own choice: its odds, toll, wounds, words and what the chief makes of it.
func _of_wild(choice: String, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _live(_slot()).is_empty():
		return {"ok": true, "id": id, "text": word("gone")}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _of_wild:564")
	var r := _wild().choose(host, choice)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _of_wild:565")
	r["id"] = id
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _of_wild:566")
	return r


func _fight(slot: int, o: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var grp := String(o["grp"])
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _fight:571")
	if grp == "host":
		return {"ok": false, "error": "a host"}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _fight:573")
	if grp == "band" or grp == "watch":
		if grp == "watch":
			var p := _party(o)
			if p.is_empty():
				return _answered(slot, {"ok": true, "id": "fight", "text": word("gone")})
			if _wild() == null or _wild().stand_at(host, "patrol", {}, _beside(p["pos"], num("band_off_m")), mini(4, int(o["count"]))).is_empty():
				return {"ok": false, "error": "no field"}
			_roads().off_the_road(host, p)
		var r := _of_wild("fight", "fight")
		if bool(r.get("fight", false)):
			o["stage"] = "fight"
			return r
		return _answered(slot, r)
	# Nobody who carries a blade for it: robbed as on the road (RoadLife's threat), and a Chronicle's caravan as a raid.
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _fight:587")
	var p2 := _party(o)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _fight:588")
	if p2.is_empty():
		return _answered(slot, {"ok": true, "id": "fight", "text": word("gone")})
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _fight:590")
	var r2 := _roads().answer(host, p2, "threaten")
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _fight:591")
	r2["id"] = "fight"
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _fight:592")
	if int(p2.get("chronicle_id", 0)) != 0 and String(p2["kind"]) == "caravan":
		r2["deed"] = _session().perform_deed(slot, "raid_caravan", {"caravan_id": int(p2["chronicle_id"]), "advance_days": 0})
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _fight:594")
	return _answered(slot, r2)


## The party is answered: what is left is the night. No card when there is none left, or he has a fight on his hands.
func _answered(slot: int, res: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var o := over(slot)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _answered:600")
	o["stage"] = "after"
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _answered:601")
	o["text"] = String(res.get("text", ""))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _answered:602")
	if String(o["text"]) != "" and String(o["grp"]) != "band" and String(res.get("id", "")) != "fight" and _session().surfaces.has_player(slot):
		_session().surfaces.submit(slot, &"add_journal", {"kind": &"road", "title": word("journal_title"), "body": String(o["text"])})
		_session().surfaces.flush()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _answered:605")
	if int(o["wake"]) - ValleyOrientation.visible_minute(host) < 15:
		_toast(String(o["text"]))
		_night_out(slot, "stay_up")
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _answered:608")
	return res


## Sleeping (or waiting) on until first light, or staying up.
func _night_out(slot: int, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var o := over(slot)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _night_out:614")
	var now := ValleyOrientation.visible_minute(host)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _night_out:615")
	var why := ValleyRest.fight_refusal(host, slot)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _night_out:616")
	if id in ["sleep_on", "wait_on"] and why != "":
		_toast(why)
		return {"ok": false, "error": "fight", "line": why}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _night_out:619")
	rec_of(slot)["over"] = {}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _night_out:620")
	var sf := _session().surfaces
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _night_out:621")
	var left := maxi(0, int(o["wake"]) - now)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _night_out:622")
	match id:
		"sleep_on":
			var vit := _vitals()
			var hp := Vector2(float(vit.get(&"hp")) if vit != null else 0.0, float(sf.player_state(slot).get("hp", 100)) if sf.has_player(slot) else 0.0)
			var before := int(sf.player_state(slot).get("rest_count", 0)) if sf.has_player(slot) else 0
			sf.rest_at_home(slot, &"plot", clampi(roundi(float(int(o["slept"]) + left) / 60.0), 1, 24))
			ValleyOrientation.after_rest(host, before)
			_mend(slot, Vector2(float(o["miss"]), float(o["miss_s"])) / 100.0, left, int(o["total"]), hp)     # not whole: by the hours slept
			ValleyNeeds.of(host).after_sleep(slot, before, float(left) / 60.0)
			_toast(word("slept_on"))
			if host.has_method(&"request_valley_autosave"):
				host.call(&"request_valley_autosave", AutosaveManager.TRIGGER_SLEEP, ValleyHomestead.word("home_sub"), true)
		"wait_on":
			_pass(left)
			_toast(word("waited_on"))
		_:
			if int(o["slept"]) > 0 and _session().surfaces.slots.count() <= 1:
				sf.world_hour += roundi(float(int(o["slept"])) / 60.0)
			_toast(word("stayed_up"))
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _night_out:641")
	return {"ok": true, "id": id, "text": last_line, "left": left}


func _toast(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	last_line = text
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _toast:646")
	var hud: Variant = host.get(&"hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _toast:647")
	if text != "" and hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


# ------------------------------------------------------------------ the clock, the save

func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _process:655")
	if _accum < TICK_S or _session() == null or not bool(host.get("_ready_done")):
		return
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _process:657")
	_accum = 0.0
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _process:658")
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _process:659")
	var o := over(slot)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _process:660")
	if _roads() != null:
		_roads().held_sid = String(o["sid"]) if not o.is_empty() and String(o["stage"]) == "woken" and String(o["src"]) == "road" else ""
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _process:662")
	if o.is_empty() or WildEncounterLog.of(_session()).has_loaded(slot):
		return                                             # a load's own encounter stands up first (WildEncounters)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _process:664")
	if String(o["stage"]) == "fight":
		_tick_fight(slot, o)
	elif not card_open() and not bool(host.call(&"_is_any_modal_open")):
		if String(o["src"]) == "band" and String(o["stage"]) == "woken" and _live(slot).is_empty():
			_answered(slot, {"ok": true, "text": word("gone")})
		_present()


## The fight is WildEncounters'. Over, and he on his feet by his camp: the rest of the night is his again.
func _tick_fight(slot: int, o: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var a: Variant = host.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _tick_fight:675")
	var e := _live(slot)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _tick_fight:676")
	if a is RigActor and (a as RigActor).is_down():
		rec_of(slot)["over"] = {}                          # beaten: the defeat has its own story and its own hours
		return
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _tick_fight:679")
	if String(e.get("state", "")) == "fighting":
		return
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _tick_fight:681")
	var gone := e.is_empty() or _actor() == null or (e["pos"] as Vector3).distance_to(_actor().global_position) > num("camp_left_m")
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _tick_fight:682")
	if gone or int(o["wake"]) - ValleyOrientation.visible_minute(host) < 15:
		rec_of(slot)["over"] = {}                          # he ran from his camp, or it is morning
		return
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _tick_fight:685")
	if ValleyRest.fight_refusal(host, slot) != "" or bool(host.call(&"_is_any_modal_open")):
		return
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _tick_fight:687")
	var out: Dictionary = _wild().last_outcome if _wild() != null else {}
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _tick_fight:688")
	o["stage"] = "after"
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _tick_fight:689")
	o["text"] = String(out.get("text", "")) if String(out.get("text", "")) != "" else word("fought")
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _tick_fight:690")
	_present()


## After every world build (boot, Continue, a quick load): the records a load brought.
func build() -> void:
	var zzt := Time.get_ticks_usec()
	var ad := ValleyWakingSave.adapter_of(_session())
	zzt = LoadTrace.zz(zzt, "valley_waking.gd build:696")
	if ad == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_waking.gd build:698")
	if ad.load_seq != _seen_load:
		var from: Dictionary = ad.restored if not ad.restored.is_empty() or _seen_load >= 0 else ad._slots     # a valley built again on the same journey
		_seen_load = ad.load_seq
		slots.clear()
		for sk: Variant in from.keys():
			slots[int(sk)] = ValleyWakingSave.read_slot(from[sk])
		ad.restored.clear()
		var rig := _sky()
		if ad.road_day >= 0 and rig != null and planted != "day":
			rig.set_day(ad.road_day)
			var dir: Variant = host.get(&"ai_director")
			if dir is AiDirector and is_instance_valid(dir) and (dir as AiDirector).clock != null:
				(dir as AiDirector).clock.advance(0.0)
	zzt = LoadTrace.zz(zzt, "valley_waking.gd build:711")
	ad.capture_slot = capture_slot
	zzt = LoadTrace.zz(zzt, "valley_waking.gd build:712")
	ad.capture_day = _road_day
	zzt = LoadTrace.zz(zzt, "valley_waking.gd build:713")
	rec_of(_slot())


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	var ad := ValleyWakingSave.adapter_of(_session())
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _exit_tree:718")
	if ad != null and ad.capture_slot == Callable(self, &"capture_slot"):
		for sk: Variant in slots.keys():
			ad.to_dict(int(sk))
		ad.capture_slot = Callable()
		ad.save_shared_dict()
		ad.capture_day = Callable()


func _sky() -> AtmosphereRig:
	var zzt := Time.get_ticks_usec()
	var r: Variant = host.get(&"atmosphere_rig") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_waking.gd _sky:728")
	return r as AtmosphereRig if r is AtmosphereRig and is_instance_valid(r) else null


func _road_day() -> int:
	var zzt := Time.get_ticks_usec()
	return _sky().get_day() if _sky() != null else -1


func capture_slot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyWakingSave.make_slot(slots[slot]) if slots.has(slot) else {}
