class_name DbBossFight
extends RefCounted
## Cloud DB item 2: the rules of one boss fight, without a body or a room (pure, deterministic; the live glue is
## DbBossLive). It knows the boss's phases and when they come (by its health), what each wind-up is (a plain blow
## or the phase's signature, every `signature_every` blows), how long the player is shown it, how hard it lands,
## what the room does as a phase begins, and how much a blow hurts it (its ward, its weakness, whether the striker
## knows it). Tested with planted faults in tests/test_db_bosses_unit.gd.

var def: Dictionary = {}
var R: Dictionary = {}                 # the rules (DbBossBook.rules())
var phase := 0
var warded := false
var anchors_left := 0
var dark := false
var tell_add_s := 0.0                  # what the place gives him who fights there (light to see by): every tell this much longer
var drop: Array = []                   # room actions the arena is too tight for (DbBossBook.arena)


func _init(p_def: Dictionary = {}, p_rules: Dictionary = {}, p_drop: Array = []) -> void:
	def = p_def
	R = p_rules if not p_rules.is_empty() else DbBossBook.rules()
	drop = p_drop


func phases() -> Array:
	return def.get("phases", [])


func phase_row(i := -1) -> Dictionary:
	var ph := phases()
	var k := phase if i < 0 else i
	return ph[clampi(k, 0, ph.size() - 1)] if not ph.is_empty() else {}


## The phase a boss with `frac` of its health left is in (0 = the first).
func phase_at(frac: float) -> int:
	var ph := phases()
	var out := 0
	for i in ph.size():
		if frac <= float((ph[i] as Dictionary).get("at", 1.0)) + 1e-6:
			out = i
	return out


## Its health is now `frac` of the whole: the phases it passed into, in order, each
## {phase, room: [actions it starts (less the ones the arena drops)], reel_s}. Phases never go back.
func on_hp(frac: float) -> Array:
	var out: Array = []
	var to := phase_at(frac)
	while phase < to:
		phase += 1
		var room: Array = []
		for a: Variant in phase_row().get("room", []):
			if not drop.has(String(a)):
				room.append(String(a))
		if room.has("ward"):
			warded = true
		out.append({phase = phase, room = room, reel_s = float(R.get("phase_reel_s", 1.4))})
	return out


## The actions the first phase starts (it begins with the fight).
func opening_room() -> Array:
	var room: Array = []
	for a: Variant in phase_row(0).get("room", []):
		if not drop.has(String(a)):
			room.append(String(a))
	if room.has("ward"):
		warded = true
	return room


## A boss with named strokes (def.strokes, a phase's `strokes` its order of them): the `n`th wind-up is one of them, {}
## for a boss without. A stroke has its own numbers and so its own answer:
##   windup_k, damage_k   its tell and its weight, on top of the phase's
##   guard_break          no guard holds it
##   cone_deg             it lands only this wide about the line he committed to (0: all round): step off the line
##   reach_add_m          how much further (or less) than the body's own reach: step back from a short one
##   commit_s             he turns after the hero until this long before it lands, then the line stands
##   big                  a stroke worth a warning: its tell is longer for one who knows the weakness
func stroke(n: int) -> Dictionary:
	var order: Array = phase_row().get("strokes", [])
	if order.is_empty() or n <= 0:
		return {}
	var id := String(order[(n - 1) % order.size()])
	var st: Dictionary = (def.get("strokes", {}) as Dictionary).get(id, {})
	if st.is_empty():
		return {}
	var out := st.duplicate()
	out["id"] = id
	return out


## The `n`th wind-up of the fight (1 = the first), its base length `base_s` (the body's own), the striker's knowledge:
## {s: how long it is shown, sig: "" or the signature's id, deal_k, guard_break, gaze}. Bounded by rules.tell_s.
func windup(n: int, base_s: float, known: bool) -> Dictionary:
	var row := phase_row()
	var every := maxi(1, int(row.get("every", R.get("signature_every", 3))))
	var sig := String(row.get("sig", "")) if n > 0 and n % every == 0 else ""
	if sig != "" and String(row.get("sig2", "")) != "" and (n / every) % 2 == 0:
		sig = String(row.get("sig2", ""))          # the phase's two signatures take turns
	var s := base_s * float(row.get("windup_k", 1.0))
	var deal := float(row.get("damage_k", 1.0))
	var gb := false
	var gaze := false
	var st := stroke(n)
	if not st.is_empty():
		sig = ""
		s *= float(st.get("windup_k", 1.0))
		deal *= float(st.get("damage_k", 1.0))
		gb = bool(st.get("guard_break", false))
		if known and bool(st.get("big", false)):
			s += float((R.get("known", {}) as Dictionary).get("tell_extra_s", 0.0))
	var read := String(st.get("read", "dodge" if gb else ""))
	var reel_k := float(st.get("parry_reel_k", 1.0))
	if sig != "":
		var sr: Dictionary = (R.get("signatures", {}) as Dictionary).get(sig, {})
		s *= float(sr.get("windup_k", 1.0))
		deal *= float(sr.get("damage_k", 1.0))
		gb = bool(sr.get("guard_break", false))
		gaze = sig == "gaze"
		read = String(sr.get("read", ""))
		reel_k = float(sr.get("parry_reel_k", 1.0))
		if known:
			s += float((R.get("known", {}) as Dictionary).get("tell_extra_s", 0.0))
	if dark:
		s -= float(((R.get("room", {}) as Dictionary).get("dark", {}) as Dictionary).get("windup_less_s", 0.0))
	s += tell_add_s
	var band: Array = R.get("tell_s", [0.45, 2.6])
	return {s = clampf(s, float(band[0]), float(band[1])), sig = sig, deal_k = deal, guard_break = gb, gaze = gaze, read = read, parry_reel_k = reel_k,
		stroke = String(st.get("id", "")), cone_deg = float(st.get("cone_deg", 0.0)), reach_add_m = float(st.get("reach_add_m", 0.0)),
		commit_s = float(st.get("commit_s", 0.45))}


## How much of a blow of damage type `dtype` gets through: its ward, and, when the striker `known`s the weakness,
## the weak type and (an `open` weakness) a blow landed while it winds up (`winding`).
func taken_k(dtype: String, winding: bool, known: bool) -> float:
	var k := 1.0
	if warded:
		k *= float(((R.get("room", {}) as Dictionary).get("ward", {}) as Dictionary).get("taken_k", 0.2))
	if known:
		var wk: Dictionary = def.get("weakness", {})
		var kn: Dictionary = R.get("known", {})
		if String(wk.get("dtype", "")) != "" and String(wk.get("dtype", "")) == dtype:
			k *= float(kn.get("weak_k", 1.5))
		if bool(wk.get("open", false)) and winding:
			k *= float(kn.get("open_k", 1.6))
	return k


## How many anchors hold its ward (one fewer when the one who raises it knows the weakness).
func ward_anchors(known: bool) -> int:
	var w: Dictionary = (R.get("room", {}) as Dictionary).get("ward", {})
	return maxi(1, int(w.get("anchors", 3)) - (int((R.get("known", {}) as Dictionary).get("ward_less", 1)) if known else 0))


func raise_ward(known: bool) -> int:
	warded = true
	anchors_left = ward_anchors(known)
	return anchors_left


## One anchor broken: true when that was the last (the ward falls).
func break_anchor() -> bool:
	if not warded:
		return false
	anchors_left = maxi(0, anchors_left - 1)
	if anchors_left == 0:
		warded = false
		return true
	return false


## May ending `e` (one of def.endings) be taken now? "" when it may, else why not: needs_known, needs_phase, no_coin.
func ending_why(e: Dictionary, known: bool, coin: int) -> String:
	if bool(e.get("needs_known", false)) and not known:
		return "needs_known"
	if phase < int(e.get("from_phase", 0)):
		return "needs_phase"
	var cost := int(e.get("cost_cp", 0))
	if cost > 0 and coin < cost:
		return "short_funds"
	return ""


func ending(id: String) -> Dictionary:
	for e: Variant in def.get("endings", []):
		if e is Dictionary and String((e as Dictionary).get("id", "")) == id:
			return e
	return {}


## Spots round `centre` (metres, any frame) for stones or fire: `n` of them, `ring` [lo, hi] metres from it, from
## `rng` (a SiteRng): deterministic per draw.
static func spots(centre: Vector3, n: int, ring: Array, rng: SiteRng) -> Array:
	var out: Array = []
	for i in n:
		var a := rng.f() * TAU
		var r := lerpf(float(ring[0]), float(ring[1]), rng.f())
		out.append(centre + Vector3(cos(a) * r, 0.0, sin(a) * r))
	return out
