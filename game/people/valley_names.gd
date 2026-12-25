extends RefCounted
## The valley's one name list (docs/cloud/x/VOICE.md section 6): `data/names/canon.json` holds every hand-written person
## a player can meet in Belorgard, the titles that are not part of a first name, and the known misspellings.
## Generated names (resident name pools, road walkers, hired retainers, manor retainers) go through `pick` so they
## never take a hand-written first name and never repeat one already given out by the same drawer. Pure, no RNG of
## its own: the caller draws the start index through RealmRng and `pick` walks forward from it.
##
##   const ValleyNames := preload("res://people/valley_names.gd")
##   var nm := ValleyNames.pick(pool, start, taken)     # taken: first name -> true, filled in by pick

const REL := "names/canon.json"

static var _canon: Dictionary = {}
static var _hand: Dictionary = {}


static func canon() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _canon.is_empty():
		var v: Variant = DataRoot.load_json(REL)
		_canon = v as Dictionary if v is Dictionary else {"people": [], "titles": [], "places": {}, "misspellings": {}}
	zzt = LoadTrace.zz(zzt, "valley_names.gd canon:21")
	return _canon


static func clear_cache() -> void:
	var zzt := Time.get_ticks_usec()
	_canon = {}
	zzt = LoadTrace.zz(zzt, "valley_names.gd clear_cache:26")
	_hand = {}


## The first name of `full`: the first word after any title ("Mastersmith Orin Hartley" -> "Orin").
static func first_of(full: String) -> String:
	var zzt := Time.get_ticks_usec()
	var titles: Array = canon().get("titles", []) as Array
	zzt = LoadTrace.zz(zzt, "valley_names.gd first_of:32")
	var w := full.strip_edges().split(" ", false)
	zzt = LoadTrace.zz(zzt, "valley_names.gd first_of:33")
	var i := 0
	zzt = LoadTrace.zz(zzt, "valley_names.gd first_of:34")
	while i < w.size() - 1 and w[i] in titles:
		i += 1
	zzt = LoadTrace.zz(zzt, "valley_names.gd first_of:36")
	return w[i] if i < w.size() else ""


## First name -> the canon's full name, for every hand-written person of the valley.
static func hand_first_names() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _hand.is_empty():
		for p_v: Variant in (canon().get("people", []) as Array):
			_hand[first_of(String(p_v))] = String(p_v)
	zzt = LoadTrace.zz(zzt, "valley_names.gd hand_first_names:44")
	return _hand


static func is_hand_written(full: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return full in (canon().get("people", []) as Array)


## The first entry of `pool` from `start` on (wrapping) whose first name is neither a hand-written one nor in `taken`;
## the chosen first name is added to `taken`. When every entry is spoken for, the entry at `start` (so a too-small
## pool still names everyone). "" for an empty pool.
static func pick(pool: Array, start: int, taken: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if pool.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_names.gd pick:57")
	var hand := hand_first_names()
	zzt = LoadTrace.zz(zzt, "valley_names.gd pick:58")
	var n := pool.size()
	zzt = LoadTrace.zz(zzt, "valley_names.gd pick:59")
	var s := posmod(start, n)
	zzt = LoadTrace.zz(zzt, "valley_names.gd pick:60")
	for k in n:
		var nm := String(pool[(s + k) % n])
		var f := first_of(nm)
		if hand.has(f) or taken.has(f):
			continue
		taken[f] = true
		return nm
	zzt = LoadTrace.zz(zzt, "valley_names.gd pick:67")
	var fall := String(pool[s])
	zzt = LoadTrace.zz(zzt, "valley_names.gd pick:68")
	taken[first_of(fall)] = true
	zzt = LoadTrace.zz(zzt, "valley_names.gd pick:69")
	return fall
