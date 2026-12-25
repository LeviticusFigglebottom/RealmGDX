class_name ValleyHamletFire
extends RefCounted
## Lane DG perils: a fire of the place, burning (docs/cloud/dg/HAMLET.md "A fire seen"). The Chronicle says that there is
## a fire at the player's place and when it is over, and how many houses it had (EK_FIRE_STARTED, EK_FIRE_CONTAINED).
## Whoever is there, or comes while it still burns, finds one house of the place alight, by the works' own fire
## (ValleyWorksFire): settlers carry water, he can throw some himself, and what burnt is gone from the works' records
## and so from the houses the Chronicle is told of. What he saves is saved: the food the Chronicle burnt goes back.
##   Nobody near: the place loses what the Chronicle says and no more than one roof, of a house that is not his own, and
##   he is told whose and why. The walls stand: a few spans of timber and it is a house again. Before that he had his
##   chance: whoever is within call when he hears of it, or slept through it at home, always finds it still burning.
##   His own house is never the one, there or away, and stone does not burn: a place of stone walls loses nothing.
## Saved with the place (ValleyHamletSave). Numbers and words: data/ai/player_hamlet.json "fire".

signal began(slot: int, house: int)
signal ended(slot: int, saved: bool)

enum {OPEN, BURNING, SAVED, LOST, DUE}     # fire_state: to be met; alight now; how that went; a roof still to be taken

const FIELDS: Array[String] = ["fire_event", "fire_tick", "fire_state", "fire_over", "fire_lost", "fire_homes", "fire_house"]
const STAPLE := 0                          # the Chronicle's first good: what the common store is given as

## Tests only: the rule of this name does not hold.
static var planted: StringName = &""

var hamlet: ValleyHamlet = null
var live: Dictionary = {}                  # {slot, house, site, wall, roofs, t, tries, caught, lost}
var _fall: Array[Dictionary] = []          # roofs still to go, one at a time: {slot, id}
var _look := 0.0
var _fall_t := 0.0


func _init(p_hamlet: ValleyHamlet) -> void:
	hamlet = p_hamlet


static func num(key: String) -> float:
	return float((ValleyHamlet.data().get("fire", {}) as Dictionary).get(key, 0.0))


func _fire() -> ValleyWorksFire:
	return ValleyWorks.of(hamlet.host).fire


func forget(slot: int) -> void:
	var rec: Dictionary = hamlet.state.get(slot, {})
	for k in FIELDS:
		rec[k] = 0


# ------------------------------------------------------------------ what the Chronicle tells (ValleyHamlet.tell_news)

## A fire was lit there. `news`: everything told in the same breath (he may have slept through the whole of it).
## True when it can be met by him who hears it, and he is told that instead.
func told(slot: int, ev: Dictionary, news: Array) -> bool:
	forget(slot)
	var rec: Dictionary = hamlet.state[slot]
	rec["fire_event"] = int(ev["id"]) & 0xFFFFFFFF
	rec["fire_tick"] = int(ev["tick"])
	var near := hamlet.raid._dist(slot) < num("hear_m")
	for e: Dictionary in news:
		if int(e["kind"]) == ValleyHamlet.EK_FIRE_CONTAINED and int(e["place"]) == int(ev["place"]) and int(e["tick"]) >= int(ev["tick"]):
			if near and int(e["payload0"]) > 0 and planted != &"slept_and_lost":
				rec["fire_tick"] = hamlet._now()      # he was at home and wakes to it: it has the house in hand, and so has he
				rec["fire_over"] = 1
				rec["fire_lost"] = int(e["payload0"])
				rec["fire_homes"] = int(hamlet.place(slot).get("households", 0))
				return true
			return false
	return near


## It is over, says the Chronicle, and had `payload0` houses.
func over(slot: int, ev: Dictionary) -> void:
	var rec: Dictionary = hamlet.state[slot]
	if int(rec.get("fire_event", 0)) == 0 or int(rec.get("fire_over", 0)) == 1:
		return
	rec["fire_over"] = 1
	rec["fire_lost"] = int(ev["payload0"])
	rec["fire_homes"] = int(hamlet.place(slot).get("households", 0))
	if int(rec["fire_state"]) == OPEN and not on_now(slot) and (hamlet.raid._dist(slot) >= num("hear_m") or hamlet._now() - int(rec["fire_tick"]) > int(num("lasts_min"))):
		_away(slot)                       # else he is on his way to it: _see_to waits for him


func on_now(slot: int) -> bool:
	return not live.is_empty() and int(live["slot"]) == slot


# ------------------------------------------------------------------ each frame

func tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if hamlet.host == null or hamlet.world == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fire.gd tick:93")
	if not _fall.is_empty():
		_fall_t -= dt
		if _fall_t <= 0.0:
			_fall_t = num("fall_s")
			var r: Dictionary = _fall.pop_front()
			ValleyWorks.of(hamlet.host).burn_down(int(r["slot"]), int(r["id"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fire.gd tick:99")
	if not live.is_empty():
		_run(dt)
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fire.gd tick:102")
	_look -= dt
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fire.gd tick:103")
	if _look > 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fire.gd tick:105")
	_look = 1.0
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fire.gd tick:106")
	for slot: int in hamlet.state.keys():
		_see_to(slot)
		if not live.is_empty():
			return


func _see_to(slot: int) -> void:
	var rec: Dictionary = hamlet.state[slot]
	if int(rec.get("fire_event", 0)) == 0:
		return
	var over_now := int(rec["fire_over"]) == 1
	match int(rec["fire_state"]):
		DUE:
			_take_roof(slot)
		SAVED, LOST:
			if over_now:
				_settle(slot)
		_:
			if int(rec["fire_state"]) == OPEN and over_now and hamlet._now() - int(rec["fire_tick"]) > int(num("lasts_min")):
				_away(slot)
			elif hamlet.raid._dist(slot) < num("see_m"):
				_come(slot, int(rec["fire_house"]))


## He sees it: a wall of one house takes fire. `house`: the one that burnt when the journey was saved, 0 for none.
func _come(slot: int, house: int) -> void:
	if planted == &"only_told":
		return
	var rec: Dictionary = hamlet.state[slot]
	var pick := hamlet.raid._wall_for_torch(slot, hamlet._hearth_of(slot), house)
	if house != 0 and pick.is_empty():
		rec["fire_state"] = LOST                      # it was no house any more when he left off
		return
	if pick.is_empty() or not _fire().set_alight(slot, int(pick["id"])):
		rec["fire_state"] = SAVED                     # nothing there that burns
		hamlet.say(slot, ValleyHamlet.word("fire_nothing", {"place": hamlet.place_name(slot)}), ValleyHamlet.EK_FIRE_STARTED)
		return
	rec["fire_state"] = BURNING
	rec["fire_house"] = int(pick["house"])
	live = {"slot": slot, "house": int(pick["house"]), "site": _fire().site_name(slot, int(pick["id"])), "wall": int(pick["id"]), "roofs": _roofs(slot, int(pick["house"])),
		"t": 0.0, "tries": 1, "caught": false, "lost": 0}
	hamlet._toast(ValleyHamlet.word("fire_there", {"place": hamlet.place_name(slot)}))
	began.emit(slot, int(pick["house"]))


func _run(dt: float) -> void:
	var slot := int(live["slot"])
	var f := _fire()
	if hamlet.raid._dist(slot) > num("left_m"):
		_left(slot)
		return
	if f.burns(String(live["site"])):
		live["caught"] = true
		live["lost"] = f.lost_of(String(live["site"]))
		return
	if bool(live["caught"]):
		_done(slot)
		return
	if f.torch_at(slot, int(live["wall"])):
		return
	live["t"] = float(live["t"]) + dt                 # damp wood, rain: it takes at the second or third try or not at all
	if float(live["t"]) < num("again_s"):
		return
	live["t"] = 0.0
	live["tries"] = int(live["tries"]) + 1
	if int(live["tries"]) > int(num("tries")) or not f.set_alight(slot, int(live["wall"])):
		_done(slot)


## The flames are out, whoever put them out.
func _done(slot: int) -> void:
	var saved := _house(slot, int(live["house"])).size() > 0
	var n := int(live["lost"])
	live = {}
	(hamlet.state[slot] as Dictionary)["fire_state"] = SAVED if saved else LOST
	hamlet.say(slot, ValleyHamlet.word("fire_saved" if saved else "fire_house_gone", {"place": hamlet.place_name(slot), "n": n}), ValleyHamlet.EK_FIRE_CONTAINED)
	ended.emit(slot, saved)


## He went away and left it burning: it goes as fires go that nobody watches, down to the walls.
func _left(slot: int) -> void:
	var was := live
	live = {}
	var rec: Dictionary = hamlet.state[slot]
	_fire().put_down(slot, int(was["wall"]), String(was["site"]))
	if not bool(was["caught"]):
		rec["fire_state"] = OPEN
		rec["fire_house"] = 0
		return
	_queue(slot, was["roofs"])
	rec["fire_state"] = LOST
	hamlet.say(slot, ValleyHamlet.word("fire_left", {"place": hamlet.place_name(slot)}), ValleyHamlet.EK_FIRE_CONTAINED)
	ended.emit(slot, false)


# ------------------------------------------------------------------ nobody was near

func _away(slot: int) -> void:
	var rec: Dictionary = hamlet.state[slot]
	if int(rec["fire_lost"]) <= 0:
		hamlet.say(slot, ValleyHamlet.word("fire_away_none", {"place": hamlet.place_name(slot)}), ValleyHamlet.EK_FIRE_CONTAINED)
		forget(slot)
		return
	rec["fire_state"] = DUE
	_take_roof(slot)


## The one roof the place loses, as soon as the valley it stands in is there to be asked.
func _take_roof(slot: int) -> void:
	if hamlet.world == null or not hamlet._in_this_valley(slot):
		return
	var pick := hamlet.raid._wall_for_torch(slot, hamlet._hearth_of(slot))
	if planted == &"takes_his_own":
		pick = {"house": int(String(hamlet.survey(slot).get("own", "w:0")).trim_prefix("w:"))}
	forget(slot)
	var args := {"place": hamlet.place_name(slot)}
	if pick.is_empty():
		hamlet.say(slot, ValleyHamlet.word("fire_away_stone", args), ValleyHamlet.EK_FIRE_CONTAINED)
		return
	_queue(slot, _roofs(slot, int(pick["house"])))
	hamlet.say(slot, ValleyHamlet.word("fire_away_roof", args), ValleyHamlet.EK_FIRE_CONTAINED)


func _queue(slot: int, roofs: Array) -> void:
	for id: int in roofs:
		_fall.append({"slot": slot, "id": id})


## What the Chronicle burnt with the house he saved goes back into the store: it wrote `lost` of `homes` houses, and
## took that share of the food.
func _settle(slot: int) -> void:
	var rec: Dictionary = hamlet.state[slot]
	var saved := int(rec["fire_state"]) == SAVED and planted != &"store_stays_burnt"
	var homes := maxi(1, int(rec["fire_homes"]))
	var part := minf(float(int(rec["fire_lost"])) / float(homes), num("burnt_most"))
	forget(slot)
	var p := hamlet.place(slot)
	if not saved or p.is_empty() or part <= 0.0:
		return
	var n := mini(100000, int(float(p["food"]) * part / (1.0 - part)))
	if n > 0 and bool(hamlet.act(slot, ValleyHamlet.ACT_GIVE, PackedInt64Array([STAPLE, n]))["ok"]):
		hamlet.say(slot, ValleyHamlet.word("fire_store", {"place": p["name"], "n": maxi(1, roundi(float(n) / ValleyHamlet.rule("units_per_measure")))}), ValleyHamlet.EK_FIRE_CONTAINED)


# ------------------------------------------------------------------ the houses

func _house(slot: int, id: int) -> Dictionary:
	for b: Dictionary in ValleyWorks.of(hamlet.host).buildings(slot):
		if int(b["id"]) == id:
			return b
	return {}


func _roofs(slot: int, house: int) -> Array[int]:
	var out: Array[int] = []
	for id: int in _house(slot, house).get("pieces", []):
		var r := ValleyWorks.of(hamlet.host).piece(slot, id)
		if String(r["kind"]) == "roof" and not ValleyWorksFire.is_stone(r):
			out.append(id)
	return out


## The valley goes or another journey is read: what burns now is found again by its saved state.
func clear() -> void:
	live = {}
	_fall.clear()
