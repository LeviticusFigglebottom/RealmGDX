class_name ValleyHamlet
extends Node3D
## Lane DG hamlet (docs/cloud/dg/HAMLET.md): three buildings and a hearth of the player's make a place with a name.
## The place is no system of its own: naming it founds a settlement of the Chronicle (SIM_CONTRACT 20.19, OP_P_PLACE),
## and the Chronicle feeds, taxes, robs, helps and remembers it as it does every town, and decides which household comes
## or goes, one at a time, and why. This node is the valley's side:
##   COUNTS   what stands round a hearth: ValleyWorks' closed and roofed groups and lane N's finished house (read only),
##            the hearth, a bed in each house, a fence on most sides, the distance to the road. By geometry, never a flag.
##   CARD     at the hearth: before three houses what is missing; then the name (proposals, or his own); then how the
##            place stands, in words: who lives here, what they lack, the common store, the levy, the ground rent.
##   NEWS     the Chronicle's events of the place, told and written in the journal.
##   PEOPLE   ValleyHamletPeople draws them and gives ValleyTalk who can be spoken to.
## One node under LivingValley (`of()`), built from ValleyEconomyBinding.after_world_ready. Per player slot, no
## singletons, RealmRng draws only; numbers and words from data/ai/player_hamlet.json; saved by ValleyHamletSave.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
signal place_founded(slot: int, place_id: int)
signal household_came(slot: int, household_id: int)
signal household_left(slot: int, household_id: int)

const PlayerWords := preload("res://ui/kit/player_words.gd")
const NODE_NAME := "ValleyHamlet"
const WORKS_NODE := "ValleyWorks"
const KIND := "hamlet"
const OP: StringName = &"player_place"
const VOX_PER_M := 16.0
const TICK_S := 0.5
const KEEP_MS := 1000
const TICKS_PER_DAY := 1440
const TICKS_PER_MONTH := 43200
const ACT_FOUND := 1
const ACT_STATE := 2
const ACT_RENAME := 3
const ACT_GIVE := 4
const ACT_ANSWER := 5
const T_SETTLEMENT := 3
const NAME_MIN := 2
const NAME_MAX := 40
## Chronicle EventKind numbers this node tells (chronicle/src/core_tokens.h).
## The hearth is a fire too (ValleyWorks): the place's card is asked first and offers the fire as one of its rows.
const FIRE_BIAS_DEG := 12.0
const EK_FAMINE := 17
const EK_FIRE_STARTED := 33
const EK_CAPTURED := 7
const EK_FOUNDED_PLACE := 107
const EK_FIRE_CONTAINED := 36
const EK_CAME := 108
const EK_LEFT := 109
const EK_RAIDED := 110
const EK_HELPED := 111
const EK_HELD := 112
const REASONS: Array[String] = ["none", "hunger", "fire", "war", "levy", "fear", "land", "regard", "no_roof", "sickness"]
const HAZARDS: Array[String] = ["none", "weather", "war", "bandits", "beasts"]
const SAFE_STEPS: Array[float] = [0.25, 0.4, 0.55, 0.7]

var host: Node = null
var world: ValleyWorld = null
## slot -> ValleyHamletSave.make_slot shape
var state: Dictionary = {}
var people: ValleyHamletPeople = null
var raid := ValleyHamletRaid.new(self)      # the raid the Chronicle tells of, met while it lasts
var blaze := ValleyHamletFire.new(self)     # the fire the Chronicle tells of, burning
var fallen := ValleyHamletFallen.new(self)  # who died in a raid, until they are buried and after
var last_toast := ""
var last_result: Dictionary = {}
var told: Array[Dictionary] = []          # what the player was told of the place, newest last ({kind, text, tick})
var card_choices: Array = []

var _card: InteractionCardPresenter = null
var _card_slot := 0
var _card_page := "hearth"
var _name_box: ValleyHamletNameBox = null
var _sent: Dictionary = {}                # slot -> the standing last sent to the Chronicle
var _places: Dictionary = {}              # slot -> the Chronicle's row (get_places), read once a step
var _places_tick := -1
var _accum := 0.0
var _seen_load := -1
var _clock_ref: WeakRef = null
var _works_ref: WeakRef = null
var _dirty := true
var _kept: Dictionary = {}               # the last survey (_survey_kept)
var _kept_slot := -1
var _kept_ms := 0
var _rolls_before := 0                    # names thought over before the place is a place (then in the saved record)
var _prev_sink := Callable()


static func of(p_host: Node) -> ValleyHamlet:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd of:90")
	if n is ValleyHamlet:
		return n as ValleyHamlet
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd of:92")
	var nb := ValleyHamlet.new()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd of:93")
	nb.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd of:94")
	nb.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd of:95")
	p_host.add_child(nb)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd of:96")
	return nb


static func data() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return AiData.load_doc("player_hamlet")


static func rule(key: String) -> float:
	var zzt := Time.get_ticks_usec()
	return float((data().get("rules", {}) as Dictionary).get(key, 0.0))


## A line of the data's words with `{name}` filled; a list gives its row `pick`.
static func word(key: String, args: Dictionary = {}, pick: int = 0) -> String:
	var zzt := Time.get_ticks_usec()
	var v: Variant = (data().get("words", {}) as Dictionary).get(key, "")
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd word:110")
	if v is Array:
		var a: Array = v
		return VoiceWords.fill(String(a[posmod(pick, a.size())]), args) if not a.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd word:113")
	return VoiceWords.fill(String(v), args)


static func why(side: String, reason: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	var t: Dictionary = (data().get("why", {}) as Dictionary).get(side, {})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd why:118")
	return VoiceWords.fill(String(t.get(reason, t.get("none", ""))), args)


func _slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get(&"local_slot")) if host != null else 0


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get(&"session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _session:127")
	return s as ValleySession if s is ValleySession else null


func _chronicle() -> Object:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _chronicle:132")
	var ch: Variant = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _chronicle:133")
	return ch as Object if ch is Object and is_instance_valid(ch) else null


## Whether this Chronicle can hold a founded place (a library from before OP_P_PLACE cannot).
func can_found() -> bool:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd can_found:139")
	return ch != null and ch.has_method(&"submit_place")


func _now() -> int:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _now:144")
	return int(ch.call(&"get_tick")) if ch != null else 0


# ------------------------------------------------------------------ building

func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	var zzt := Time.get_ticks_usec()
	if p_world == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd build:152")
	CommandOps.register(OP, CommandOps.Route.SIM, ["place", "action", "words", "text"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd build:153")
	world = p_world
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd build:154")
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd build:155")
	var ad := ValleyHamletSave.adapter_of(sess) if sess != null else null
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd build:156")
	if ad != null:
		ad.capture_slot = Callable(self, &"capture_slot")
		if ad.load_seq != _seen_load:
			_seen_load = ad.load_seq
			state.clear()
			_sent.clear()
			_places_tick = -1
			for s_v: Variant in ad.restored.keys():
				apply_restored(int(s_v), ad.take_restored(int(s_v)))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd build:165")
	if people == null or not is_instance_valid(people):
		people = ValleyHamletPeople.new()
		people.name = "People"
		add_child(people)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd build:169")
	people.setup(self, p_visuals)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd build:170")
	blaze.clear()                          # another valley's houses: what burns there is found again by its state
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd build:171")
	_wire()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd build:172")
	_dirty = true


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _exit_tree:177")
	var ad := ValleyHamletSave.adapter_of(sess) if sess != null else null
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _exit_tree:178")
	if ad != null:
		ad.capture_slot = Callable()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _exit_tree:180")
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _exit_tree:182")
	_close_name_box()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _exit_tree:183")
	host = null


## The clock and the works node may come after this one: looked for each step until both are there.
func _wire() -> void:
	var zzt := Time.get_ticks_usec()
	var c: Variant = host.get(&"living_clock") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _wire:189")
	if c is Object and is_instance_valid(c) and (_clock_ref == null or _clock_ref.get_ref() != c) and (c as Object).has_signal(&"chronicle_advanced"):
		(c as Object).connect(&"chronicle_advanced", _on_advanced)
		_clock_ref = weakref(c)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _wire:192")
	var w := _works()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _wire:193")
	if w != null and (_works_ref == null or _works_ref.get_ref() != w):
		for sig: StringName in [&"work_built", &"work_removed"]:
			if w.has_signal(sig):
				w.connect(sig, _on_work)
		_works_ref = weakref(w)


func _on_work(_slot_id: int, _rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_kept_slot = -1
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _on_work:202")
	_dirty = true


func _on_advanced(_from: int, _to: int, _days: int) -> void:
	var zzt := Time.get_ticks_usec()
	_dirty = true


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	raid.tick(dt)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _process:211")
	blaze.tick(dt)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _process:212")
	fallen.tick(dt)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _process:213")
	_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _process:214")
	if _accum < TICK_S or world == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _process:216")
	_accum = 0.0
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _process:217")
	_wire()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _process:218")
	if _dirty:
		_dirty = false
		for slot: int in _slots_here():
			send_standing(slot)
			tell_news(slot)


func _slots_here() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = [_slot()]
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _slots_here:227")
	for k: Variant in state.keys():
		if not (int(k) in out):
			out.append(int(k))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _slots_here:230")
	out.sort()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _slots_here:231")
	return out


# ------------------------------------------------------------------ what stands there (the one adapter to the builders)

func _works() -> Node:
	var zzt := Time.get_ticks_usec()
	return host.get_node_or_null(WORKS_NODE) if host != null else null


## Everything this lane reads of the builders, in one shape: {houses: [{id, centre, half, bed, own}], hearths: [{id, pos}],
## fences: [Vector3]}. ValleyWorks' records are those of docs/cloud/dg/CONTRACT.md; lane N's finished house is one house.
func standing(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"houses": [], "hearths": [], "fences": []}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd standing:244")
	var w := _works()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd standing:245")
	if w != null and w.has_method(&"works") and w.has_method(&"buildings"):
		var beds: Array[Vector3] = []
		for r_v: Variant in w.call(&"works", slot):
			var r: Dictionary = r_v
			var at := Vector3(float(r.get("x", 0.0)), float(r.get("y", 0.0)), float(r.get("z", 0.0)))
			match String(r.get("kind", "")):
				"hearth":
					(out["hearths"] as Array).append({"id": "w:" + str(r.get("id", "")), "pos": at})
				"fence":
					(out["fences"] as Array).append(at)
				"bed":
					beds.append(at)
		for b_v: Variant in w.call(&"buildings", slot):
			var b: Dictionary = b_v
			if not bool(b.get("roofed", true)) or not bool(b.get("door", true)):
				continue
			var c: Vector3 = b.get("centre", Vector3.ZERO)
			var h: Vector2 = b.get("half", Vector2(2.0, 2.0))
			var bed := false
			for p: Vector3 in beds:
				if absf(p.x - c.x) <= h.x and absf(p.z - c.z) <= h.y:
					bed = true
			var row := {"id": "w:" + str(b.get("id", "")), "centre": c, "half": h, "bed": bed, "own": false}
			if w.has_method(&"door_spots"):
				row.merge(w.call(&"door_spots", slot, b))
			(out["houses"] as Array).append(row)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd standing:271")
	var hs: Variant = host.get_node_or_null("ValleyHomestead") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd standing:272")
	if hs is ValleyHomestead:
		var home := hs as ValleyHomestead
		if home.phase(slot) == "home" and home.here(slot):
			var site: Dictionary = home.sites.get(home.site_of(slot), {})
			if site.has("pos"):
				var size: Array = (ValleyHomestead.cfg().get("plot", {}) as Dictionary).get("size", [11.0, 9.0])
				var furn: Dictionary = home.home(slot).get("furnishings", {})
				(out["houses"] as Array).append({"id": "n:home", "centre": site["pos"] as Vector3, "half": Vector2(float(size[0]), float(size[1])) * 0.5,
					"bed": String(furn.get("bed", "")) != "", "own": true})
				if String(furn.get("hearth", "")) != "":
					(out["hearths"] as Array).append({"id": "n:home", "pos": site.get("door", site["pos"]) as Vector3})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd standing:283")
	return out


## The place `slot` has or could have: round the hearth with the most houses in reach (his named hearth first).
## {ok, hearth: Vector3, houses, let (houses a settler can have), own, fenced, road_m, near_town}; {} with no hearth.
func survey(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := standing(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:290")
	var reach := rule("place_m")
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:291")
	var rec: Dictionary = state.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:292")
	var kept := Vector2(float(rec.get("hearth_x_cm", 0)), float(rec.get("hearth_z_cm", 0))) / 100.0
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:293")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:294")
	var best_w := -1
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:295")
	for h: Dictionary in st["hearths"]:
		var at: Vector3 = h["pos"]
		var near: Array = []
		for b: Dictionary in st["houses"]:
			var c: Vector3 = b["centre"]
			if Vector2(c.x - at.x, c.z - at.z).length() <= reach:
				near.append(b)
		var w := near.size() + (100 if not rec.is_empty() and Vector2(at.x, at.z).distance_to(kept) < 1.0 else 0)
		if w > best_w:
			best_w = w
			best = {"id": h["id"], "hearth": at, "houses": near}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:306")
	if best.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:308")
	var fire: Vector3 = best["hearth"]
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:309")
	var houses: Array = best["houses"]
	# His own house: lane N's when it stands here, else the one nearest the fire. It is never let to a settler.
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:311")
	var own := ""
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:312")
	var own_d := INF
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:313")
	for b2: Dictionary in houses:
		var c2: Vector3 = b2["centre"]
		var d := -1.0 if bool(b2["own"]) else Vector2(c2.x - fire.x, c2.z - fire.z).length()
		if d < own_d:
			own_d = d
			own = String(b2["id"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:319")
	var to_let: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:320")
	for b3: Dictionary in houses:
		if String(b3["id"]) != own and bool(b3["bed"]):
			to_let.append(b3)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:323")
	var sides := {}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:324")
	for f: Vector3 in st["fences"]:
		var v := Vector2(f.x - fire.x, f.z - fire.z)
		if v.length() <= reach and v.length() > 1.0:
			sides[posmod(int(floor((v.angle() + PI) / (PI / 4.0))), 8)] = true
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:328")
	var town := _town_near(fire)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:329")
	best["own"] = own
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:330")
	best["let"] = to_let
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:331")
	best["fenced"] = sides.size() >= int(rule("fence_sides"))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:332")
	best["road_m"] = _road_m(fire)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:333")
	best["near_town"] = Vector2(fire.x, fire.z).distance_to(town["pos"] as Vector2) < rule("town_gap_m")
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:334")
	best["ok"] = houses.size() >= int(rule("buildings")) and not bool(best["near_town"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd survey:335")
	return best


## Metres to the nearest road's edge; 999 when none is near (the ground field's cap is 99).
func _road_m(at: Vector3) -> int:
	var zzt := Time.get_ticks_usec()
	var d := world.road_edge_at(at.x, at.z) if world != null else 99.0
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _road_m:341")
	return 999 if d >= 98.0 else maxi(0, int(d))


## The walked town a spot lies nearest to: {sid, pos (its middle in the valley), name}.
func _town_near(at: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _town_near:347")
	var sid := s.active_settlement_id if s != null else 0
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _town_near:348")
	var pos := Vector2.ZERO
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _town_near:349")
	if s != null and world != null and world.region != null and not world.hamlet_places.is_empty():
		var p := RegionPlaces.nearest(world.hamlet_places, at.x, at.z)
		if not p.is_empty():
			pos = p["pos"] as Vector2
			var h: Dictionary = s.valley_map.hamlets[int(p["idx"])] if int(p["idx"]) < s.valley_map.hamlets.size() else {}
			sid = int(h.get("settlement_id", sid))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _town_near:355")
	return {"sid": sid, "pos": pos, "name": s.settlement_name(sid) if s != null else ""}


## The Chronicle's own spot for a spot in the valley: the town's, and the way walked from its middle.
func _chronicle_xz(at: Vector3) -> Vector2i:
	var zzt := Time.get_ticks_usec()
	var t := _town_near(at)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _chronicle_xz:361")
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _chronicle_xz:362")
	for s_v: Variant in ch.call(&"get_settlements"):
		if int((s_v as Dictionary).get("id", 0)) == int(t["sid"]):
			var off := (Vector2(at.x, at.z) - (t["pos"] as Vector2)) * VOX_PER_M
			return Vector2i(int((s_v as Dictionary).get("x", 0)) + int(off.x), int((s_v as Dictionary).get("z", 0)) + int(off.y))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _chronicle_xz:366")
	return Vector2i(-1, -1)


# ------------------------------------------------------------------ the Chronicle

## The slot's place as the Chronicle has it now ({} none): get_places' row of the slot's newest place.
func place(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd place:374")
	if ch == null or not ch.has_method(&"get_places"):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd place:376")
	var t := _now()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd place:377")
	if t != _places_tick:
		_places_tick = t
		_places.clear()
		for p_v: Variant in ch.call(&"get_places"):
			_places[int((p_v as Dictionary).get("slot", -1))] = p_v
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd place:382")
	var p: Dictionary = _places.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd place:383")
	return p if state.has(slot) else {}


static func town_sid(serial: int) -> int:
	var zzt := Time.get_ticks_usec()
	return (T_SETTLEMENT << 56) | serial


static func packed(sv: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return mini(24, (sv.get("let", []) as Array).size()) | (1 << 8) | ((1 << 16) if bool(sv.get("fenced", false)) else 0)


## Sends one act to the Chronicle through the session's CommandBus and runs it on until it has been taken (an hour at
## most, as the realm's other acts do). {ok, reason}.
func act(slot: int, action: int, args: PackedInt64Array, text: String = "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:398")
	if ch == null or not can_found():
		return {"ok": false, "reason": "no_binding"}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:400")
	var me := _person(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:401")
	if me == 0:
		return {"ok": false, "reason": "no_actor"}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:403")
	var pid := int(place(slot).get("id", 0))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:404")
	if action == ACT_FOUND:
		pid = 0
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:406")
	var chk := String(ch.call(&"place_check", me, pid, action, args, text))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:407")
	if chk != "ok":
		return {"ok": false, "reason": chk}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:409")
	var seq0 := _seq(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:410")
	var rej0: int = (ch.call(&"place_rejections", 0) as Array).size()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:411")
	var cmd_args := {"place": pid, "action": action, "words": Array(args), "text": text}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:412")
	var gs: Object = _session().get(&"game_session") as Object
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:413")
	var bus: CommandBus = gs.get(&"bus") as CommandBus if gs != null else null
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:414")
	if bus != null and bus.slots != null and bus.slots.is_active(slot):
		_prev_sink = bus.sim_sink
		bus.sim_sink = _on_sim_command
		var err := bus.submit(GameCommand.make(bus.slots.person_of(slot), OP, cmd_args, slot, int(bus.slots.row(slot).get("last_client_seq", 0)) + 1))
		if err == "":
			bus.flush()
		bus.sim_sink = _prev_sink
		_prev_sink = Callable()
		if err != "":
			return {"ok": false, "reason": err}
	else:
		_to_chronicle(slot, cmd_args)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:426")
	var t0 := _now()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:427")
	for k: int in [1, 2, 5, 15, 30, 60]:
		ch.call(&"run_to_tick", t0 + k)
		if _seq(slot) > seq0 or (ch.call(&"place_rejections", 0) as Array).size() > rej0:
			break
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:431")
	_places_tick = -1
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:432")
	var rej: Array = ch.call(&"place_rejections", 0)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:433")
	if rej.size() > rej0:
		return {"ok": false, "reason": String((rej.back() as Dictionary).get("reason", "other"))}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd act:435")
	return {"ok": _seq(slot) > seq0, "reason": "" if _seq(slot) > seq0 else "pending"}


func _on_sim_command(cmd: GameCommand) -> void:
	var zzt := Time.get_ticks_usec()
	if cmd.op == OP:
		_to_chronicle(cmd.slot, cmd.args)
	elif _prev_sink.is_valid():
		_prev_sink.call(cmd)


func _to_chronicle(slot: int, a: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_chronicle().call(&"submit_place", _person(slot), slot, int(a["place"]), int(a["action"]), PackedInt64Array(a["words"] as Array), String(a["text"]), _seq(slot))


func _row(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _row:451")
	if ch != null:
		for r_v: Variant in ch.call(&"players"):
			if int((r_v as Dictionary).get("slot", -1)) == slot and bool((r_v as Dictionary).get("active", false)):
				return r_v
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _row:455")
	return {}


func _person(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(_row(slot).get("person", 0))


func _seq(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(_row(slot).get("last_client_seq", 0)) + 1


## What stands there now, told to the Chronicle when it changed: houses to let, the hearth, the fence, the road.
func send_standing(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var p := place(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd send_standing:469")
	if p.is_empty() or not _in_this_valley(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd send_standing:471")
	var sv := survey(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd send_standing:472")
	var kept := _hearth_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd send_standing:473")
	var there := not sv.is_empty() and Vector2((sv["hearth"] as Vector3).x, (sv["hearth"] as Vector3).z).distance_to(Vector2(kept.x, kept.z)) < rule("place_m")
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd send_standing:474")
	var pack := packed(sv) if there else 0
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd send_standing:475")
	var road := int(sv["road_m"]) if there else int(p.get("road_m", 0))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd send_standing:476")
	var was := int(p.get("homes", 0)) | ((1 << 8) if bool(p.get("hearth", false)) else 0) | ((1 << 16) if bool(p.get("fenced", false)) else 0)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd send_standing:477")
	if pack == was and road == int(p.get("road_m", 0)):
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd send_standing:479")
	act(slot, ACT_STATE, PackedInt64Array([pack, road]))


## False while the valley walked now is not the one the slot's place stands in (region off: another town's country).
func _in_this_valley(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _in_this_valley:485")
	if s == null or world == null or world.region != null:
		return true
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _in_this_valley:487")
	return int((state.get(slot, {}) as Dictionary).get("town_serial", 0)) == (s.active_settlement_id & 0xFFFFFFFF)


func _hearth_of(slot: int) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = state.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _hearth_of:492")
	var x := float(r.get("hearth_x_cm", 0)) / 100.0
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _hearth_of:493")
	var z := float(r.get("hearth_z_cm", 0)) / 100.0
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _hearth_of:494")
	return Vector3(x, world.ground_y_at(x, z) if world != null else 0.0, z)


func found(slot: int, chosen: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var nm := chosen.strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd found:499")
	if not name_ok(nm):
		return {"ok": false, "reason": "name", "line": word("name_own_bad")}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd found:501")
	var sv := survey(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd found:502")
	if sv.is_empty() or not bool(sv["ok"]):
		return {"ok": false, "reason": "no_houses", "line": word("refused", {"why": word("why_no_houses")})}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd found:504")
	var at: Vector3 = sv["hearth"]
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd found:505")
	var xz := _chronicle_xz(at)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd found:506")
	var town := _town_near(at)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd found:507")
	var r := act(slot, ACT_FOUND, PackedInt64Array([xz.x, xz.y, packed(sv) if not (sv["let"] as Array).is_empty() else packed(sv) | 1, int(sv["road_m"])]), nm)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd found:508")
	if not bool(r["ok"]):
		var k := "why_" + String(r["reason"])
		return {"ok": false, "reason": r["reason"], "line": word("refused", {"why": word(k) if word(k) != "" else word("why_other")})}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd found:511")
	state[slot] = ValleyHamletSave.make_slot({"hearth_x_cm": roundi(at.x * 100.0), "hearth_z_cm": roundi(at.z * 100.0),
		"town_serial": int(town["sid"]) & 0xFFFFFFFF, "seen_event": int(_chronicle().call(&"event_count")), "rent_tick": _now()})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd found:513")
	_places_tick = -1
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd found:514")
	_dirty = true
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd found:515")
	_journal(slot, word("founded_journal", {"place": nm}), nm)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd found:516")
	place_founded.emit(slot, int(place(slot).get("id", 0)))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd found:517")
	return {"ok": true, "line": word("named", {"place": nm, "town": town["name"]})}


static func name_ok(nm: String) -> bool:
	var zzt := Time.get_ticks_usec()
	if nm.length() < NAME_MIN or nm.to_utf8_buffer().size() > NAME_MAX:
		return false
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd name_ok:523")
	for c in nm:
		if c.unicode_at(0) < 32 or c == "\"" or c == "\\":
			return false
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd name_ok:526")
	return true


## Four names to choose from, the same four for the same roll; none that a town of this world already has.
func proposals(slot: int, roll: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd proposals:532")
	var sd := int(s.get(&"world_seed")) if s != null else 1
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd proposals:533")
	var n: Dictionary = data().get("names", {})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd proposals:534")
	var taken := {}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd proposals:535")
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd proposals:536")
	if ch != null:
		for t_v: Variant in ch.call(&"get_settlements"):
			taken[String((t_v as Dictionary).get("name", ""))] = true
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd proposals:539")
	var me := player_name(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd proposals:540")
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd proposals:541")
	var i := 0
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd proposals:542")
	while out.size() < 4 and i < 40:
		var key := roll * 64 + i
		var nm := ""
		match (out.size() + i / 4) % 4:
			0, 2:
				nm = String(RealmRng.pick_from(n.get("whole", []) as Array, sd, slot + 1, RealmRng.STREAM_GEN_NAME, key, 0))
			1:
				nm = String(RealmRng.pick_from(n.get("heads", []) as Array, sd, slot + 1, RealmRng.STREAM_GEN_NAME, key, 1)) \
					+ String(RealmRng.pick_from(n.get("tails", []) as Array, sd, slot + 1, RealmRng.STREAM_GEN_NAME, key, 2))
			3:
				nm = VoiceWords.fill(String(RealmRng.pick_from(n.get("of", []) as Array, sd, slot + 1, RealmRng.STREAM_GEN_NAME, key, 3)), {"name": me}) if me != "" else ""
		i += 1
		if nm != "" and name_ok(nm) and not taken.has(nm) and not (nm in out):
			out.append(nm)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd proposals:556")
	return out


func player_name(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return PlayerWords.hero_name(slot).get_slice(" ", 0)


# ------------------------------------------------------------------ news of the place

## Tells `slot` what the Chronicle has written about the place since it was last told. Returns the number of lines.
func tell_news(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var p := place(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd tell_news:568")
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd tell_news:569")
	if p.is_empty() or ch == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd tell_news:571")
	var rec: Dictionary = state[slot]
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd tell_news:572")
	var total := int(ch.call(&"event_count"))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd tell_news:573")
	var from := int(rec["seen_event"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd tell_news:574")
	if from >= total:
		fallen.keep(slot)
		return 0
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd tell_news:577")
	rec["seen_event"] = total
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd tell_news:578")
	var pid := int(p["id"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd tell_news:579")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd tell_news:580")
	var news: Array = ch.call(&"events_since", from, 0.0, false)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd tell_news:581")
	for ev_v: Variant in news:
		var ev: Dictionary = ev_v
		if int(ev.get("place", 0)) != pid:
			continue
		var line := news_line(slot, p, ev)
		if int(ev["kind"]) == EK_FIRE_STARTED and blaze.told(slot, ev, news):
			line = word("fire_now", {"place": p["name"]})
		elif int(ev["kind"]) == EK_FIRE_CONTAINED:
			blaze.over(slot, ev)
		if int(ev["kind"]) == EK_RAIDED and raid.told(slot, ev):
			line = word("raid_now_dead" if int(ev.get("payload1", 0)) > 0 else "raid_now", {"place": p["name"], "who": word("who_" + HAZARDS[clampi(int(ev.get("subkind", 0)), 0, HAZARDS.size() - 1)])})
		if line == "":
			continue
		n += 1
		say(slot, line, int(ev["kind"]), int(ev["tick"]), int(ev["id"]))
		if int(ev["kind"]) == EK_RAIDED and int(ev.get("payload1", 0)) > 0:
			fallen.told(slot, ev)
		var hid := _actor_id(ev, 0)
		if int(ev["kind"]) == EK_CAME:
			household_came.emit(slot, hid)
		elif int(ev["kind"]) == EK_LEFT:
			household_left.emit(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd tell_news:603")
	fallen.keep(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd tell_news:604")
	return n


## One line about the place: kept, in his journal, and on the screen of whoever sits here.
func say(slot: int, line: String, kind: int, tick := -1, event := 0) -> void:
	var zzt := Time.get_ticks_usec()
	told.append({"kind": kind, "text": line, "tick": tick if tick >= 0 else _now(), "event": event})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd say:610")
	if told.size() > 40:
		told.pop_front()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd say:612")
	_journal(slot, line, place_name(slot))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd say:613")
	if slot == _slot():
		_toast(line)


func place_name(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return String(place(slot).get("name", ""))


static func _actor_id(ev: Dictionary, i: int) -> int:
	var zzt := Time.get_ticks_usec()
	var a: Array = ev.get("actors", [])
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _actor_id:623")
	return int((a[i] as Dictionary).get("id", 0)) if i < a.size() else 0


func news_line(_for_slot: int, p: Dictionary, ev: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var nm := String(p["name"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd news_line:628")
	var sub := int(ev.get("subkind", 0))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd news_line:629")
	match int(ev.get("kind", 0)):
		EK_CAME, EK_LEFT:
			var came := int(ev["kind"]) == EK_CAME
			var reason := REASONS[clampi(sub, 0, REASONS.size() - 1)]
			return word("came" if came else "left", {"family": family_words(_actor_id(ev, 0)), "place": nm, "n": int(ev.get("payload0", 1)),
				"town": town_name(_actor_id(ev, 1)), "why": why("come" if came else "leave", reason)})
		EK_RAIDED:
			return word("raided_dead" if int(ev.get("payload1", 0)) > 0 else "raided", {"place": nm, "who": word("who_" + HAZARDS[clampi(sub, 0, HAZARDS.size() - 1)])})
		EK_HELD:
			if raid.last_who == ValleyHamletRaid.BEASTS:
				return word("held_beasts", {"place": nm, "n": maxi(1, roundi(float(ev.get("payload0", 0)) / rule("units_per_measure")))})
			return word("held_all" if int(ev.get("payload1", 0)) >= 1000 else "held_part", {"place": nm, "n": maxi(1, roundi(float(ev.get("payload0", 0)) / rule("units_per_measure")))})
		EK_HELPED:
			return word("helped", {"place": nm, "town": town_name(_actor_id(ev, 0))})
		EK_FAMINE:
			return word("famine", {"place": nm})
		EK_FIRE_STARTED:
			return word("fire", {"place": nm})
		EK_CAPTURED:
			return word("captured", {"place": nm})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd news_line:649")
	return ""


func town_name(sid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd town_name:654")
	return s.settlement_name(sid) if s != null and sid != 0 else ""


## "The Harrows" (or "The Simards family"): the household's family name, made once from its id by the country's name rules.
func family_words(hid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var f := family_name(hid)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd family_words:660")
	return ScreenWords.w("valley.hamlet.the_family" if f.right(1) in ["s", "x", "z"] else "valley.hamlet.the_house", {"name": f})


func family_name(hid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd family_name:665")
	var sd := int(s.get(&"world_seed")) if s != null else 1
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd family_name:666")
	return HamletPeople.generate(_culture(), "family", sd, AiData.key_id("hh%d" % (hid & 0xFFFFFFFF)))


func _culture() -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _culture:671")
	return s.settlement_culture(s.active_settlement_id) if s != null else "hearthfolk"


# ------------------------------------------------------------------ interact

## The survey as it was at most KEEP_MS ago, or since a piece was set or taken: the interact rule asks every frame, and
## counting houses walks all their walls.
func _survey_kept(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var now := Time.get_ticks_msec()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _survey_kept:680")
	if _kept_slot != slot or now - _kept_ms > KEEP_MS:
		_kept_slot = slot
		_kept_ms = now
		_kept = survey(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _survey_kept:684")
	return _kept


## LivingValley.interact_candidates: a hearth of the slot's own, once a house stands by it.
func interact_candidates(pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd interact_candidates:690")
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd interact_candidates:691")
	var sv := _survey_kept(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd interact_candidates:692")
	if sv.is_empty() or (sv["houses"] as Array).is_empty():
		return out
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd interact_candidates:694")
	var at: Vector3 = sv["hearth"]
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd interact_candidates:695")
	if Vector2(pos.x - at.x, pos.z - at.z).length() <= rule("hearth_reach_m") and absf(pos.y - at.y) < 3.0:
		out.append({"id": "hamlet:hearth", "kind": KIND, "ref": "hearth", "pos": Vector3(at.x, pos.y, at.z), "reach": rule("hearth_reach_m"), "fixed": true,
			"bias_deg": FIRE_BIAS_DEG})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd interact_candidates:698")
	return out


func prompt() -> String:
	var zzt := Time.get_ticks_usec()
	var p := place(_slot())
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd prompt:703")
	return "[@interact] " + (word("prompt_hearth") if p.is_empty() else word("prompt_place", {"place": p["name"]}))


func interact(_t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	open_card(_slot(), "hearth")
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd interact:708")
	return true


func open_card(slot: int, page: String) -> void:
	var zzt := Time.get_ticks_usec()
	_card_slot = slot
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd open_card:713")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "HamletCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd open_card:719")
	_card.bind(host.get(&"hud_orchestrator"), slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd open_card:720")
	_show(page, "")
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd open_card:721")
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


func card() -> InteractionCardPresenter:
	var zzt := Time.get_ticks_usec()
	return _card


func choice_index(id: String) -> int:
	var zzt := Time.get_ticks_usec()
	for i in card_choices.size():
		if String((card_choices[i] as Dictionary)["id"]) == id:
			return i
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd choice_index:737")
	return -1


func _show(page: String, note: String) -> void:
	var zzt := Time.get_ticks_usec()
	_card_page = page
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _show:742")
	var spec := card_spec(_card_slot, page)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _show:743")
	card_choices = spec["choices"]
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _show:744")
	if note != "":
		spec["notice"] = {"title": String(spec["title"]), "text": note}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _show:746")
	spec["show_hints"] = true
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _show:747")
	spec["realm_material"] = "manuscript"
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _show:748")
	_card.present(spec)


## The hearth's card: {title, subtitle, body, facts, choices}. Pages: hearth, names, folk.
func card_spec(slot: int, page: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := place(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd card_spec:754")
	if page == "names":
		return _names_page(slot, p)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd card_spec:756")
	if page == "folk" and not p.is_empty():
		return _folk_page(p)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd card_spec:758")
	return _count_page(slot) if p.is_empty() or _abandoned(p) else _place_page(slot, p)


func _abandoned(p: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return not bool(p.get("hearth", true)) and int(p.get("population", 0)) == 0


func _count_page(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sv := survey(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _count_page:767")
	var n := (sv.get("houses", []) as Array).size()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _count_page:768")
	var need := int(rule("buildings"))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _count_page:769")
	var ready := n >= need
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _count_page:770")
	var body := word("count_%d" % clampi(n, 0, 2))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _count_page:771")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _count_page:772")
	if ready and bool(sv["near_town"]):
		body = word("too_near", {"n": n, "town": _town_near(sv["hearth"] as Vector3)["name"]})
	elif ready and not can_found():
		body = word("not_yet", {"n": n})
	elif ready:
		body = word("count_ready", {"n": n})
		choices.append({"id": "names", "text": word("name_it"), "hint": word("name_it_hint"), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _count_page:779")
	_fire_row(choices)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _count_page:780")
	choices.append({"id": "leave", "text": word("leave"), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _count_page:781")
	return {"title": word("hearth_title"), "subtitle": word("hearth_sub"), "body": body,
		"facts": [{"k": word("fact_houses"), "v": word("houses_of", {"n": n, "need": need})}], "choices": choices}


func _fire_row(choices: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var w := _works()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _fire_row:787")
	if w != null and w.has_method(&"open_card"):
		choices.append({"id": "fire", "text": word("fire_row"), "enabled": true})


func _names_page(slot: int, p: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _names_page:793")
	var names := proposals(slot, int((state.get(slot, {}) as Dictionary).get("name_rolls", 0)) if state.has(slot) else _rolls_before)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _names_page:794")
	for nm: String in names:
		choices.append({"id": "name:" + nm, "text": word("name_choice", {"name": nm}), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _names_page:796")
	choices.append({"id": "name_more", "text": word("name_more"), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _names_page:797")
	choices.append({"id": "name_own", "text": word("name_own"), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _names_page:798")
	choices.append({"id": "back", "text": word("back"), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _names_page:799")
	return {"title": word("name_title"), "subtitle": String(p.get("name", word("hearth_title"))), "body": word("name_body"), "facts": [], "choices": choices}


func souls_words(p: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var n := int(p["population"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd souls_words:804")
	var hh := int(p["households"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd souls_words:805")
	if n <= 1:
		return word("souls_%d" % maxi(0, n))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd souls_words:807")
	return word("souls_n", {"n": n, "h": word("house_1") if hh == 1 else word("house_n", {"n": hh})})


func _place_page(slot: int, p: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var needs: PackedStringArray = p["needs"]
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:812")
	var pop := int(p["population"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:813")
	var body := ""
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:814")
	if pop == 0:
		body = word("body_empty_ready" if needs.is_empty() else "body_empty_wait")
	elif float(p["safety"]) < SAFE_STEPS[0] or float(p["food_days"]) < 4.0 or not bool(p["hearth"]):
		body = word("body_leaving")
	elif needs.is_empty():
		body = word("body_folk")
	else:
		body = word("body_full" if needs.size() == 1 and needs[0] == "homes" else "body_folk_wait")
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:822")
	for k: String in needs:
		if not (k == "homes" and pop > 0):
			body += "\n\n" + word("need_" + k)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:825")
	var step := 0
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:826")
	for lim: float in SAFE_STEPS:
		if float(p["safety"]) >= lim:
			step += 1
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:829")
	var levy := roundi(float(p["levy_cp"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:830")
	var homes := int(p["homes"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:831")
	var days := int(p["food_days"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:832")
	var facts := [
		{"k": word("fact_people"), "v": souls_words(p)},
		{"k": word("fact_food"), "v": word("food_days", {"n": days}) if days > 0 else word("food_none")},
		{"k": word("fact_safety"), "v": word("safe_%d" % step)},
		{"k": word("fact_road"), "v": word("road_near", {"n": int(p["road_m"])}) if int(p["road_m"]) < 99 else word("road_far")},
		{"k": word("fact_beds"), "v": word("beds_free", {"n": maxi(0, homes - int(p["households"])), "all": homes}) if homes > 0 else word("beds_own")},
		{"k": word("fact_tax"), "v": word("tax_line", {"n": levy}) if levy > 0 else word("tax_none")},
	]
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:840")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:841")
	for good: Variant in ((data()["rules"] as Dictionary)["food_goods"] as Array):
		var have := _goods(slot, String(good))
		for n: int in [1, 5]:
			if have >= n:
				choices.append({"id": "give:%s:%d" % [good, n], "text": word("give_%d" % n, {"good": word("good_%s_%d" % [good, n])}), "hint": word("give_hint", {"have": have}), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:846")
	var due := rent_due(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:847")
	choices.append({"id": "rent", "text": word("rent", {"n": due}), "hint": word("rent_hint") if due > 0 else word("rent_none"), "enabled": due > 0})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:848")
	choices.append({"id": "folk", "text": word("folk"), "enabled": pop > 0})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:849")
	choices.append({"id": "names", "text": word("rename"), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:850")
	_fire_row(choices)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:851")
	choices.append({"id": "leave", "text": word("leave"), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:852")
	var realm := String(p["owner_name"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _place_page:853")
	return {"title": String(p["name"]), "subtitle": word("place_sub", {"souls": souls_words(p), "realm": realm}) if realm != "" else word("place_sub_free", {"souls": souls_words(p)}),
		"body": body, "facts": facts, "choices": choices}


func _folk_page(p: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rows: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _folk_page:859")
	for h_v: Variant in p["people"]:
		var h: Dictionary = h_v
		var n := (h["members"] as Array).size()
		var args := {"family": family_words(int(h["id"])), "heads": word("heads_1") if n == 1 else word("heads_n", {"n": n}), "town": town_name(int(h["from"])),
			"why": why("come", String(h["reason"]))}
		rows.append(word("folk_row" if int(h["from"]) != 0 else "folk_row_born", args))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _folk_page:865")
	return {"title": word("folk_title", {"place": p["name"]}), "subtitle": souls_words(p), "body": "\n\n".join(rows) if not rows.is_empty() else word("folk_none"),
		"facts": [], "choices": [{"id": "back", "text": word("back"), "enabled": true}]}


# ------------------------------------------------------------------ the player's choices

func _on_card_choice(choice_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _on_card_choice:875")
	if choice_id == "fire":
		_card.dismiss()
		_works().call(&"open_card", "hearth")
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _on_card_choice:879")
	if choice_id in ["names", "folk", "back"]:
		_show("hearth" if choice_id == "back" else choice_id, "")
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _on_card_choice:882")
	if choice_id == "name_own":
		_open_name_box()
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _on_card_choice:885")
	last_result = choose(_card_slot, choice_id)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _on_card_choice:886")
	var line := String(last_result.get("line", ""))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _on_card_choice:887")
	_show("names" if choice_id == "name_more" else "hearth", line)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _on_card_choice:888")
	if line != "" and bool(last_result.get("ok", false)):
		_toast(line)


func choose(slot: int, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if id == "name_more":
		if state.has(slot):
			(state[slot] as Dictionary)["name_rolls"] = int((state[slot] as Dictionary)["name_rolls"]) + 1
		else:
			_rolls_before += 1
		return {"ok": true, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd choose:899")
	if id.begins_with("name:"):
		return give_name(slot, id.substr(5))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd choose:901")
	if id == "rent":
		return take_rent(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd choose:903")
	if id.begins_with("give:"):
		return give_food(slot, id.get_slice(":", 1), int(id.get_slice(":", 2)))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd choose:905")
	return {"ok": false, "line": ""}


func give_name(slot: int, nm: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := place(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd give_name:910")
	if p.is_empty() or _abandoned(p):
		return found(slot, nm)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd give_name:912")
	if not name_ok(nm.strip_edges()):
		return {"ok": false, "line": word("name_own_bad")}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd give_name:914")
	var r := act(slot, ACT_RENAME, PackedInt64Array(), nm.strip_edges())
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd give_name:915")
	return {"ok": r["ok"], "line": word("renamed", {"place": nm.strip_edges()}) if bool(r["ok"]) else word("refused", {"why": word("why_name")})}


func _goods(slot: int, good: String) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _goods:920")
	return s.surfaces.goods_of(slot, StringName(good)) if s != null and s.surfaces != null else 0


## Food out of the pack into the place's store (the Chronicle's stock: 50 of its units a measure, as its markets).
func give_food(slot: int, good: String, n: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := place(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd give_food:926")
	if p.is_empty() or n <= 0 or _goods(slot, good) < n or not (good in ((data()["rules"] as Dictionary)["food_goods"] as Array)):
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd give_food:928")
	if float(p["food_days"]) >= rule("store_months_max") * 30.0:
		return {"ok": false, "line": word("give_full")}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd give_food:930")
	var r := act(slot, ACT_GIVE, PackedInt64Array([0 if good == "grain" else 1, n * int(rule("units_per_measure"))]))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd give_food:931")
	if not bool(r["ok"]):
		return {"ok": false, "line": word("refused", {"why": word("why_other")})}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd give_food:933")
	_session().surfaces.credit_goods(slot, StringName(good), -n)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd give_food:934")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd give_food:935")
	_dirty = true
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd give_food:936")
	return {"ok": true, "line": word("given", {"n": int(place(slot)["food_days"])})}


## Coppers under the hearthstone: a few a head and month since they were last taken, by how well the place does.
func rent_due(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var p := place(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd rent_due:942")
	if p.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd rent_due:944")
	var months := clampf(float(_now() - int((state[slot] as Dictionary)["rent_tick"])) / float(TICKS_PER_MONTH), 0.0, rule("rent_months_max"))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd rent_due:945")
	return int(float(p["population"]) * rule("rent_cp_head_month") * months * clampf(float(p["prosperity"]) * 1.5, 0.0, 1.0))


func take_rent(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var due := rent_due(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd take_rent:950")
	if due <= 0:
		return {"ok": false, "line": word("rent_none")}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd take_rent:952")
	(state[slot] as Dictionary)["rent_tick"] = _now()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd take_rent:953")
	_session().surfaces.credit_coin(slot, due)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd take_rent:954")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd take_rent:955")
	return {"ok": true, "n": due, "line": word("rent_taken", {"n": due})}


func _reconcile(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _reconcile:960")
	if s == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _reconcile:962")
	if s.purse != null:
		s.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _reconcile:964")
	var deeds: Variant = s.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _reconcile:965")
	if deeds != null and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)


func _open_name_box() -> void:
	var zzt := Time.get_ticks_usec()
	_close_name_box()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _open_name_box:971")
	_name_box = ValleyHamletNameBox.new()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _open_name_box:972")
	add_child(_name_box)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _open_name_box:973")
	_name_box.setup(word("name_title"), word("name_own_ph"), word("name_own_ok"), word("back"), NAME_MAX)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _open_name_box:974")
	_name_box.chosen.connect(_on_own_name)


func name_box() -> ValleyHamletNameBox:
	var zzt := Time.get_ticks_usec()
	return _name_box if _name_box != null and is_instance_valid(_name_box) else null


func _on_own_name(nm: String) -> void:
	var zzt := Time.get_ticks_usec()
	_close_name_box()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _on_own_name:983")
	if nm == "" or not card_open():
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _on_own_name:985")
	last_result = give_name(_card_slot, nm)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _on_own_name:986")
	_show("hearth" if bool(last_result["ok"]) else "names", String(last_result["line"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _on_own_name:987")
	if bool(last_result["ok"]):
		_toast(String(last_result["line"]))


func _close_name_box() -> void:
	var zzt := Time.get_ticks_usec()
	if _name_box != null and is_instance_valid(_name_box):
		_name_box.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _close_name_box:994")
	_name_box = null


func _on_card_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	_close_name_box()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _on_card_dismissed:999")
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _toast(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	last_toast = text
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _toast:1005")
	var h: Variant = host.get(&"hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _toast:1006")
	if h is Object and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)


func _journal(slot: int, body: String, nm: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd _journal:1012")
	if s != null and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": &"home", "title": word("journal_title", {"place": nm}), "body": body})
		s.surfaces.flush()


# ------------------------------------------------------------------ the towns' people speak of it

## The founded place's row by its Chronicle id, for the town's news (ValleyDeeds.take_town_news): {} when it is none.
static func founded_row(chronicle: Object, sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if chronicle == null or sid == 0 or not chronicle.has_method(&"get_places"):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd founded_row:1023")
	for p_v: Variant in chronicle.call(&"get_places"):
		if int((p_v as Dictionary).get("id", 0)) == sid:
			return p_v
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd founded_row:1026")
	return {}


static func any_founded(chronicle: Object) -> bool:
	var zzt := Time.get_ticks_usec()
	return chronicle != null and chronicle.has_method(&"get_places") and not (chronicle.call(&"get_places") as Array).is_empty()


## The people's store's own place for it, so that a rumour names it (made once a store; a new name is taken over).
static func store_place(store: Object, sid: int, nm: String) -> int:
	var zzt := Time.get_ticks_usec()
	var key := StringName("player_place_%d" % (sid & 0xFFFFFFFF))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd store_place:1036")
	var id := int(store.call(&"place_by_key", key))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd store_place:1037")
	if id == 0:
		return int(store.call(&"add_place", T_SETTLEMENT, &"settlement", nm, 0, key))
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd store_place:1039")
	((store.get(&"places") as Dictionary)[id] as Dictionary)["name"] = nm
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd store_place:1040")
	return id


# ------------------------------------------------------------------ saving

func capture_slot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyHamletSave.make_slot(state[slot] as Dictionary) if state.has(slot) else {}


func apply_restored(slot: int, d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	raid.clear()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd apply_restored:1051")
	blaze.clear()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd apply_restored:1052")
	fallen.clear()
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd apply_restored:1053")
	state.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd apply_restored:1054")
	if not d.is_empty():
		state[slot] = ValleyHamletSave.make_slot(d)
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd apply_restored:1056")
	_places_tick = -1
	zzt = LoadTrace.zz(zzt, "valley_hamlet.gd apply_restored:1057")
	_dirty = true
