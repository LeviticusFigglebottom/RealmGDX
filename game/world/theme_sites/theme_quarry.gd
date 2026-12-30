class_name ThemeQuarry
extends RefCounted
## What a player brings down among the active theme's own people (B5, generic: no theme, beast or good is named here). The wood's
## pack and the herd stand in the start valley whatever the theme; ThemeSites' document says what they are worth in it:
##
##   "quarry": {"back_days": n, "kinds": {<kind of beast: "wolf" | "stag">: {"names": {<beast id>: name}, "prompt", "give": {good: n},
##       "gear": [[base, options], ...], "minutes": n, "flags", "unflags", "store": n, "line" | "lines", "all": {"flags", "line"}}}}
##
## A beast that falls by his hand lies where it fell until he has cut it up with the interact key ("theme_quarry:<beast id>"), or till
## the next morning, when the crows have had it. `names` are its names while the theme is on; `all` follows when the last of its
## kind has fallen. `back_days` mornings later another has its place. A theme without "quarry" leaves the beasts as they are.
##
## Kept with ThemeLife's state (PLYR `theme_sites`, key `felled`: {beast id: {"kind", "tick", "at": [x, y, z], "yaw", "done"}}),
## so a save and a load find the same dead. Local slot.

const PREFIX := "theme_quarry:"
const REACH_M := 2.2
const UNSEEN_M := 45.0
const LIES_ON := 1.0e9                # the encounter's own clock for a body: this one is not its to take away

var sites: ThemeSites = null
var _heard: Object = null             # the encounters listened to: another valley has others
static var planted_deaf := false      # tests only: nobody notices what falls


func _init(p_sites: ThemeSites) -> void:
	sites = p_sites


static func rule() -> Dictionary:
	return ThemeData.table(ThemeSites.SITES_DOC).get("quarry", {}) if ThemeData.active_id() != ThemeData.DEFAULT_ID else {}


static func kind_rule(kind: String) -> Dictionary:
	return (rule().get("kinds", {}) as Dictionary).get(kind, {})


func _session() -> Object:
	return sites._session()


func _enc() -> ValleyCombatEncounters:
	var e: Variant = sites.host.get(&"combat_encounters") if sites.host != null else null
	return e as ValleyCombatEncounters if e is ValleyCombatEncounters and is_instance_valid(e) else null


func felled() -> Dictionary:
	var li := ThemeLife.state(_session(), sites.local_slot())
	if not li.is_empty() and not (li.get("felled") is Dictionary):
		li["felled"] = {}
	return li.get("felled", {})


## Called as the world runs: hears what falls, and keeps the dead where the days have them.
func tick() -> void:
	var enc := _enc()
	if enc == null or rule().is_empty():
		return
	if _heard != enc:
		_heard = enc
		enc.combat_hit.connect(_on_hit)
		for kind: String in (rule().get("kinds", {}) as Dictionary):
			var names: Dictionary = kind_rule(kind).get("names", {})
			for id: String in names:
				enc.name_beast(id, String(names[id]))
	var t := ThemeLife.now(_session())
	var all := felled()
	var me: Variant = sites.host.get(&"player_actor")
	for kind: String in (rule().get("kinds", {}) as Dictionary):           # an older save was taken up: what it does not know of lives
		for id: String in (kind_rule(kind).get("names", {}) as Dictionary):
			var b := enc.get_target_status(id)
			if not planted_deaf and not b.is_empty() and not bool(b["alive"]) and not all.has(id) and me is Node3D and (b["pos"] as Vector3).distance_to((me as Node3D).global_position) > UNSEEN_M:
				enc.raise_beast(id)
	for id: String in all.keys():
		var f: Dictionary = all[id]
		var days := ThemeLife.mornings(int(f["tick"]), t)
		if days >= int(rule().get("back_days", 3)):
			all.erase(id)
			enc.raise_beast(id)
		elif bool(enc.get_target_status(id).get("alive", false)):         # out of a save: it fell before
			enc.lay_beast(id, _at(f), float(f["yaw"]), LIES_ON if _lies(f) else 0.0)
		elif not bool(f["done"]) and days >= 1:
			f["done"] = true
			enc.lay_beast(id, _at(f), float(f["yaw"]), 0.0)


static func _at(f: Dictionary) -> Vector3:
	return Vector3(float(f["at"][0]), float(f["at"][1]), float(f["at"][2]))


static func _lies(f: Dictionary) -> bool:
	return not bool(f["done"])


func _on_hit(hit: Dictionary) -> void:
	var kind := String(hit.get("target_kind", ""))
	var id := String(hit.get("target_id", ""))
	if planted_deaf or not bool(hit.get("defeated", false)) or kind_rule(kind).is_empty() or felled().has(id):
		return
	var b: Dictionary = _enc().get_target_status(id)
	var at: Vector3 = b.get("pos", sites.host.get(&"player_actor").global_position)
	felled()[id] = {"kind": kind, "tick": ThemeLife.now(_session()), "at": [at.x, at.y, at.z], "yaw": float(b.get("yaw", 0.0)), "done": false}
	_enc().lay_beast(id, at, float(b.get("yaw", 0.0)), LIES_ON)
	ThemeLife.mark(_session(), sites.local_slot(), "felled:" + kind)
	var last: Dictionary = kind_rule(kind).get("all", {})
	var names: Dictionary = kind_rule(kind).get("names", {})
	if not last.is_empty() and not names.is_empty() and names.keys().all(func(k: String) -> bool: return felled().has(k)):
		ThemeLife.apply(_session(), sites.local_slot(), last)
		sites._toast(String(last.get("line", "")))


func candidates(pos: Vector3) -> Array:
	var out: Array = []
	var all := felled()
	for id: String in all:
		var at := _at(all[id])
		if _lies(all[id]) and Vector2(at.x - pos.x, at.z - pos.z).length() <= REACH_M + 0.4 and absf(at.y - pos.y) < 2.5:
			out.append({"id": PREFIX + id, "kind": "theme_site", "ref": PREFIX + id, "pos": Vector3(at.x, pos.y, at.z), "reach": REACH_M, "fixed": true})
	return out


func prompt_for(ref: String) -> String:
	var f: Dictionary = felled().get(ref.trim_prefix(PREFIX), {})
	return "[@interact] " + String(kind_rule(String(f.get("kind", ""))).get("prompt", "")) if not f.is_empty() else ""


## The key beside a body: it is cut up, the time passes, the goods are carried.
func use(ref: String) -> bool:
	var f: Dictionary = felled().get(ref.trim_prefix(PREFIX), {})
	if f.is_empty() or not _lies(f):
		return false
	var row := kind_rule(String(f["kind"]))
	var slot := sites.local_slot()
	var ses := _session()
	f["done"] = true
	_enc().lay_beast(ref.trim_prefix(PREFIX), _at(f), float(f["yaw"]), 0.0)
	var minutes := clampi(int(row.get("minutes", 30)), 0, 240)
	ValleyNeeds.of(sites.host).note_work(slot, 1.4, float(minutes))
	ValleyOrientation.pass_minutes(sites.host, minutes)
	ThemeLife.settle(ses, slot, {}, row.get("give", {}) as Dictionary)
	ThemeLife.apply(ses, slot, row)
	var n: int = felled().values().filter(func(x: Dictionary) -> bool: return String(x["kind"]) == String(f["kind"]) and bool(x["done"])).size()
	sites._toast(sites._text_of(row.get("lines", row.get("line", "")), n - 1))
	return true
