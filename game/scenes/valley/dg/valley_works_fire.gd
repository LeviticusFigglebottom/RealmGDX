class_name ValleyWorksFire
extends RefCounted
## Lane DG alive: a house the player raised can burn (docs/cloud/dg/BUILD.md "Fire"). It is a ValleyMatterSite like a
## cottage of the town: ValleySpellCaster asks here which of the player's frames are near (`rows_near`), wakes one on a
## worker when a player with a spell is near it or somebody sets it alight, and steps it. After each step this node looks
## at one piece: once most of its wood is gone the piece is gone from ValleyWorks' records too, and so from the save.
## Stone stands. What leans on a burnt wall comes down with it. When the fire is out and cold the site goes and what is
## left is drawn as always; he mends it by building again.
## Nothing but the slot's own pieces is touched: the site holds his frame and the ground it stands on, no more.

signal watered(slot: int)
signal caught(slot: int, house: int)
signal burnt(slot: int, id: int, kind: String)
signal went_out(slot: int, lost: int)

const GONE_AT := 0.4                   # of its wood left: it stands no longer
const COLD_S := 12.0                   # after the last flame, until it is his house again and no fire's
const EMBERS_MAX := 6                  # so many places of a fire are kept over a save
const EMBER_REACH_M := 1.2             # a flame so near a piece is that piece's
const EMBER_WAKE_M := 50.0             # inside ValleySpellCaster.SLEEP_M: a site further off does not step
const TORCH_C := 900.0
const TORCH_S := 14.0                  # a torch is held to a wall so long at most

## Tests only: the rule of this name does not hold.
static var planted: StringName = &""

var works: ValleyWorks = null
var caster: ValleySpellCaster = null
var _live := {}                        # site id -> {slot, ids, fuel, look, lost, cold, burning, sig, turn}
var _torches: Array[Dictionary] = []   # {slot, id (piece), left, actor}
var _pours: Array[Dictionary] = []     # {site id, at (its own metres), actor}: buckets thrown, for the next step
var bucket := {}                       # slot -> true: he carries a full one
var _kept := {}                        # slot -> [works.changes, its frames]
var _embers := {}                      # slot -> [piece ids]: alight when the journey was saved, lit again when he is near


func _init(p_works: ValleyWorks) -> void:
	var zzt := Time.get_ticks_usec()
	works = p_works


func bind(p_caster: ValleySpellCaster) -> void:
	var zzt := Time.get_ticks_usec()
	if caster == p_caster:
		return
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd bind:44")
	caster = p_caster
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd bind:45")
	_live.clear()
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd bind:46")
	_pours.clear()
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd bind:47")
	bucket.clear()
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd bind:48")
	caster.own_sites = Callable(self, &"rows_near")
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd bind:49")
	caster.own_job = Callable(self, &"job_of")
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd bind:50")
	caster.after_step = Callable(self, &"_after_step")
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd bind:51")
	caster.site_added.connect(_on_site)
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd bind:52")
	caster.site_removed.connect(_off_site)


# ------------------------------------------------------------------ what can burn

## The player's frames as rows of the caster's plan: {id, kind, type, pos, works: {...}} nearest within `reach`.
func rows_near(at: Vector3, reach: float) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd rows_near:60")
	if works.world == null or planted == &"no_fire":
		return out
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd rows_near:62")
	for slot: int in works.state:
		for g: Array in _groups(slot):
			var r := _row(slot, g, at, reach)
			if not r.is_empty():
				out.append(r)
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd rows_near:67")
	return out


## The slot's frames; counted again only when a piece came or went.
func _groups(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var k: Array = _kept.get(slot, [-1, []])
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _groups:73")
	if int(k[0]) != works.changes:
		k = [works.changes, WorksRules.clusters(works.here(slot))]
		_kept[slot] = k
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _groups:76")
	return k[1]


func _row(slot: int, g: Array, at: Vector3, reach: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var box := AABB()
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _row:81")
	var first := 1 << 40
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _row:82")
	var sig := ""
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _row:83")
	var wood := false
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _row:84")
	for r: Dictionary in g:
		var b := WorksMatter.box_of(r)
		box = b if box.size == Vector3.ZERO else box.merge(b)
		first = mini(first, int(r["id"]))
		sig += "%d," % int(r["id"])
		wood = wood or not is_stone(r)
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _row:90")
	if not wood:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _row:92")
	var m := box.get_center()
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _row:93")
	var near := Vector2(clampf(at.x, box.position.x, box.end.x), clampf(at.z, box.position.z, box.end.z))
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _row:94")
	if near.distance_to(Vector2(at.x, at.z)) > reach:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _row:96")
	var sid := "works:%d:%d" % [slot, first]
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _row:97")
	return {"id": sid, "kind": "structure", "type": "works", "pos": Vector2(m.x, m.z), "seed": 0, "near": near.distance_to(Vector2(at.x, at.z)),
		"slot": slot, "sig": sig, "recs": g, "box": box}


static func is_stone(r: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(r["mat"]) == "stone" or String(r["kind"]) == "hearth"


## What the worker needs, read from the world here on the main thread: the pieces and the ground's heights under them.
func job_of(row: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var box: AABB = (row["box"] as AABB).grow(3.0)
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd job_of:108")
	var h0 := Vector2(floorf(box.position.x), floorf(box.position.z))
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd job_of:109")
	var hx := ceili((box.end.x - h0.x) / WorksMatter.HEIGHT_M) + 1
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd job_of:110")
	var hz := ceili((box.end.z - h0.y) / WorksMatter.HEIGHT_M) + 1
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd job_of:111")
	var heights := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd job_of:112")
	heights.resize(hx * hz)
	# One field holds the whole of it nearly always: read there directly, with what hands have dug laid over it.
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd job_of:114")
	var world := works.world
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd job_of:115")
	var field := world.terrain_field_at(h0.x, h0.y)
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd job_of:116")
	for c: Vector2 in [Vector2(box.end.x, h0.y), Vector2(h0.x, box.end.z), Vector2(box.end.x, box.end.z)]:
		if world.terrain_field_at(c.x, c.y) != field:
			field = null
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd job_of:119")
	var earth := world.earth if is_instance_valid(world.earth) and not world.earth.ledger.tops.is_empty() else null
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd job_of:120")
	for j in hz:
		var z := h0.y + (float(j) + 0.5) * WorksMatter.HEIGHT_M
		for i in hx:
			var x := h0.x + (float(i) + 0.5) * WorksMatter.HEIGHT_M
			if field == null:
				heights[j * hx + i] = world.terrain_y_at(x, z)
				continue
			var dug := earth.changed_y(x, z) if earth != null else NAN
			heights[j * hx + i] = dug if not is_nan(dug) else field.height_at(x, z)
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd job_of:129")
	var recs: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd job_of:130")
	var stone := {}
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd job_of:131")
	for r: Dictionary in row["recs"]:
		recs.append(r.duplicate())
		if is_stone(r):
			stone[int(r["id"])] = true
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd job_of:135")
	return {"recs": recs, "culture": works._culture(), "biome": works._biome(), "heights": heights, "hx": hx, "hz": hz, "h0": h0, "stone": stone,
		"slot": int(row["slot"]), "sig": String(row["sig"])}


# ------------------------------------------------------------------ a site comes and goes

func _on_site(site: ValleyMatterSite) -> void:
	var zzt := Time.get_ticks_usec()
	if site.works.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _on_site:144")
	var w: Dictionary = site.works
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _on_site:145")
	_live[site.site_id] = {"slot": int(w["slot"]), "fuel": w["fuel"], "sig": String(w["sig"]), "lost": 0, "cold": 0.0, "burning": false, "turn": 0,
		"ids": (w["fuel"] as Dictionary).keys()}
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _on_site:147")
	works.hide_look(site.site_id, true)


func _off_site(site: ValleyMatterSite) -> void:
	var zzt := Time.get_ticks_usec()
	if _live.erase(site.site_id):
		works.hide_look(site.site_id, false)


func burning(slot := -1) -> bool:
	var zzt := Time.get_ticks_usec()
	for sid: String in _live:
		if bool(_live[sid]["burning"]) and (slot < 0 or int(_live[sid]["slot"]) == slot):
			return true
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd burning:159")
	return false


## Whether a piece at `at` (world metres) would be set into a fire: the slot's own house there burns now.
func burning_at(slot: int, at: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	for site: ValleyMatterSite in (caster.sites if is_instance_valid(caster) else []):
		var l: Dictionary = _live.get(site.site_id, {})
		if not l.is_empty() and bool(l["burning"]) and int(l["slot"]) == slot and site.contains_local(site.to_local(at)):
			return true
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd burning_at:168")
	return false


## Whose house a site is: its slot, or -1.
func slot_of(site_id: String) -> int:
	var zzt := Time.get_ticks_usec()
	return int((_live[site_id] as Dictionary)["slot"]) if _live.has(site_id) else -1


## The site a piece of `slot` belongs to, awake or not.
func site_name(slot: int, id: int) -> String:
	var zzt := Time.get_ticks_usec()
	for g: Array in _groups(slot):
		for r: Dictionary in g:
			if int(r["id"]) == id:
				return "works:%d:%d" % [slot, int((g[0] as Dictionary)["id"])]
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd site_name:182")
	return ""


func burns(site_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return _live.has(site_id) and bool(_live[site_id]["burning"])


func lost_of(site_id: String) -> int:
	var zzt := Time.get_ticks_usec()
	return int(_live[site_id]["lost"]) if _live.has(site_id) else 0


## Whether a torch is still held to the piece `id` of `slot`.
func torch_at(slot: int, id: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return _torches.any(func(t: Dictionary) -> bool: return int(t["slot"]) == slot and int(t["id"]) == id)


## Nobody is there to see it any more: the torch goes and the site with it; what has burnt has burnt.
func put_down(slot: int, id: int, site_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	for t: Dictionary in _torches.duplicate():
		if int(t["slot"]) == slot and int(t["id"]) == id:
			_torches.erase(t)
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd put_down:203")
	if not _live.has(site_id):
		return
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd put_down:205")
	for site: ValleyMatterSite in caster.sites.duplicate():
		if site.site_id == site_id:
			caster.remove_site(site)


# ------------------------------------------------------------------ his own bucket

## The interact rows of a burning house: the water butt beside it, and with a full bucket the flames within a throw.
func water_candidates(slot: int, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd water_candidates:215")
	if not is_instance_valid(caster) or _live.is_empty():
		return out
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd water_candidates:217")
	if not burning():
		bucket.erase(slot)
		return out
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd water_candidates:220")
	for site: ValleyMatterSite in caster.sites:
		if not burns(site.site_id):
			continue
		var at := site.to_world(site.butt)
		var act := "fill"
		var reach := works.num("butt_m", 2.0)
		if bucket.has(slot):
			act = "throw"
			reach = works.num("throw_m", 3.5)
			var f := site.watch.nearest_fire(site.to_local(pos + Vector3.UP))
			if f.is_empty():
				continue
			at = site.to_world(f["pos"] as Vector3)
		if Vector2(at.x - pos.x, at.z - pos.z).length() > reach or absf(at.y - pos.y) > works.num("throw_up_m", 3.5):
			continue
		out.append({"id": "works:water:" + site.site_id, "kind": "works", "water": act, "site": site.site_id, "at": at, "pos": Vector3(at.x, pos.y, at.z), "reach": reach,
			"fixed": true, "prompt": "[@interact] %s" % works.word("prompt_" + act)})
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd water_candidates:237")
	return out


func use_water(slot: int, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if String(t["water"]) == "fill":
		bucket[slot] = true
		works._toast(works.word("bucket_full"))
		return true
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd use_water:245")
	if not bucket.has(slot) or not is_instance_valid(caster):
		return false
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd use_water:247")
	bucket.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd use_water:248")
	for site: ValleyMatterSite in caster.sites:
		if site.site_id == String(t["site"]):
			_pours.append({"site": site.site_id, "at": site.to_local(t["at"] as Vector3), "actor": int((caster.players.get(slot, {}) as Dictionary).get("actor", 0))})
			if caster.visuals and works.host.has_method(&"spell_form_vfx"):
				var from := (works._actor(slot) as Node3D).global_position + Vector3(0.0, 1.0, 0.0)
				(works.host.call(&"spell_form_vfx") as Object).call(&"play", "water", "cone", from, from + ((t["at"] as Vector3) - from).limit_length(4.0), {})
			watered.emit(slot)
			return true
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd use_water:256")
	return false


## Between two steps, when no worker holds the sim.
func _pour() -> void:
	var zzt := Time.get_ticks_usec()
	for p: Dictionary in _pours:
		for site: ValleyMatterSite in caster.sites:
			if site.site_id == String(p["site"]) and planted != &"dry_bucket":
				site.fire.throw_water(int(p["actor"]), p["at"] as Vector3)
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _pour:265")
	_pours.clear()


# ------------------------------------------------------------------ after each step of the matter

func _after_step(_c: ValleySpellCaster) -> void:
	var zzt := Time.get_ticks_usec()
	_hold_torches()
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _after_step:272")
	_pour()
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _after_step:273")
	for site: ValleyMatterSite in caster.sites.duplicate():
		var l: Dictionary = _live.get(site.site_id, {})
		if l.is_empty():
			continue
		var on := not site.watch.fires.is_empty()
		if on and not bool(l["burning"]):
			l["burning"] = true
			caught.emit(int(l["slot"]), int(site.site_id.get_slice(":", 2)))
		l["cold"] = 0.0 if on else float(l["cold"]) + ValleySpellCaster.STEP_DT
		var ids: Array = l["ids"]
		if bool(l["burning"]) and not ids.is_empty():
			l["turn"] = (int(l["turn"]) + 1) % ids.size()
			var id := int(ids[int(l["turn"])])
			if WorksMatter.left_of(site.region, (l["fuel"] as Dictionary)[id]) < GONE_AT and planted != &"never_gone":
				ids.erase(id)
				_gone(int(l["slot"]), id, l)
		if not bool(l["burning"]):
			if _torches.is_empty() and _changed(site.site_id, l):
				caster.remove_site(site)        # he built on: the site is of the house as it was
		elif float(l["cold"]) >= COLD_S:
			l["burning"] = false
			went_out.emit(int(l["slot"]), int(l["lost"]))
			caster.remove_site(site)


func _changed(sid: String, l: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if int(l.get("seen", -1)) == works.changes:
		return false
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _changed:301")
	l["seen"] = works.changes
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _changed:302")
	for g: Array in WorksRules.clusters(works.here(int(l["slot"]))):
		var first := 1 << 40
		var sig := ""
		for r: Dictionary in g:
			first = mini(first, int(r["id"]))
			sig += "%d," % int(r["id"])
		if "works:%d:%d" % [int(l["slot"]), first] == sid:
			return sig != String(l["sig"])
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _changed:310")
	return true


func _gone(slot: int, id: int, l: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	for dead: Dictionary in works.burn_down(slot, id):
		l["lost"] = int(l["lost"]) + 1
		(l["ids"] as Array).erase(int(dead["id"]))
		burnt.emit(slot, int(dead["id"]), String(dead["kind"]))


# ------------------------------------------------------------------ a fire over a save

## The slot's pieces that burn now, by number, for the save: those a flame of a live site is in or beside.
func alight(slot: int) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd alight:325")
	for id: int in _embers.get(slot, []):
		out.append(id)
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd alight:327")
	for t: Dictionary in _torches:                  # being lit again just now
		if t.has("again") and int(t["slot"]) == slot and not out.has(int(t["id"])) and not works.piece(slot, int(t["id"])).is_empty():
			out.append(int(t["id"]))
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd alight:330")
	for site: ValleyMatterSite in (caster.sites if is_instance_valid(caster) else ([] as Array[ValleyMatterSite])):
		var l: Dictionary = _live.get(site.site_id, {})
		if l.is_empty() or int(l["slot"]) != slot:
			continue
		for f: Dictionary in site.watch.fires.values():
			var at := site.to_world(f["pos"] as Vector3)
			var best := 0
			var best_d := EMBER_REACH_M
			for id2: int in l["ids"]:
				var r := works.piece(slot, id2)
				if r.is_empty():
					continue
				var b := WorksMatter.box_of(r)
				var d := at.distance_to(at.clamp(b.position, b.end))
				if d < best_d:
					best_d = d
					best = id2
			if best != 0 and not out.has(best):
				out.append(best)
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd alight:349")
	out.sort()
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd alight:350")
	return out.slice(0, EMBERS_MAX)


## What the save had alight. It burns on once somebody is near enough for a fire to burn at all (ValleySpellCaster).
func relight(slot: int, ids: Array) -> void:
	var zzt := Time.get_ticks_usec()
	_embers.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd relight:356")
	var list: Array[int] = []
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd relight:357")
	for id_v: Variant in ids:
		var r := works.piece(slot, int(id_v))
		if not r.is_empty() and not is_stone(r) and planted != &"no_embers":
			list.append(int(id_v))
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd relight:361")
	if not list.is_empty():
		_embers[slot] = list


func forget_embers() -> void:
	var zzt := Time.get_ticks_usec()
	_embers.clear()
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd forget_embers:367")
	_torches.clear()                    # another journey's


func _blow_on_embers() -> void:
	var zzt := Time.get_ticks_usec()
	var a: Variant = works.host.get(&"player_actor") if works.host != null else null
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _blow_on_embers:372")
	if not (a is Node3D and is_instance_valid(a) and (a as Node3D).is_inside_tree()):
		return
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd _blow_on_embers:374")
	for slot: int in _embers.keys():
		for id: int in (_embers[slot] as Array).duplicate():
			var r := works.piece(slot, id)
			if not r.is_empty() and not works.here(slot).has(r):
				continue                        # in another town's valley: it waits
			if r.is_empty() or WorksMatter.box_of(r).get_center().distance_to((a as Node3D).global_position) < EMBER_WAKE_M:
				(_embers[slot] as Array).erase(id)
				if not r.is_empty() and set_alight(slot, id):
					(_torches[-1] as Dictionary)["again"] = true
		if (_embers[slot] as Array).is_empty():
			_embers.erase(slot)


# ------------------------------------------------------------------ somebody sets it alight

## `actor` (a Chronicle or body id, 0 nobody's) holds a torch to the piece `id` of `slot`. False when it will not burn.
func set_alight(slot: int, id: int, actor := 0) -> bool:
	var zzt := Time.get_ticks_usec()
	var r := works.piece(slot, id)
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd set_alight:392")
	if not is_instance_valid(caster) and works.host != null and works.host.has_method(&"_valley_spells"):
		works.host.call(&"_valley_spells")       # nobody has cast a spell yet: the valley makes its matter on demand (and binds us)
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd set_alight:394")
	if not is_instance_valid(caster) or r.is_empty() or is_stone(r) or planted == &"no_fire" or not bool(caster.knobs.get("systems.fire_spread", true)):
		return false
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd set_alight:396")
	_torches.append({"slot": slot, "id": id, "left": TORCH_S, "actor": actor})
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd set_alight:397")
	return true


func _hold_torches() -> void:
	var zzt := Time.get_ticks_usec()
	for t: Dictionary in _torches.duplicate():
		var r := works.piece(int(t["slot"]), int(t["id"]))
		var b := WorksMatter.box_of(r) if not r.is_empty() else AABB()
		var site := caster.site_holding(b.get_center()) if not r.is_empty() else null
		if site == null and not r.is_empty():
			caster.wake_near(b.get_center())    # on a worker: it takes when it is there
			continue
		t["left"] = float(t["left"]) - ValleySpellCaster.STEP_DT
		if r.is_empty() or float(t["left"]) <= 0.0 or (site.watch.fires.size() > 1 and not t.has("again")):
			_torches.erase(t)
			continue
		var at := b.get_center()
		at.y = b.position.y + (0.6 if String(r["kind"]) != "roof" else 0.2)
		if not t.has("blame"):
			t["blame"] = site.region.begin_act(int(t["actor"]), &"torch")
		site.region.add_heat(int(t["blame"]), site.to_local(at), 4.0, TORCH_C * ValleySpellCaster.STEP_DT * 4.0)


## Torches wait for their house to wake even while no site steps.
func tick() -> void:
	var zzt := Time.get_ticks_usec()
	if not _embers.is_empty():
		_blow_on_embers()
	zzt = LoadTrace.zz(zzt, "valley_works_fire.gd tick:423")
	if is_instance_valid(caster) and not _torches.is_empty() and caster.sites.is_empty():
		_hold_torches()
