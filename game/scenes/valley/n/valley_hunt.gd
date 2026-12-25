class_name ValleyHunt
extends Node3D
## Lane N (docs/cloud/n/reach/hunt.md): hunting the valley's own deer, boar and rabbits. The beasts are WildlifeHerds'
## (game/ai): they graze, lift their heads, and bolt by how the hunter moves, so stalking is walking softly. What was
## missing is that they could be killed. This node is one of the bodies an arrow, a bolt or a thrown weapon asks
## (RangedArrowProjectile.TARGET_GROUP): a hit costs the beast its blood; one that never saw the hunter is hit where it
## counts; one that is only hurt runs, bleeds, and falls some way off, where it must be found. What falls lies on the
## ground until it is dressed with the interact key (a place of ValleyLand's, `carcass:<id>`): meat for the pack.
##
## A beast killed is gone from the country for `gone_days` (shared record `culled`, saved with the land), so a wood hunted
## hard is an empty one, and each deer or boar comes off the same stock as the hunting ground's own two hours
## (stock `hunt`). Data: data/ai/land.json `stalk`. No draws but the meat (RealmRng on ValleyLand's stream).

const PREFIX := "carcass:"
const KEEP_MIN := 1440               # game minutes a carcass lies before the crows have it
const MAX_CULLED := 160

var land: ValleyLand = null
var hp: Dictionary = {}              # beast id -> {hp, bleed (seconds it still bleeds)}
var carcasses: Dictionary = {}       # id -> {species, pos, yaw, at (minute), body, coat}
var last_hit: Dictionary = {}
var _beat := 0.0


static func make(p_land: ValleyLand) -> ValleyHunt:
	var zzt := Time.get_ticks_usec()
	var h := ValleyHunt.new()
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd make:27")
	h.name = "ValleyHunt"
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd make:28")
	h.land = p_land
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd make:29")
	p_land.add_child(h)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd make:30")
	h.add_to_group(RangedArrowProjectile.TARGET_GROUP)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd make:31")
	return h


static func cfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyLand.cfg("stalk")


static func kind(species: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (cfg().get("beasts", {}) as Dictionary).get(species, {})


func herds() -> WildlifeHerds:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = land.host.get(&"ai_director") if land != null and land.host != null else null
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd herds:44")
	var w: Variant = (ai as AiDirector).wildlife if ai is AiDirector else null
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd herds:45")
	return w as WildlifeHerds if w is WildlifeHerds and is_instance_valid(w) else null


# ------------------------------------------------------------------ the rules (pure)

## Where a shot's step from `from` to `to` first comes within `r` of a beast standing at `foot`, `tall` metres high:
## the share of the step (0..1), or -1.
static func sweep(from: Vector3, to: Vector3, foot: Vector3, r: float, tall: float) -> float:
	var zzt := Time.get_ticks_usec()
	var top := foot + Vector3(0.0, maxf(0.05, tall - r), 0.0)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd sweep:54")
	var low := foot + Vector3(0.0, minf(r, tall * 0.5), 0.0)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd sweep:55")
	var near := Geometry3D.get_closest_points_between_segments(from, to, low, top)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd sweep:56")
	if near[0].distance_to(near[1]) > r:
		return -1.0
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd sweep:58")
	var len := from.distance_to(to)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd sweep:59")
	return from.distance_to(near[0]) / len if len > 0.0001 else 0.0


## The blood a hit costs: more from a beast that never saw it coming.
static func hurt(damage: float, state: int) -> float:
	var zzt := Time.get_ticks_usec()
	var c := cfg()
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd hurt:65")
	return damage * (float(c["unseen_mult"]) if state == WildlifeHerds.GRAZE else (float(c["wary_mult"]) if state == WildlifeHerds.WARY else 1.0))


# ------------------------------------------------------------------ the shot (RangedArrowProjectile)

func projectile_sweep(from: Vector3, to: Vector3, _shot: Object = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w := herds()
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd projectile_sweep:72")
	if w == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd projectile_sweep:74")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd projectile_sweep:75")
	var mid := (from + to) * 0.5
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd projectile_sweep:76")
	var reach := from.distance_to(to) * 0.5 + 2.0
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd projectile_sweep:77")
	for a: WildlifeHerds.Animal in w.animals:
		if absf(a.pos.x - mid.x) > reach or absf(a.pos.y - mid.z) > reach:
			continue
		var k := kind(a.species)
		if k.is_empty():
			continue
		var foot := Vector3(a.pos.x, a.y + a.lift, a.pos.y)
		var at := sweep(from, to, foot, float(k["r"]), float(k["tall"]))
		if at < 0.0 or (not best.is_empty() and at >= float(best["t"])):
			continue
		best = {"t": at, "position": from.lerp(to, at), "normal": (from - to).normalized(), "target_id": "beast:%d" % a.id, "impact_material": "flesh", "is_headshot": false}
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd projectile_sweep:88")
	return best


## The beasts within `reach` of `at`, for the distance a shot is meant for (ShotDepth): [{id, mid, half}].
func shot_marks(at: Vector3, reach: float) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd shot_marks:94")
	var w := herds()
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd shot_marks:95")
	if w != null:
		for a: WildlifeHerds.Animal in w.animals:
			if absf(a.pos.x - at.x) < reach and absf(a.pos.y - at.z) < reach:
				var tall := float(kind(a.species).get("tall", 0.0))
				if tall > 0.0:
					out.append({"id": "beast:%d" % a.id, "mid": Vector3(a.pos.x, a.y + a.lift + tall * 0.5, a.pos.y), "half": tall * 0.5})
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd shot_marks:101")
	return out


func register_projectile_hit(info: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var id := String(info.get("target_id", ""))
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd register_projectile_hit:106")
	if not id.begins_with("beast:"):
		return {"hit": false}
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd register_projectile_hit:108")
	var w := herds()
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd register_projectile_hit:109")
	var a := _animal(int(id.substr(6)))
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd register_projectile_hit:110")
	if w == null or a == null:
		return {"hit": false}
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd register_projectile_hit:112")
	var k := kind(a.species)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd register_projectile_hit:113")
	var rec: Dictionary = hp.get(a.id, {"hp": float(k["hp"]), "bleed": 0.0})
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd register_projectile_hit:114")
	var cost := hurt(float(info.get("damage", 22.0)), a.state)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd register_projectile_hit:115")
	rec["hp"] = float(rec["hp"]) - cost
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd register_projectile_hit:116")
	rec["bleed"] = float(cfg()["bleed_s"])
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd register_projectile_hit:117")
	hp[a.id] = rec
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd register_projectile_hit:118")
	var dead := float(rec["hp"]) <= 0.0
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd register_projectile_hit:119")
	last_hit = {"id": a.id, "species": a.species, "cost": cost, "dead": dead}
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd register_projectile_hit:120")
	var from: Vector3 = info.get("position", Vector3.ZERO) + (info.get("normal", Vector3.FORWARD) as Vector3) * 10.0
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd register_projectile_hit:121")
	if dead:
		_fall(a)
	else:
		w._bolt(a, Vector2(from.x, from.z), 0.0, w._doc.get("reactions", {}))
		land._toast(ValleyLand.line("stalk_hit") % String(k["name"]))
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd register_projectile_hit:126")
	w.notify_noise(info.get("position", Vector3.ZERO), float(cfg()["noise_m"]))     # the others are off
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd register_projectile_hit:127")
	return {"hit": true, "target_id": id, "damage": cost, "killed": dead}


func _animal(id: int) -> WildlifeHerds.Animal:
	var zzt := Time.get_ticks_usec()
	var w := herds()
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _animal:132")
	if w != null:
		for a: WildlifeHerds.Animal in w.animals:
			if a.id == id:
				return a
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _animal:136")
	return null


## The beast falls where it stands, and is gone from the herd.
func _fall(a: WildlifeHerds.Animal) -> void:
	var zzt := Time.get_ticks_usec()
	hp.erase(a.id)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _fall:142")
	_out(a)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _fall:143")
	var culled: Dictionary = land.shared.get("culled", {})
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _fall:144")
	culled[str(a.id)] = land._day() + int(cfg()["gone_days"])
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _fall:145")
	while culled.size() > MAX_CULLED:
		culled.erase(culled.keys()[0])
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _fall:147")
	land.shared["culled"] = culled
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _fall:148")
	var k := kind(a.species)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _fall:149")
	if bool(k.get("game", false)):
		land.shared["stock"]["hunt"] = maxi(0, land.stock("hunt") - 1)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _fall:151")
	lay(a.id, a.species, Vector3(a.pos.x, a.y, a.pos.y), a.yaw, land.now_minutes(), true, a.herd)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _fall:152")
	land._toast(ValleyLand.line("stalk_down") % String(k["name"]))


## A carcass on the ground, to be dressed (also cloud Y's hunt: what lay there when the game was saved, the red stags).
func lay(id: int, species: String, at: Vector3, yaw: float, minute: int, with_body := true, coat := 0) -> void:
	var zzt := Time.get_ticks_usec()
	var k := kind(species)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd lay:158")
	carcasses[id] = {"species": species, "pos": at, "yaw": yaw, "at": minute, "body": {}, "coat": coat}
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd lay:159")
	land.places[PREFIX + str(id)] = {"id": PREFIX + str(id), "kind": "carcass", "label": String(k["name"]), "pos": at, "reach": float(cfg()["reach_m"]),
		"row": {"prompt": {"trade": ValleyLand.with_time(ValleyLand.line("stalk_dress") % String(k["name"]), int(k["dress_min"]))}}}
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd lay:161")
	if with_body:
		show_body(id)


func show_body(id: int) -> void:
	var zzt := Time.get_ticks_usec()
	var c: Dictionary = carcasses.get(id, {})
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd show_body:167")
	if not c.is_empty() and (c["body"] as Dictionary).is_empty() and land.visuals and StandIns.shown():
		c["body"] = land.keepers().beast(String(kind(String(c["species"]))["model"]), c["pos"], float(c["yaw"]), "dead", int(c["coat"]))


func _out(a: WildlifeHerds.Animal) -> void:
	var zzt := Time.get_ticks_usec()
	var w := herds()
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _out:173")
	w.animals.erase(a)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _out:174")
	w.counts[a.species] = int(w.counts[a.species]) - 1


## The interact key at what lies there: it is dressed, and the meat goes into the pack.
func dress(slot: int, place_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var id := int(place_id.substr(PREFIX.length()))
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:180")
	var c: Dictionary = carcasses.get(id, {})
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:181")
	if c.is_empty():
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:183")
	var k := kind(String(c["species"]))
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:184")
	var n: Array = k["meat"]
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:185")
	var parts := land._draw_int(slot, 70, int(n[0]), int(n[1])) + int(land._ensure_slot(slot).get("scraps", 0))
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:186")
	var per := int(cfg()["parts_per_measure"])
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:187")
	var qty := JourneyWilds.gathered(land._session(), parts / per, land._part(slot, 71))      # New Journey's rule on gathering
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:188")
	var rec := land._ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:189")
	rec["scraps"] = parts % per                # what does not fill a measure is kept for the next
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:190")
	rec["hunted"] = int(rec["hunted"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:191")
	_clear_away(id)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:192")
	if qty > 0:
		land._give(slot, &"meat_fish", qty)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:194")
	var hide := int(k.get("hide", 0))
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:195")
	WildHunt.give_hide(land.host, hide)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:196")
	land.pass_time(int(k["dress_min"]))
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:197")
	var said := ValleyLand.line(("stalk_dressed_hide" if hide > 0 else "stalk_dressed") if qty > 0 else "stalk_scraps") % ([String(k["name"]), qty] if qty > 0 else [String(k["name"])])
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd dress:198")
	return {"ok": true, "qty": qty, "hide": hide, "line": (said + " " + RealmLawLife.took_game(land.host, slot)).strip_edges()}      # cloud U: the realm's forest law


func _clear_away(id: int) -> void:
	var zzt := Time.get_ticks_usec()
	var c: Dictionary = carcasses.get(id, {})
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _clear_away:203")
	if not (c.get("body", {}) as Dictionary).is_empty():
		c["body"]["shown"] = false
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _clear_away:205")
	carcasses.erase(id)
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _clear_away:206")
	land.places.erase(PREFIX + str(id))


func _physics_process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_beat += dt
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _physics_process:211")
	if _beat < 0.25 or land == null or land.world == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _physics_process:213")
	var step := _beat
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _physics_process:214")
	_beat = 0.0
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _physics_process:215")
	var w := herds()
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _physics_process:216")
	if w == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _physics_process:218")
	var culled: Dictionary = land.shared.get("culled", {})
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _physics_process:219")
	for a: WildlifeHerds.Animal in w.animals.duplicate():
		if culled.has(str(a.id)):
			if land._day() < int(culled[str(a.id)]):
				_out(a)
			else:
				culled.erase(str(a.id))
			continue
		if hp.has(a.id):
			var rec: Dictionary = hp[a.id]
			rec["bleed"] = float(rec["bleed"]) - step
			rec["hp"] = float(rec["hp"]) - float(cfg()["bleed_hp_s"]) * step
			if float(rec["hp"]) <= 0.0 and a.state != WildlifeHerds.FLEE:      # it falls where its flight ends
				_fall(a)
			elif float(rec["bleed"]) <= 0.0:
				hp.erase(a.id)              # a graze: it lives
	zzt = LoadTrace.zz(zzt, "valley_hunt.gd _physics_process:234")
	for id: int in carcasses.keys():
		if land.now_minutes() - int(carcasses[id]["at"]) > KEEP_MIN:
			_clear_away(id)
