class_name ValleyFireside
extends RefCounted
## The settle by the fire in the Flagon's own hall, and who sits on it because of what the hero did: Wilkin, once he is home, and the
## man who bought the oil, once his king is cut down and some days have gone by (HoweKeeper.sits_by_the_fire). A ValleyLife provider.
## Their talks are data; the seats are the town's own (BelorgardPlaces), so nobody of the town sits down on them. A journey whose
## Flagon is another scene has no such hall: there he is spoken of only.

const FROM := 8 * 60
const UNTIL := 23 * 60
const EVERY_S := 0.5
const SEATS := {"wilkin": "table_12", "howe_berend": "table_13"}

var figures := {}              # key -> StoryFigure
var _acc := 0.0


static func of(lv: Node) -> ValleyFireside:
	return ValleyLife.of(lv).provider("fireside") as ValleyFireside


static func _places(lv: Node) -> BelorgardPlaces:
	var d: Variant = lv.get(&"ai_director")
	var r: Variant = (d as Object).get(&"residents") if d is Object and is_instance_valid(d) else null
	return (r as Object).get(&"places") as BelorgardPlaces if r is Object and is_instance_valid(r) else null


## Does this one sit there now?
static func wanted(lv: Node, key: String) -> bool:
	var m := posmod(ValleyOrientation.visible_minute(lv), 1440)
	if m < FROM or m >= UNTIL or bool(lv.get(&"_in_dungeon")) or not FlagonDoor.of(lv).own_hall() or _places(lv) == null:
		return false
	if key == ValleyWilkin.KEY:
		var l := ValleyWagon._line(lv)
		return l != null and WilkinLine.is_up(l.facts(ValleyWagon._slot(lv)))
	var k := OrientationLine._keeper()
	return k != null and bool(k.call(&"sits_by_the_fire", lv.get(&"session")))


func on_valley_tick(lv: Node, dt: float) -> void:
	_acc += dt
	if _acc >= EVERY_S:
		_acc = 0.0
		for key: String in SEATS:
			var on := wanted(lv, key)
			var there := is_instance_valid(figures.get(key))
			if on and not there and not _watched(lv):
				_seat(lv, key)
			elif there and not on and not _watched(lv):
				_rise(lv, key)
			elif there:
				_place(lv, key)
	var pa := lv.get(&"player_actor") as Node3D
	for key: String in figures:
		if pa != null and is_instance_valid(figures[key]):
			(figures[key] as StoryFigure).tick(dt, pa.global_position)


## Nobody appears on a bench, or is gone from it, before his eyes.
func _watched(lv: Node) -> bool:
	return ValleyOrientation.in_the_flagon(lv)


func _seat(lv: Node, key: String) -> void:
	var pl := _places(lv)
	if not pl.take_seat(SEATS[key], key):
		return                                          # one of the town sits there: when he has got up
	var s := pl.seat_of(key)
	var f := StoryFigure.make("Fireside_" + key, _person(key))
	f.seated = true
	(lv.get(&"world") as Node).add_child(f)
	f.global_position = pl.ground(s["pos"] as Vector2)
	f.rotation.y = float(s["yaw"])
	figures[key] = f
	_place(lv, key)


static func _person(key: String) -> Dictionary:
	if key == ValleyWilkin.KEY:
		return ValleyWilkin.PERSON
	var k := OrientationLine._keeper()
	var look: Dictionary = k.get_script_constant_map().get("LOOK", {}) if k != null else {}  # l10n: ok (a member's name)
	return {person_seed = int(look.get("person_seed", 1)), lineage_seed = int(look.get("lineage_seed", 1)), culture = &"hearthfolk",
		role = StringName(String(look.get("role", "commoner"))), wealth = StringName(String(look.get("wealth", "poor"))), sex = &"m", age_band = &"elder"}


func _place(lv: Node, key: String) -> void:
	var o := ValleyOrientation.of(lv)
	var ts := o.scenes() as TalkScenes if o != null else null
	var f := figures[key] as StoryFigure
	if ts != null and (ts.placed(ValleyWagon._slot(lv), key).is_empty() or ts.placed(ValleyWagon._slot(lv), key)["rig"] != f.rig):
		ts.place_person(ValleyWagon._slot(lv), key, WilkinLine.words("name" if key == ValleyWilkin.KEY else "name_buyer"), f, {"reach_m": 2.5, "rig": f.rig})


func _rise(lv: Node, key: String) -> void:
	_places(lv).release_seat(key)
	var o := ValleyOrientation.of(lv)
	var ts := o.scenes() as TalkScenes if o != null else null
	if ts != null:
		ts.remove_person(ValleyWagon._slot(lv), key)
	(figures[key] as Node).queue_free()
	figures.erase(key)


func on_loaded(lv: Node) -> void:
	for key: String in figures.keys():
		if is_instance_valid(figures[key]) and _places(lv) != null:
			_rise(lv, key)
	figures.clear()
