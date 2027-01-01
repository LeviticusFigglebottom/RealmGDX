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
	if _canon.is_empty():
		var v: Variant = DataRoot.load_json(REL)
		_canon = v as Dictionary if v is Dictionary else {"people": [], "titles": [], "places": {}, "misspellings": {}}
	return _canon


static func clear_cache() -> void:
	_canon = {}
	_hand = {}


## The first name of `full`: the first word after any title ("Mastersmith Orin Hartley" -> "Orin").
static func first_of(full: String) -> String:
	var titles: Array = canon().get("titles", []) as Array
	var w := full.strip_edges().split(" ", false)
	var i := 0
	while i < w.size() - 1 and w[i] in titles:
		i += 1
	return w[i] if i < w.size() else ""


## First name -> the canon's full name, for every hand-written person of the valley.
static func hand_first_names() -> Dictionary:
	if _hand.is_empty():
		for p_v: Variant in (canon().get("people", []) as Array):
			_hand[first_of(String(p_v))] = String(p_v)
	return _hand


## A generated place whose name a hand-written one bears already is told by another, as the Chronicle's second Belorgard always was
## (`twin` of the canon: the far one). Every other name comes back as it is.
static func place_apart(name: String) -> String:
	return String(canon().get("twin", "%s")) % name if name in (canon().get("places", {}) as Dictionary).values() else name


static func is_hand_written(full: String) -> bool:
	return full in (canon().get("people", []) as Array)


## The first entry of `pool` from `start` on (wrapping) whose first name is neither a hand-written one nor in `taken`;
## the chosen first name is added to `taken`. When every entry is spoken for, the entry at `start` (so a too-small
## pool still names everyone). "" for an empty pool.
static func pick(pool: Array, start: int, taken: Dictionary) -> String:
	if pool.is_empty():
		return ""
	var hand := hand_first_names()
	var n := pool.size()
	var s := posmod(start, n)
	for k in n:
		var nm := String(pool[(s + k) % n])
		var f := first_of(nm)
		if hand.has(f) or taken.has(f):
			continue
		taken[f] = true
		return nm
	var fall := String(pool[s])
	taken[first_of(fall)] = true
	return fall
