class_name SpellField
extends RefCounted
## Cloud SK magic (docs/cloud/sk/MAGIC.md, "What each school does to a body"): what a player's spell does to the bodies
## of the walked world. MatterSim still does buildings; this does foes, beasts, posts, friends and the caster himself.
##
## `strike` is told of every spell that has left a player's hand (ValleyMagicLife.left_hand). It finds the bodies in the
## shape among the valley's encounters, the lairs of the open country and the dungeon's occupants, hurts them through
## those hosts' own damage paths (armour, poise, kill, loot, combat_hit), and lays a short status on them. `tick` runs
## the statuses, the bolts and waves in flight, the auras, and the runes and wards that stand on open ground (kept and
## saved by ValleyM9SpellBridge under WORLD_SITE).
##
## Every number is in data/magic/walked.json "bodies", every word in the theme's magic/walked.json. Nothing is drawn at
## random. Per player slot; one field per valley (`of`), no singleton. With nothing laid and nothing standing a tick
## allocates nothing.
##
## Who is struck: foes, game and training posts. A friend, a companion and a neutral (the drill-master outside a spar) are
## never struck by an area, unless a neutral is the one aimed at; a soldier of the player's side can be struck by a bolt
## or a touch on him, at the journey's combat.friendly_fire share. The people of the town (side "town") are struck as
## foes are by whatever he sends at them or sweeps over them; whether it was meant, whom it may kill and what follows is TownFighters' to
## say (`_on_town`). They get a body for it, one a frame, described on the worker first. A rune waits for foes, but its fire spares nobody.

const META := &"spell_field"
const SRC_HIT := "spell_bolt"              # the word the hosts and the feel already know a staff's blow by
const SRC_SPREAD := "spell_spread"         # the second and later bodies of the same spell
const SRC_TICK := "spell_tick"             # what burns on in a body afterwards
var _was_below := false
const WALL_MASK := 1                       # the world's own ground and walls
const NEAR_M := 1.45                       # ValleyCombatEncounters.register_projectile_hit's own reach about a landing shot
const LOOK_S := 0.1                        # how often runes and wards look about them

var last: Dictionary = {}                  # the last strike: {slot, school, form, hits: [target ids], bones, leapt}
var _lv: WeakRef = null
var _st: Array[Dictionary] = []            # bodies with a status: {host, id, rec, slot, on: {status: {left, ..}}, guard, calm}
var _flights: Array[Dictionary] = []       # bolts and waves on their way
var _auras: Dictionary = {}                # slot -> {ctx, left, wait}
var _walls: Dictionary = {}                # ward id -> StaticBody3D: earth and ice stop arrows and feet
var _stood: Array[Dictionary] = []         # the standing wards as last looked at
var _runes_out: Array[Dictionary] = []
var _look_t := 0.0
var _ward_again: Dictionary = {}           # "ward:body" -> seconds until that ward touches that body again
var _mend_t := 0.0
var _mark := 0                             # which journey this is about (GameSession.slots, a new one with each load)
var _barrow := 0                           # the barrow's occupants last looked over for what a save left on them
var _due: Dictionary = {}                  # slot -> what the save says of him, until his body stands here
var ice: RiverIce = null                   # cold on open water, and what heat makes of it
var _cast_due: Array[Dictionary] = []      # a bolt on its way to the water: {t, ctx, at, dir}
var _town_due: Array[Dictionary] = []      # people of the town a spell has reached, whose bodies are still being described
const TOWN_WAIT := 10                      # frames a body is waited for before it is described at once
var _embers := FoeCaster.new()             # burns a save left on a player: whoever lit them is not here to tend them


static func of(lv: Node) -> SpellField:
	if lv == null:
		return null
	if lv.has_meta(META):
		return lv.get_meta(META) as SpellField
	var f := SpellField.new()
	f._lv = weakref(lv)
	f.ice = RiverIce.new(lv)
	f.ice.melted.connect(f._dunk)
	f.ice.went_in.connect(f._went_in)
	lv.set_meta(META, f)
	return f


static func rules() -> Dictionary:
	return SpellCraft.rules().get("bodies", {})


static func school_rule(school: String) -> Dictionary:
	return (rules().get("schools", {}) as Dictionary).get(school, {})


static func shape(form: String) -> Dictionary:
	return (rules().get("shapes", {}) as Dictionary).get(form, {})


static func status_rule(status: String) -> Dictionary:
	return (rules().get("statuses", {}) as Dictionary).get(status, {})


func lv() -> Node:
	return _lv.get_ref() as Node if _lv != null else null


func _actor(slot: int) -> RigActor:
	var host := lv()
	if host == null:
		return null
	var a: Variant = host.call(&"fight_actor", slot) if host.has_method(&"fight_actor") else host.get(&"player_actor")
	return a as RigActor if is_instance_valid(a) and a is RigActor else null


func _caster() -> ValleySpellCaster:
	var host := lv()
	var sp: Variant = host.get(&"_spells") if host != null else null
	return sp as ValleySpellCaster if is_instance_valid(sp) and sp is ValleySpellCaster else null


func bridge() -> ValleyM9SpellBridge:
	var sp := _caster()
	if sp != null and sp.m9_bridge != null:
		return sp.m9_bridge
	var host := lv()
	var s: Variant = host.get(&"session") if host != null else null
	return (s as Object).get(&"m9_spell_bridge") as ValleyM9SpellBridge if is_instance_valid(s) and s is Object else null


# ------------------------------------------------------------------ the bodies of the world

func _hosts(at: Vector3) -> Array[Object]:
	var out: Array[Object] = []
	var host := lv()
	if host == null:
		return out
	if bool(host.get(&"_in_dungeon")):
		var df: Variant = host.call(&"_dungeon_foes") if host.has_method(&"_dungeon_foes") else null
		if is_instance_valid(df) and df is DungeonBestiary:
			out.append(df)
		return out
	var ce: Variant = host.get(&"combat_encounters")
	if is_instance_valid(ce) and ce is ValleyCombatEncounters:
		out.append(ce)
	var w: Variant = host.get(&"world")
	var wm: Variant = (w as Object).get(&"wild_monsters") if is_instance_valid(w) and w is Object else null
	if is_instance_valid(wm) and wm is Object:
		for b: Variant in (wm as Object).call(&"all"):
			if is_instance_valid(b) and b is DungeonBestiary and (not (b is WildBestiary) or (b as WildBestiary).centre.distance_to(at) < WildBestiary.REACH_M * 2.0):
				out.append(b)
	return out


## One body as the shapes see it: {host, id, rec, pos (feet), h, r, side, dead_k}. side: "foe" | "game" | "post" |
## "friend" | "neutral". {} when it is down or away.
static func _row(host: Object, rec: Dictionary) -> Dictionary:
	if host is DungeonBestiary:
		if not bool(rec.alive):
			return {}
		var b := host as DungeonBestiary
		return {"host": host, "id": String(rec.id), "rec": rec, "pos": b._body_pos(rec), "h": b._height_of(rec), "r": float(rec.radius),
			"side": "foe", "dead_k": (rec.ai as MonsterAI).damage_multiplier("sanctity"), "name": String(rec.display_name)}
	if not bool(rec.get("alive", false)) or not bool(rec.get("present", true)) or String(rec.get("state", "")) == "yielded":
		return {}
	var kind := String(rec.get("kind", ""))
	if kind == ValleyCombatEncounters.TOWNSMAN:
		var lies := String(rec.get("state", "")) == "floored"
		return {"host": host, "id": String(rec.id), "rec": rec, "pos": TownDead.middle(rec) if lies else rec["pos"], "h": 0.5 if lies else float(rec.get("height", 1.6)),
			"r": 0.6 if lies else float(rec.get("radius", 0.45)), "side": "town", "dead_k": 1.0, "name": String(rec.get("display_name", ""))}
	var side := "neutral"
	if bool(rec.get("friendly", false)):
		side = "friend"
	elif bool(rec.get("hostile", false)) or bool(rec.get("spar_active", false)):
		side = "foe"
	elif kind == "dummy":
		side = "post"
	elif kind == "stag":
		side = "game"
	return {"host": host, "id": String(rec.get("id", "")), "rec": rec, "pos": rec["pos"], "h": float(rec.get("height", 1.6)),
		"r": float(rec.get("radius", 0.45)), "side": side, "dead_k": 1.0, "name": String(rec.get("display_name", ""))}


## `town`: with those who go about their day in the town and have no body for a blow yet (TownFighters.rows_near).
func _rows(at: Vector3, reach: float, town := false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if town and _town() != null:
		for r: Dictionary in _town().rows_near(at, reach):
			if _flat(r.pos, at) <= reach + float(r.r) and absf((r.pos as Vector3).y - at.y) <= reach + 2.5:
				out.append(r)
	for host: Object in _hosts(at):
		for rec: Dictionary in ((host as DungeonBestiary).occupants if host is DungeonBestiary else (host as ValleyCombatEncounters)._all_targets()):
			var row := _row(host, rec)
			if not row.is_empty() and _flat(row.pos, at) <= reach + float(row.r) and absf((row.pos as Vector3).y - at.y) <= reach + 2.5:
				out.append(row)
	return out


func _town() -> TownFighters:
	var host := lv() as LivingValley
	return host.fighters_about() if host != null and not _below() else null


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _mid(row: Dictionary) -> Vector3:
	return (row.pos as Vector3) + Vector3(0.0, float(row.h) * 0.55, 0.0)


static func _is_dead(row: Dictionary) -> bool:
	return float(row.dead_k) >= float(school_rule("sanctity").get("dead_from", INF))


## The world between two points: {} when nothing stands there, else the ray's hit.
func _wall(a: Vector3, b: Vector3) -> Dictionary:
	var host := lv() as Node3D
	if host == null or not host.is_inside_tree() or a.distance_squared_to(b) < 1e-6:
		return {}
	var q := PhysicsRayQueryParameters3D.create(a, b, WALL_MASK)
	return host.get_world_3d().direct_space_state.intersect_ray(q)


func _clear(a: Vector3, row: Dictionary) -> bool:
	var m := _mid(row)
	if row.host is DungeonBestiary:
		var b := row.host as DungeonBestiary
		if b.wall_between(b.world_to_cell(Vector3(a.x, (row.pos as Vector3).y, a.z)), b.world_to_cell(row.pos)):
			return false
	var hit := _wall(a, m)                       # (a training post is a piece of the world too: its own wood hides nobody)
	return hit.is_empty() or _flat(hit.position, row.pos) <= float(row.r) + 0.15


# ------------------------------------------------------------------ water and metal on a body

## Is it soaked: by a spell, or by the rain it stands in?
func is_wet(row: Dictionary) -> bool:
	# (a training post is a piece of the world: the look at the sky starts clear of its own wood)
	return has_status(String(row.id), "wet") or rained_on((row.pos as Vector3) + Vector3(0.0, float(row.h) + (0.6 if String(row.side) == "post" else 0.0), 0.0))


## Does rain fall on a head at `at`? Not below ground, not in a drizzle, not under a roof.
func rained_on(at: Vector3) -> bool:
	var rule: Dictionary = rules().get("rain", {})
	if rule.is_empty() or _below():
		return false
	var host := lv()
	var ses: Variant = host.get(&"session") if host != null else null
	var sky: Variant = (ses as Object).get(&"weather_sim") if is_instance_valid(ses) and ses is Object else null
	if not is_instance_valid(sky) or not (sky is WeatherClimateSim):
		return false
	var w := sky as WeatherClimateSim
	if not (w.weather_state in (rule.get("states", []) as Array)) or w.precipitation_bps < int(rule.get("from_bps", 0)):
		return false
	return _wall(at + Vector3(0.0, 0.15, 0.0), at + Vector3(0.0, float(rule.get("roof_m", 0.0)), 0.0)).is_empty()


## What it wears, by the host's own word for the armour: iron holds heat, soft stuff drinks water.
static func _in_metal(row: Dictionary) -> bool:
	return String((row.rec as Dictionary).get("armor_type", "")) in IRON


static func _in_soft(rec: Dictionary) -> bool:
	return String(rec.get("armor_type", "")) in (rules().get("soft", []) as Array)


## The same for a player's body that a foe's spell of `school` has reached: {hurt: times the damage, touch: times what the
## school leaves on him (0 = nothing takes hold), wet, metal}.
func conducts(target: RigActor, school: String) -> Dictionary:
	var out := {"hurt": 1.0, "touch": 1.0, "wet": false, "metal": false}
	var slot := _slot_of(target)
	var t: Dictionary = ((SpellCraft.rules().get("foes", {}) as Dictionary).get("conduct", {}) as Dictionary).get(school, {})
	if slot < 0 or t.is_empty():
		return out
	var ses: Variant = lv().get(&"session")
	out.wet = rained_on(target.global_position + Vector3(0.0, 1.8, 0.0))
	if is_instance_valid(ses) and ses is Object:
		var needs: Variant = (ses as Object).get(&"needs")
		if is_instance_valid(needs) and needs is NeedsSim:
			out.wet = bool(out.wet) or float((needs as NeedsSim).state_of(slot).get("wetness", 0.0)) >= float((rules().get("rain", {}) as Dictionary).get("soaked_from", INF))
	out.metal = wears_iron(lv(), slot)
	for k: String in ["wet", "metal"]:
		if bool(out[k]):
			out.hurt *= float(t.get(k, 1.0))
			out.touch *= float(t.get(k + "_touch", 1.0))
	return out


# ------------------------------------------------------------------ a spell leaves a hand

## `recipe`: {substance, form, modifiers, intensity_mult, lifetime_mult, plain}. `in_matter`: the spell fell on a matter
## site, whose own rune or ward it then is. Returns `last`.
func strike(slot: int, recipe: Dictionary, from: Vector3, to: Vector3, in_matter := false) -> Dictionary:
	var school := String(recipe.get("substance", ""))
	var form := String(recipe.get("form", ""))
	last = {"slot": slot, "school": school, "form": form, "hits": [], "bones": 0, "leapt": ""}
	var rule := school_rule(school)
	if rule.is_empty() or not from.is_finite() or not to.is_finite():
		return last
	_journey()
	_price(slot, rule)
	var ctx := _ctx(slot, recipe)
	ctx["log"] = last
	var way := to - from
	var dir := way.normalized() if way.length_squared() > 1e-6 else Vector3.FORWARD
	_at_water(ctx, from, to, dir)
	match form:
		"touch":
			_touch(ctx, from, dir)
		"bolt":
			if not bool(ctx.plain):              # a known bolt flies as a projectile of its own (bolt_landed)
				var s := shape("bolt")
				_launch(ctx, from, dir, minf(way.length() + float(s.get("past_m", 0.0)), float(s.get("reach_m", 0.0))), s)
		"wave":
			var up := Vector3(0.0, float(shape("wave").get("up_m", 0.0)), 0.0)
			_launch(ctx, from + up, dir, way.length(), shape("wave"))
		"cone":
			_cone(ctx, from, to, dir)
		"aura":
			_auras[slot] = {"ctx": ctx, "recipe": recipe, "left": float(shape("aura").get("lasts_s", 0.0)) * float(recipe.get("lifetime_mult", 1.0)), "wait": 0.0}
		"rune", "ward":
			if not in_matter and bridge() != null:
				var flat := Vector3(dir.x, 0.0, dir.z)
				flat = flat.normalized() if flat.length_squared() > 1e-6 else Vector3.FORWARD
				var a := _actor(slot)
				last["laid"] = bridge().lay_world(slot, a.actor_id if a != null else 0, recipe, to, flat, int(shape(form).get("keep", 0)), _below())
			_look_t = 0.0
	return last


func _ctx(slot: int, recipe: Dictionary) -> Dictionary:
	var form := String(recipe.get("form", ""))
	var width := 1.0
	for m: Variant in recipe.get("modifiers", []):
		width *= float((rules().get("width_of", {}) as Dictionary).get(String(m), 1.0))
	return {"slot": slot, "school": String(recipe.get("substance", "")), "form": form, "plain": bool(recipe.get("plain", false)),
		"k": maxf(0.1, float(recipe.get("intensity_mult", 1.0))), "lasts": maxf(0.1, float(recipe.get("lifetime_mult", 1.0))),
		"width": width, "hit": {}, "n": 0, "log": {"hits": [], "bones": 0, "leapt": ""}}


## What the school takes of its caster besides Will: rot a bite of his own health (never the last point), sanctity the
## coming back of his Will for a while.
func _price(slot: int, rule: Dictionary, share := 1.0) -> void:
	var a := _actor(slot)
	if a == null:
		return
	var bite := float(rule.get("bite_hp", 0.0)) * share
	if bite > 0.0 and a.vitals != null and a.vitals.hp > 1.0:
		a.vitals.hp = maxf(1.0, a.vitals.hp - bite)
	if rule.has("hush_s") and _caster() != null:
		_caster().hush_will(a.actor_id, float(rule["hush_s"]))


func _touch(ctx: Dictionary, from: Vector3, dir: Vector3) -> void:
	var s := shape("touch")
	var a := _actor(int(ctx.slot))
	var start := from
	if a != null:                                # from the caster's own chest: a foe who stands close is nearer than the staff's head
		start = Vector3(a.global_position.x, from.y, a.global_position.z)
	var reach := float(s.get("reach_m", 0.0)) + 0.5
	var row := _first_on(start, from + dir * reach, float(s.get("width_m", 0.0)) * float(ctx.width), {})
	if not row.is_empty() and _clear(start, row):
		_hit(ctx, row, dir, _mid(row), 1.0)
	elif String(ctx.school) == "sanctity":
		_mend(int(ctx.slot), "touch", Vector3.INF, 0.0)
	_bones(ctx, start + dir * reach * 0.7, reach * 0.6)


func _cone(ctx: Dictionary, from: Vector3, to: Vector3, dir: Vector3) -> void:
	var s := shape("cone")
	var a := _actor(int(ctx.slot))
	var start := Vector3(a.global_position.x, from.y, a.global_position.z) if a != null else from
	var reach := float(s.get("reach_m", 0.0))
	var half := cos(deg_to_rad(clampf(float(s.get("half_deg", 0.0)) * float(ctx.width), 5.0, 85.0)))
	var aim := Vector2(to.x - start.x, to.z - start.z)
	var aimed := _first_on(start, to, 0.2, {})
	var rows := _rows(start, reach, true)
	rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return _flat(x.pos, start) < _flat(y.pos, start))
	for row: Dictionary in rows:
		if not _in_area(row, aimed):
			continue
		var d := Vector2((row.pos as Vector3).x - start.x, (row.pos as Vector3).z - start.z)
		if not _in_fan(d, float(row.r), aim, half):
			continue
		if not _clear(start, row):
			continue
		_hit(ctx, row, Vector3(d.x, 0.0, d.y).normalized() if d.length() > 0.05 else dir, _mid(row), 1.0)
	_bones(ctx, start + Vector3(dir.x, 0.0, dir.z) * reach * 0.5, reach * 0.5)


## Whether a body `d` off is in a fan toward `aim`: by the angle to its near edge, so a broad body half inside it is in it.
static func _in_fan(d: Vector2, r: float, aim: Vector2, half_cos: float) -> bool:
	if d.length() <= r + 0.3:
		return true
	return aim.length() >= 0.05 and acos(clampf(d.normalized().dot(aim.normalized()), -1.0, 1.0)) - asin(clampf(r / d.length(), 0.0, 1.0)) <= acos(half_cos)


static func _in_area(row: Dictionary, aimed: Dictionary) -> bool:
	if row.side in ["foe", "game", "post", "town"]:
		return true
	return String(row.side) == "neutral" and not aimed.is_empty() and aimed.host == row.host and String(aimed.id) == String(row.id)


## The first body the line a..b passes within `width` of, or {}.
func _first_on(a: Vector3, b: Vector3, width: float, skip: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var bt := INF
	for row: Dictionary in _rows((a + b) * 0.5, a.distance_to(b) * 0.5 + width, true):
		if skip.has(row.id):
			continue
		var t := _along(a, b, row, width)
		if t >= 0.0 and t < bt:
			bt = t
			best = row
	return best


## How far along a..b (metres) the line comes within `width` of the body, or -1.
static func _along(a: Vector3, b: Vector3, row: Dictionary, width: float) -> float:
	var r := float(row.r) + width
	var h := float(row.h)
	var feet: Vector3 = row.pos
	var lo := minf(float(row.r), h * 0.5)
	var cp := Geometry3D.get_closest_points_between_segments(a, b, feet + Vector3(0.0, lo, 0.0), feet + Vector3(0.0, maxf(h - lo, h * 0.5), 0.0))
	var d: float = cp[0].distance_to(cp[1])
	return maxf(0.0, a.distance_to(cp[0]) - sqrt(maxf(0.0, r * r - d * d))) if d <= r else -1.0


# ------------------------------------------------------------------ cold and heat on open water (RiverIce)

static func _ice_shape(form: String) -> Dictionary:
	return (RiverIce.rules().get("shapes", {}) as Dictionary).get(form, {})


static func _melt_m(form: String) -> float:
	return float((RiverIce.rules().get("melt", {}) as Dictionary).get(form, 0.0))


## A cold or a hot spell and the water before him: a touch, a fan and a line take it at once, a bolt when it gets there.
func _at_water(ctx: Dictionary, from: Vector3, to: Vector3, dir: Vector3) -> void:
	var school := String(ctx.school)
	if _below() or not (school in ["cold", "heat"]) or not (String(ctx.form) in ["touch", "bolt", "cone", "wave"]):
		return
	var a := _actor(int(ctx.slot))
	var feet := a.global_position if a != null else from
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() < 0.05 and a != null:
		flat = Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw))
	flat = flat.normalized()
	var cold := school == "cold"
	var s := _ice_shape(String(ctx.form))
	match String(ctx.form):
		"bolt":
			var end := from + dir * minf(from.distance_to(to) + 1.5, float(shape("bolt").get("reach_m", 0.0)))
			var body := _first_on(from, end, float(shape("bolt").get("width_m", 0.0)), {})
			if not body.is_empty():
				end = _mid(body)
			var at := ice.meets(from, end)
			if at == Vector3.INF and not body.is_empty() and ice.top_at(end.x, end.z) > -INF and end.y - ice.top_at(end.x, end.z) < 2.5:
				at = end                              # who stands on it takes the bolt, and the ice under him the heat
			if at != Vector3.INF:
				_cast_due.append({"t": from.distance_to(at) / maxf(1.0, float(shape("bolt").get("speed_mps", 24.0))), "ctx": ctx, "at": at, "dir": flat})
		"touch":
			_take(ctx, RiverIce.disc(feet + flat * 1.6, float(s.get("reach_m", 0.0)) if cold else _melt_m("touch")), feet.y)
		"cone":
			_take(ctx, RiverIce.disc(feet, float(s.get("reach_m", 0.0)) if cold else _melt_m("cone"), flat, float(shape("cone").get("half_deg", 40.0)) * float(ctx.width)), feet.y)
		"wave":
			_take(ctx, RiverIce.strip(feet, flat, 0.0, float(s.get("long_m", 0.0)), (float(s.get("wide_m", 0.0)) if cold else 2.0 * _melt_m("wave")) * float(ctx.width)), feet.y)


func _land(dt: float) -> void:
	for d: Dictionary in _cast_due.duplicate():
		d.t = float(d.t) - dt
		if float(d.t) > 0.0:
			continue
		_cast_due.erase(d)
		var s := _ice_shape("bolt")
		var at: Vector3 = d.at
		var half := float(s.get("long_m", 0.0)) * 0.5
		if String((d.ctx as Dictionary).school) == "cold":
			_take(d.ctx, RiverIce.strip(at, d.dir, half, half, float(s.get("wide_m", 0.0)) * float(d.ctx.width)), at.y)
		else:
			_take(d.ctx, RiverIce.disc(at, _melt_m("bolt")), at.y)


func _water_about(ctx: Dictionary, feet: Vector3, key: String) -> void:
	if _below():
		return
	var cold := String(ctx.school) == "cold"
	_take(ctx, RiverIce.disc(feet, (float(_ice_shape("aura").get("reach_m", 0.0)) if cold else _melt_m("aura")) * float(ctx.width)), feet.y, key)


func _take(ctx: Dictionary, where: Dictionary, y: float, key := "") -> void:
	if String(ctx.school) == "cold":
		var p := ice.freeze(int(ctx.slot), where, y, float(ctx.lasts), key)
		if not p.is_empty():
			ctx.log["froze"] = (p.cells as Dictionary).size()
			SpellTraces.of(lv()).froze(int(ctx.slot), p.cells)
	else:
		ctx.log["thawed"] = int(ctx.log.get("thawed", 0)) + ice.thaw(where)


## The ice went from under these square metres: whoever stood on them is in the water, wet and chilled, and pays for it.
func _dunk(cells: Dictionary) -> void:
	ice.fell.clear()
	var ce := ice._encounters()
	if ce != null:
		for t: Dictionary in ce._fighters + ce._wolves:
			var p: Vector3 = t.pos
			var c := RiverIce.cell_of(p.x, p.z)
			if cells.has(c) and absf(p.y - float(cells[c])) <= 0.8:
				_went_in(ce, t)
	var d: Dictionary = RiverIce.rules().get("dunk", {})
	for a: RigActor in ice._players():
		var p := a.global_position
		var c := RiverIce.cell_of(p.x, p.z)
		if cells.has(c) and absf(p.y - float(cells[c])) < 0.8 and a.vitals != null:
			ice.fell.append("slot:%d" % a.slot)
			a.vitals.limp = maxf(a.vitals.limp, float(d.get("limp_s", 0.0)))
			a.vitals.spend(float(d.get("wind", 0.0)))
			var b: Dictionary = a.get_meta(FoeCaster.BURN_META, {})
			if not b.is_empty():
				b["s"] = 0.0                              # what burned on him is out


## A foe is in the water against his will: the ice went from under him, or a blow threw him over its edge (FoeWater).
func _went_in(ce: ValleyCombatEncounters, t: Dictionary) -> void:
	var row := _row(ce, t)
	if row.is_empty():
		return
	ice.fell.append(String(t.id))
	t["in_water"] = true
	_drop(String(t.id), "burning")
	_put(row, _local(), "wet", 1.0)
	_put(row, _local(), "chilled", 1.0)
	ce.keep_reeling(t, float((RiverIce.rules().get("dunk", {}) as Dictionary).get("reel_s", 0.0)))


func _local() -> int:
	var host := lv()
	return int(host.get(&"local_slot")) if host != null and host.get(&"local_slot") != null else 0


# ------------------------------------------------------------------ bolts and waves on their way

func _launch(ctx: Dictionary, from: Vector3, dir: Vector3, far: float, s: Dictionary) -> void:
	while _flights.size() >= maxi(1, int(rules().get("max_flights", 0))):
		_flights.pop_front()
	var back := Vector3.ZERO                     # the staff's head may already be past a foe who has closed in
	var a := _actor(int(ctx.slot))
	if a != null and String(ctx.form) == "bolt":
		back = Vector3(a.global_position.x, from.y, a.global_position.z) - from
	_flights.append({"ctx": ctx, "p": from + back, "dir": dir if back == Vector3.ZERO else (from + dir * far - from - back).normalized(),
		"left": far + back.length(), "v": float(s.get("speed_mps", 0.0)), "w": float(s.get("width_m", 0.0)) * float(ctx.width)})


func _fly(dt: float) -> void:
	for i in range(_flights.size() - 1, -1, -1):
		if _fly_one(_flights[i], dt):
			_flights.remove_at(i)


## One step of a bolt (ends in the first body or wall) or a wave (goes through bodies, ends at a wall). True when over.
func _fly_one(f: Dictionary, dt: float) -> bool:
	var ctx: Dictionary = f.ctx
	var a: Vector3 = f.p
	var step := minf(float(f.v) * dt, float(f.left))
	var b := a + (f.dir as Vector3) * step
	f.left = float(f.left) - step
	var wall := _wall(a, b)
	if not wall.is_empty():
		b = wall.position
	var over := not wall.is_empty() or float(f.left) <= 0.001
	if String(ctx.form) == "wave":
		var mid := (a + b) * 0.5
		var low := Vector3(0.0, float(shape("wave").get("up_m", 0.0)), 0.0)
		for row: Dictionary in _rows(mid - low, a.distance_to(b) * 0.5 + float(f.w), true):
			if (ctx.hit as Dictionary).has(row.id) or not _in_area(row, {}) or absf((row.pos as Vector3).y - (mid - low).y) > 1.6:
				continue
			if row.host is DungeonBestiary and not _clear(a, row):
				continue
			_hit(ctx, row, f.dir, _mid(row), 1.0)
		_bones(ctx, mid - low, float(f.w))
	else:
		var row := _first_on(a, b, float(f.w), {})
		if not row.is_empty():
			_hit(ctx, row, f.dir, a + (f.dir as Vector3) * _along(a, b, row, float(f.w)), 1.0)
			b = _mid(row)
			over = true
		if over:
			_bones(ctx, b, float(school_rule("sanctity").get("bones_m", 0.0)))
			_matter_below(ctx, b, f.dir)
			if String(ctx.school) == "heat" and row.is_empty() and String(ctx.form) == "bolt":
				SpellTraces.of(lv()).burn(int(ctx.slot), "bolt", b, f.dir)
	f.p = b
	return over


## A written bolt that lands in a lair burns its straw and wets its floor as a known one does.
func _matter_below(ctx: Dictionary, at: Vector3, dir: Vector3) -> void:
	for host: Object in _hosts(at):
		if host is DungeonBestiary:
			(host as DungeonBestiary)._spell_matter(at, dir, String(ValleySpellCaster.ELEMENT_OF_SUBSTANCE.get(String(ctx.school), "")), int(ctx.slot))


## The school of a bolt's element word ("" for none).
static func school_of(element: String) -> String:
	for s: String in ValleySpellCaster.ELEMENT_OF_SUBSTANCE:
		if String(ValleySpellCaster.ELEMENT_OF_SUBSTANCE[s]) == element:
			return s
	return element if not school_rule(element).is_empty() else ""


## The body a known bolt's projectile has met, {} for none.
func _struck(info: Dictionary) -> Dictionary:
	var want := String(info.get("target_id", ""))
	var col: Variant = info.get("collider", null)
	if want == "" and is_instance_valid(col) and col is Node:
		want = String((col as Node).get_meta(&"combat_target_id", ""))
	var at: Vector3 = info.get("position", Vector3.ZERO)
	var best := {}
	var bd := NEAR_M
	for row: Dictionary in _rows(at, NEAR_M):
		if String(row.id) == want:
			return row
		# A straw man is a piece of the world and wears no name: the encounters take the nearest body then, and so do we.
		var d := at.distance_to((row.pos as Vector3) + Vector3(0.0, float(row.h) * 0.52, 0.0))
		if want == "" and row.host is ValleyCombatEncounters and d < bd:
			bd = d
			best = row
	return best


## A known bolt about to deal its projectile's damage: `info` with what water on that body makes of it (iron: on_iron).
func bolt_meets(info: Dictionary) -> Dictionary:
	var school := school_of(String(info.get("element", "")))
	var row := _struck(info) if school != "" else {}
	if row.is_empty():
		return info
	var out := info.duplicate()
	out["damage"] = float(info.get("damage", 22.0)) * (float(school_rule(school).get("on_wet", 1.0)) if is_wet(row) else 1.0)
	return out


## A known bolt's projectile struck home (LivingValley._on_player_projectile_impacted): it has dealt its own damage, so
## only what the school lays on a body is done here.
func bolt_landed(slot: int, info: Dictionary) -> void:
	var school := school_of(String(info.get("element", "")))
	if school == "":
		return
	var ctx := _ctx(slot, {"substance": school, "form": "bolt", "plain": true})
	ctx["log"] = last if String(last.get("school", "")) == school else ctx.log
	var best := _struck(info)
	if best.is_empty():
		if school == "heat" and info.get("position") is Vector3:
			SpellTraces.of(lv()).burn(slot, "bolt", info["position"], info.get("dir", Vector3.FORWARD))
		return
	(ctx.hit as Dictionary)[String(best.id)] = true
	if String(best.side) == "town" and not bool((best.rec as Dictionary).get("meant", false)):
		return                                       # it did him nothing (a warning, or he is down by it)
	(ctx.log.hits as Array).append(String(best.id))
	var dir: Vector3 = info.get("dir", Vector3.FORWARD)
	_lay(ctx, best, dir)
	_leap(ctx, best)


# ------------------------------------------------------------------ the people of the town

## A spell reaches one of the town. True when it does them harm now, `row` being their fighter's body then; false when it does none, or
## when they are still being described: they are struck a moment later (_town_step), the nearest first, so a fan of flame runs over them.
func _on_town(ctx: Dictionary, row: Dictionary, dir: Vector3, at: Vector3, share: float) -> bool:
	var tf := _town()
	if tf == null:
		return false
	var a: ValleyResidents.Agent = row.agent if row.has("agent") else tf.by_eid(int(String(row.id).get_slice(":", 1)))
	if a == null:
		return false
	var school := String(ctx.school)
	if row.host is TownFighters and not row.has("asked") and not (school in TownFighters.HARMLESS) and tf._described_soon(a):
		row["asked"] = 0
		_town_due.append({"ctx": ctx, "row": row, "dir": dir, "at": at, "share": share})
		return false
	(ctx.log.get_or_add("met", []) as Array).append(String(row.id))      # whom it came to, harmed or spared
	var r := tf.struck_from_afar(a, "spell", school, String(ctx.form) == "aura", a.pos)
	if r.is_empty():
		return false
	row.merge(_row(tf._enc(), r["f"]), true)
	return true


func _town_step() -> void:
	var tf := _town()
	if tf == null:
		_town_due.clear()
		return
	var d: Dictionary = _town_due[0]
	var a: ValleyResidents.Agent = d.row.agent
	d.row["asked"] = int(d.row.asked) + 1
	var rigs := tf._res()._rigs
	if int(d.row.asked) < TOWN_WAIT and rigs != null and not rigs.has_desc("fight:%d" % a.eid) and not tf.rows.has(a.eid):
		return
	_town_due.pop_front()
	_hit(d.ctx, d.row, d.dir, d.at, float(d.share))


## Will this spell strike somebody of the town as it leaves his hand? Then the wound is the deed, not the cast (MagicLaw.on_cast).
func meets_town(slot: int, recipe: Dictionary, from: Vector3, to: Vector3) -> bool:
	if String(recipe.get("substance", "")) in TownFighters.HARMLESS + TownFighters.LIGHT_SCHOOLS or _town() == null or not to.is_finite():
		return false
	var ctx := _ctx(slot, recipe)
	var a := _actor(slot)
	var form := String(ctx.form)
	# (a known bolt leaves from the hand as a shot of its own; a written one and a touch begin at his breast)
	var start := Vector3(a.global_position.x, from.y, a.global_position.z) if a != null and not (form == "bolt" and bool(ctx.plain)) else from
	var dir := (to - from).normalized()
	match form:
		"bolt":
			return String(_first_on(start, to + dir * float(shape(form).get("past_m", 0.0)), float(shape(form).get("width_m", 0.0)) * float(ctx.width), {}).get("side", "")) == "town"
		"touch":
			return String(_first_on(start, from + dir * (float(shape(form).get("reach_m", 0.0)) + 0.5), float(shape(form).get("width_m", 0.0)) * float(ctx.width), {}).get("side", "")) == "town"
		"wave", "cone":
			var fan := form == "cone"
			var half := cos(deg_to_rad(clampf(float(shape("cone").get("half_deg", 0.0)) * float(ctx.width), 5.0, 85.0)))
			var mid := start if fan else (from + to) * 0.5
			for row: Dictionary in _rows(mid, float(shape("cone").get("reach_m", 0.0)) if fan else from.distance_to(to) * 0.5 + 1.0, true):
				if String(row.side) != "town":
					continue
				if _in_fan(Vector2((row.pos as Vector3).x - start.x, (row.pos as Vector3).z - start.z), float(row.r), Vector2(to.x - start.x, to.z - start.z), half) if fan \
						else _along(from + Vector3.UP * 0.9, to + Vector3.UP * 0.9, row, float(shape("wave").get("width_m", 0.0)) * float(ctx.width)) >= 0.0:
					return true
	return false


## One of the town is alight, by no spell on him: a burning house (TownFighters.burnt_by_fire).
func set_alight(rec: Dictionary) -> void:
	var tf := _town()
	var row := _row(tf._enc(), rec) if tf != null and not _gone(rec) else {}
	if not row.is_empty():
		_put(row, _local(), "burning", 1.0)


## The burn on this one is put out.
func put_out(id: String) -> void:
	_drop(id, "burning")


## Whatever lies on this one ends here: his body is taken away.
func let_go(id: String) -> void:
	for i in range(_st.size() - 1, -1, -1):
		if String(_st[i].id) == id:
			_clear_fields(_st[i].rec)
			_st.remove_at(i)


# ------------------------------------------------------------------ a body is struck

## The spell strikes one body: damage by its host, then what the school lays on it. `share`: of the shape's damage.
func _hit(ctx: Dictionary, row: Dictionary, dir: Vector3, at: Vector3, share: float) -> Dictionary:
	var school := String(ctx.school)
	var rule := school_rule(school)
	(ctx.hit as Dictionary)[String(row.id)] = true
	if String(row.side) == "town" and not _on_town(ctx, row, dir, at, share):
		return {}
	var raw := float((rules().get("base", {}) as Dictionary).get(String(ctx.form), 0.0)) * float(ctx.k) * share
	raw *= float(rule.get("hurt_dead", rule.get("hurt", 0.0))) if _is_dead(row) else float(rule.get("hurt", 0.0))
	if is_wet(row):
		raw *= float(rule.get("on_wet", 1.0))
	if String(ctx.form) == "bolt" and _caster() != null:
		raw *= ValleySpellCaster.sk_school_fx(_caster().sk_book(), int(ctx.slot), school, ".bolt_damage_mult", 1.0)
	if String(row.side) == "friend":
		var ff := (row.host as ValleyCombatEncounters).friendly_fire_mult()
		if ff <= 0.0:
			return {}
		raw *= ff
	var source := SRC_HIT if int(ctx.n) == 0 else SRC_SPREAD
	ctx["n"] = int(ctx.n) + 1
	var res := _hurt(row, int(ctx.slot), school, raw, dir, at, source, float(rule.get("poise", 0.0)) * share, bool(rule.get("breaks_guard", false)),
		float(rule.get("pierce", 0.0)))
	(ctx.log.hits as Array).append(String(row.id))
	if bool((row.rec as Dictionary).get("alive", false)):
		_lay(ctx, row, dir)
	elif school == "sanctity":
		_still(row.host, row.rec, int(ctx.slot))
	if not bool(ctx.get("no_leap", false)):
		_leap(ctx, row)
	return res


## A blade with a spell bound in it has struck the body `id` (SpellBinding.on_blow; the blow has dealt its own): a little of
## the school's hurt, then what it lays on a body. A share of the blow, not a second one: no freeze, no poise, no wear.
## False when the touch is nothing to that body: what is made of the stuff, the living under sanctity, one rotted through.
func blow(slot: int, recipe: Dictionary, id: String, dir: Vector3) -> bool:
	_journey()
	var a := _actor(slot)
	var school := String(recipe.get("substance", ""))
	var rule := school_rule(school)
	if a == null or rule.is_empty():
		return false
	var host: Object = null
	var row: Dictionary = {}
	var rec: Dictionary = {}
	for h: Object in _hosts(a.global_position):
		rec = (h as DungeonBestiary).find(id) if h is DungeonBestiary else (h as ValleyCombatEncounters)._targets_by_id.get(id, {})
		if not rec.is_empty():
			host = h
			row = _row(h, rec)
			break
	if row.is_empty():                           # the steel itself has felled him: hallowed steel keeps the dead down
		if school != "sanctity" or not (host is DungeonBestiary) or float(rec.get("rise_at", -1.0)) < 0.0:
			return false
		_price(slot, rule)
		_still(host, rec, slot)
		return true
	if not (row.side in ["foe", "game", "town"]) or not _takes(row, school):
		return false
	var b: Dictionary = rules().get("blow", {})
	_price(slot, rule, float(b.get("bite", 1.0)))
	var ctx := _ctx(slot, recipe)
	ctx["shove"] = 0.0
	last = {"slot": slot, "school": school, "form": "blow", "hits": [id], "bones": 0, "leapt": ""}
	_show(school, "touch", _mid(row), _mid(row))
	var raw := float(b.get("raw", 0.0)) * float(ctx.k) * float(rule.get("hurt_dead", rule.get("hurt", 0.0)) if _is_dead(row) else rule.get("hurt", 0.0))
	if raw > 0.0:
		_hurt(row, slot, school, raw * (float(rule.get("on_wet", 1.0)) if is_wet(row) else 1.0), dir, _mid(row), SRC_TICK, 0.0, false, float(rule.get("pierce", 0.0)))
	if bool(rec.get("alive", false)):
		_lay(ctx, row, dir)
	elif school == "sanctity":
		_still(host, rec, slot)
	return true


## Whether the school's touch is anything to this body now.
func _takes(row: Dictionary, school: String) -> bool:
	if row.host is DungeonBestiary and (row.rec.ai as MonsterAI).damage_multiplier(_dtype(row.rec, school)) <= 0.0:
		return false
	if school == "sanctity":
		return _is_dead(row)
	return school != "rot" or float((row.rec as Dictionary).get("sf_bare", 0.0)) < float(status_rule("rotted").get("bare_max", 0.0)) - 0.001


func _hurt(row: Dictionary, slot: int, school: String, raw: float, dir: Vector3, at: Vector3, source: String, poise: float, breaks_guard: bool, pierce: float) -> Dictionary:
	var push := Vector3(dir.x, 0.0, dir.z)
	push = push.normalized() if push.length_squared() > 1e-6 else Vector3.FORWARD
	var stop := 0 if source == SRC_TICK else 45
	if row.host is DungeonBestiary:
		var rec: Dictionary = row.rec
		if source != SRC_TICK:
			rec.lurk = false                     # what clings to the ceiling lets go when it is hurt
		return (row.host as DungeonBestiary)._damage_occupant(rec, raw, _dtype(rec, school), slot, push, stop, source, poise, at)
	var a := _actor(slot)
	var iron := on_iron(school, String((row.rec as Dictionary).get("armor_type", "")))
	raw *= float(iron.get("mult", 1.0))
	pierce = maxf(pierce, float(iron.get("pierce", 0.0)))
	return (row.host as ValleyCombatEncounters)._apply_damage_to_target(row.rec, {
		"school": school, "raw_damage": raw, "armor_pierce": pierce, "poise_damage": poise, "guard_break": breaks_guard, "hit_stop_ms": stop,
		"hit_pos": at, "hit_dir": push, "is_headshot": false, "source": source, "archetype": "spell_staff", "attacker_slot": slot,
		"attacker_pos": a.global_position if a != null else at - push})


## What iron on a body does to a school (charge: it is a road for it, so no plate counts and it bites deeper): {mult,
## pierce}, or {} for a school iron means nothing to and for a body in anything else. The known bolts ask it as well
## (ValleyCombatEncounters.register_projectile_hit), and a foe's spell at a hero in iron (FoeCaster.strike).
const IRON := ["mail", "plate", "scale", "iron"]

static func on_iron(school: String, armour: String) -> Dictionary:
	var rule := school_rule(school)
	return {"mult": float(rule["iron"]), "pierce": float(rule.get("iron_pierce", 0.0))} if rule.has("iron") and armour in IRON else {}


## Whether a player wears iron on his trunk, by the matter-and-magic armour list, which follows what he has on.
static func wears_iron(lv: Node, slot: int) -> bool:
	var s: Variant = lv.get(&"session") if lv != null else null
	var m9: Variant = (s as Object).get(&"m9_world") if is_instance_valid(s) and s is Object else null
	var sim := (m9 as Object).get(&"armour") as M9ArmourMaterials if is_instance_valid(m9) and m9 is Object else null
	if sim == null or not sim.has_slot(slot):
		return false
	var trunk: Dictionary = (sim.get_slot_armour(slot).get("pieces", {}) as Dictionary).get("torso", {})
	return String(trunk.get("gear_id", "")).begins_with("gear.ferrous")


## The damage word of a school as this creature's own data knows it.
static func _dtype(rec: Dictionary, school: String) -> String:
	var words: Array = school_rule(school).get("dtype", [school])
	var m: Dictionary = (rec.ai as MonsterAI).species_data.get("matter", {})
	for w: Variant in words:
		if (m.get("weak", {}) as Dictionary).has(w) or (m.get("resist", {}) as Dictionary).has(w):
			return String(w)
	return String(words[words.size() - 1])


## What only this school does to a living (or walking) body.
func _lay(ctx: Dictionary, row: Dictionary, dir: Vector3) -> void:
	var school := String(ctx.school)
	var slot := int(ctx.slot)
	var id := String(row.id)
	var lasts := float(ctx.lasts)
	if row.host is DungeonBestiary and (row.rec.ai as MonsterAI).damage_multiplier(_dtype(row.rec, school)) <= 0.0:
		return                                   # it is made of the stuff
	match school:
		"heat":
			if bool((row.rec as Dictionary).get("in_water", false)):
				pass                             # nobody burns or dries in the river
			elif is_wet(row):
				_drop(id, "wet")                 # it dries him instead (in the rain he is wet again at once)
			else:
				_put(row, slot, "burning", lasts * (float(status_rule("burning").get("metal_lasts", 1.0)) if _in_metal(row) else 1.0))
		"cold":
			_drop(id, "burning")
			if is_wet(row) and float(_entry(row, slot).guard) <= 0.0:
				_drop(id, "wet")
				if bool(row.host.call(&"spell_stagger", id, float(status_rule("frozen").get("s", 0.0)) * lasts)) or String(row.side) == "post":
					_entry(row, slot).guard = float(status_rule("frozen").get("again_s", 0.0))
					_put(row, slot, "frozen", lasts)
			_put(row, slot, "chilled", lasts)
		"water":
			_drop(id, "burning")
			_put(row, slot, "wet", lasts * (float(status_rule("wet").get("soft_lasts", 1.0)) if _in_soft(row.rec) else 1.0))
			_shove(row, dir, float(school_rule(school).get("shove_m", 0.0)) * float(ctx.get("shove", 1.0)))
			_splash(ctx, row)
		"earth":
			_put(row, slot, "off_balance", lasts)
		"rot":
			var e := _put(row, slot, "rotted", 1.0)
			var st: Dictionary = (e.on as Dictionary).get("rotted", {})
			st["deep"] = minf(float(st.get("deep", 0.0)) + float(status_rule("rotted").get("bare", 0.0)), float(status_rule("rotted").get("bare_max", 0.0)))
			_write(e)
		"sanctity":
			if _is_dead(row):
				var aw := status_rule("awed")
				_put(row, slot, "awed", lasts)
				if row.host is DungeonBestiary:
					(row.host as DungeonBestiary).spell_stagger(id, float(aw.get("hold_s", 0.0)), false)
				_shove(row, dir, float(aw.get("shove_m", 0.0)))


## A jet breaks on the body it strikes: whoever stands close by is soaked too, unhurt (spec G110: a group, for Storm).
func _splash(ctx: Dictionary, row: Dictionary) -> void:
	var far := float(school_rule("water").get("splash_m", 0.0))
	if String(ctx.form) != "bolt" or far <= 0.0:
		return
	for r: Dictionary in _rows(row.pos, far):
		if String(r.id) != String(row.id) and (r.side in ["foe", "game", "post"]) and _clear(_skin(row, r), r):
			_drop(String(r.id), "burning")
			_put(r, int(ctx.slot), "wet", float(ctx.lasts) * (float(status_rule("wet").get("soft_lasts", 1.0)) if _in_soft(r.rec) else 1.0))


## A point at the edge of one body toward another: what goes from the one to the other does not start inside it.
static func _skin(row: Dictionary, to: Dictionary) -> Vector3:
	var mid := _mid(row)
	return mid + (Vector3(to.pos.x, mid.y, to.pos.z) - mid).normalized() * (float(row.r) + 0.15)


## A body too broad to be pushed about gives less ground.
static func _shove(row: Dictionary, dir: Vector3, far: float) -> void:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length_squared() > 1e-6:
		var step := d.normalized() * far * minf(1.0, 0.5 / maxf(0.1, float(row.r))) / 5.0
		for _i in 5:                             # by short steps, so he goes back as far as the wall behind him
			row.host.call(&"nudge_target", String(row.id), step)


## Charge goes on to the nearest other body, once, further from a wet one; never to a friend or a neutral, and to one of the town
## only from another of the town. Through a group a spell has soaked it runs from each to the next (spec G110): `chain_most` of
## them, nearest first. (In rain it is one leap.)
func _leap(ctx: Dictionary, row: Dictionary) -> void:
	var rule := school_rule(String(ctx.school))
	if not rule.has("leap_m") or bool(ctx.get("leapt", false)):
		return
	ctx["leapt"] = true
	var reach := float(rule.get("leap_wet_m" if is_wet(row) else "leap_m", 0.0))
	if has_status(String(row.id), "wet") and _chain(ctx, row, rule) > 0:
		return
	var mid := _mid(row)
	var best: Dictionary = {}
	var bd := INF
	var among := String(row.side) == "town"
	for r: Dictionary in _rows(row.pos, reach, among):
		if (ctx.hit as Dictionary).has(r.id) or not (r.side in ["foe", "game", "post"] or (among and String(r.side) == "town")):
			continue
		var d := _flat(r.pos, row.pos)
		var from := mid + (Vector3(r.pos.x, mid.y, r.pos.z) - mid).normalized() * (float(row.r) + 0.15)   # (from his skin, not from inside him)
		if d < bd and _clear(from, r):
			bd = d
			best = r
	if best.is_empty():
		return
	ctx.log["leapt"] = String(best.id)
	_show("charge", "bolt", mid, _mid(best))
	_hit(ctx, best, _mid(best) - mid, _mid(best), float(rule.get("leap_hurt", 0.0)))


## The charge through whoever a spell has soaked. How many it took.
func _chain(ctx: Dictionary, first: Dictionary, rule: Dictionary) -> int:
	var from := first
	var n := 0
	var among := String(first.side) == "town"
	while n < int(rule.get("chain_most", 0)):
		var best := {}
		var bd := INF
		for r: Dictionary in _rows(from.pos, float(rule.get("chain_m", 0.0)), among):
			if (ctx.hit as Dictionary).has(r.id) or not (r.side in ["foe", "game", "post"] or (among and String(r.side) == "town")) or not has_status(String(r.id), "wet"):
				continue
			var d := _flat(r.pos, from.pos)
			if d < bd and _clear(_skin(from, r), r):
				bd = d
				best = r
		if best.is_empty():
			break
		if n == 0:
			ctx.log["leapt"] = String(best.id)
		_show("charge", "bolt", _mid(from), _mid(best))
		_hit(ctx, best, _mid(best) - _mid(from), _mid(best), float(rule.get("leap_hurt", 0.0)))
		from = best
		n += 1
	return n


## Fallen bones that wait to rise, within `reach` of a sanctity or heat spell: they do not.
func _bones(ctx: Dictionary, at: Vector3, reach: float) -> void:
	var school := String(ctx.school)
	if not (school in ["sanctity", "heat"]):
		return
	for host: Object in _hosts(at):
		if not (host is DungeonBestiary):
			continue
		var b := host as DungeonBestiary
		for rec: Dictionary in b.occupants:
			if bool(rec.alive) or float(rec.rise_at) < 0.0:
				continue
			var p := b.cell_to_world(rec.cell)
			if _flat(p, at) > reach + float(rec.radius) or absf(p.y - at.y) > 2.0 or b.wall_between(b.world_to_cell(Vector3(at.x, p.y, at.z)), rec.cell):
				continue
			if school == "sanctity":
				_still(b, rec, int(ctx.slot))
			else:
				b._break_bones(rec, "burned", int(ctx.slot))
			ctx.log["bones"] = int(ctx.log.get("bones", 0)) + 1


func _still(host: Object, rec: Dictionary, slot: int) -> void:
	if host is DungeonBestiary and float(rec.rise_at) >= 0.0:
		(host as DungeonBestiary)._break_bones(rec, "stilled", slot, _word("stilled"))


## Sanctity mends the living: the caster at a touch; he and his own within `reach` of an aura or on a ward's ground.
func _mend(slot: int, form: String, at: Vector3, reach: float) -> void:
	var hp := float((school_rule("sanctity").get("mend", {}) as Dictionary).get(form, 0.0))
	var a := _actor(slot)
	if a != null and (at == Vector3.INF or _flat(a.global_position, at) <= reach):
		_mend_one(a, hp)
	var host := lv()
	var wb := host.get_node_or_null(^"ValleyWarBand") if host != null else null
	if at == Vector3.INF or not (wb is ValleyWarBand):
		return
	for bd: Dictionary in (wb as ValleyWarBand).bodies.values():
		var m: Variant = bd.get("actor", null)
		if int(bd.get("slot", -1)) == slot and is_instance_valid(m) and m is RigActor and _flat((m as RigActor).global_position, at) <= reach:
			_mend_one(m, hp)


## A burn of his own making (Overcast): the field tends it, and a save keeps it.
func ember(a: RigActor, s: float, hp_per_s: float) -> void:
	_embers.burn(a, s, hp_per_s)


static func _mend_one(a: RigActor, hp: float) -> void:
	if a.vitals != null and not a.is_down() and a.vitals.hp > 0.0:
		a.vitals.hp = minf(a.vitals.max_hp, a.vitals.hp + hp)


# ------------------------------------------------------------------ statuses

func statuses(id: String) -> Dictionary:
	for e: Dictionary in _st:
		if String(e.id) == id:
			var out := {}
			for s: String in (e.on as Dictionary):
				out[s] = float((e.on[s] as Dictionary).left)
			return out
	return {}


func has_status(id: String, status: String) -> bool:
	for e: Dictionary in _st:
		if String(e.id) == id:
			return (e.on as Dictionary).has(status)
	return false


func _entry(row: Dictionary, slot: int) -> Dictionary:
	for i in range(_st.size() - 1, -1, -1):
		var e: Dictionary = _st[i]
		if e.host == row.host and String(e.id) == String(row.id):
			if is_same(e.rec, row.rec):
				return e
			_st.remove_at(i)                     # another body of the same name: what lay on the one before is no matter of this one
	while _st.size() >= maxi(1, int(rules().get("max_bodies", 0))):
		_clear_fields((_st.pop_front() as Dictionary).rec)
	var n := {"host": row.host, "id": String(row.id), "rec": row.rec, "slot": slot, "on": {}, "guard": 0.0, "calm": 0.0}
	_st.append(n)
	return n


func _put(row: Dictionary, slot: int, status: String, lasts: float) -> Dictionary:
	var e := _entry(row, slot)
	var had: Dictionary = (e.on as Dictionary).get(status, {})
	var fresh := had.is_empty()
	had["left"] = float(status_rule(status).get("s", 0.0)) * lasts
	if fresh:
		had["wait"] = float(status_rule(status).get("every_s", 0.0))
	(e.on as Dictionary)[status] = had
	e["slot"] = slot
	_write(e)
	if fresh:
		_tell(row, status)
	return e


func _drop(id: String, status: String) -> void:
	for e: Dictionary in _st:
		if String(e.id) == id and (e.on as Dictionary).erase(status):
			_write(e)


## What the statuses mean to the fight, on the host's own record: sf_pace (how fast it goes), sf_bare (armour gone),
## sf_taken (hide gone, for a body without armour), sf_deal (its arm). Each host reads them where it uses the number.
func _write(e: Dictionary) -> void:
	var rec: Dictionary = e.rec
	_clear_fields(rec)
	var on: Dictionary = e.on
	var pace := 1.0
	for s: String in ["chilled", "awed"]:
		if on.has(s):
			pace = minf(pace, float(status_rule(s).get("pace", 1.0)))
	if on.has("wet") and _in_soft(rec):
		pace = minf(pace, float(status_rule("wet").get("soft_pace", 1.0)))
	if not on.is_empty():
		rec["sf_on"] = on                      # (the same dictionary, so whoever saves the body reads it as it stands: pack)
		rec["sf_by"] = int(e.slot)
	if pace < 1.0:
		rec["sf_pace"] = maxf(0.05, pace)
	if on.has("rotted"):
		var r := status_rule("rotted")
		rec["sf_bare"] = float((on["rotted"] as Dictionary).get("deep", 0.0))
		rec["sf_taken"] = float(r.get("taken", 1.0))
		rec["sf_deal"] = float(r.get("deal", 1.0))


static func _clear_fields(rec: Dictionary) -> void:
	for k: String in ["sf_pace", "sf_bare", "sf_taken", "sf_deal", "sf_on", "sf_by"]:
		rec.erase(k)


func _tick_bodies(dt: float) -> void:
	for i in range(_st.size() - 1, -1, -1):
		var e: Dictionary = _st[i]
		var rec: Dictionary = e.rec
		if not is_instance_valid(e.host) or not bool(rec.get("alive", false)) or not bool(rec.get("present", true)) or _gone(rec):
			_clear_fields(rec)
			_st.remove_at(i)
			continue
		e.guard = maxf(0.0, float(e.guard) - dt)
		e.calm = 0.0 if _fighting(e) else float(e.calm) + dt
		var on: Dictionary = e.on
		var gone := false
		for s: String in on.keys():
			var st: Dictionary = on[s]
			st["left"] = float(st.left) - dt
			if float(st.left) <= 0.0 or (s == "rotted" and float(e.calm) > float(status_rule(s).get("calm_s", 0.0))):
				on.erase(s)
				gone = true
				continue
			if s == "burning":
				st["wait"] = float(st.wait) - dt
				if float(st.wait) <= 0.0:
					st["wait"] = float(st.wait) + float(status_rule(s).get("every_s", 0.0))
					_burn(e)
					if not bool(rec.get("alive", false)):
						break
			elif s == "off_balance":
				var mx := float(rec.get("max_poise", 0.0))
				if mx > 0.0:
					rec["poise"] = minf(float(rec.get("poise", mx)), mx * float(status_rule(s).get("poise_left", 1.0)))
		if gone:
			_write(e)
		if on.is_empty() and float(e.guard) <= 0.0:
			_st.remove_at(i)


## Its body was taken off the field while something still lay on it.
static func _gone(rec: Dictionary) -> bool:
	return typeof(rec.get("actor")) == TYPE_OBJECT and not is_instance_valid(rec["actor"])      # (a post has no `actor`)


static func _fighting(e: Dictionary) -> bool:
	var rec: Dictionary = e.rec
	if e.host is DungeonBestiary:
		return bool(rec.awake)
	return bool(rec.get("aggro", false)) or bool(rec.get("spar_active", false)) or String(rec.get("kind", "")) == "dummy"


func _burn(e: Dictionary) -> void:
	var row := _row(e.host, e.rec)
	var r := status_rule("burning")
	if row.is_empty() or float(r.get("raw", 0.0)) <= 0.0:
		return
	_show("heat", "touch", _mid(row), _mid(row), false)      # (flame and smoke: the ring is the spell's, at its own moment)
	_hurt(row, int(e.slot), "heat", float(r.get("raw", 0.0)), Vector3.FORWARD, _mid(row), SRC_TICK, 0.0, false, float(r.get("pierce", 0.0)))


# ------------------------------------------------------------------ a save and a load

## What spells have left on one body, for the save of whoever owns it (whole numbers; {} for nothing): {by, guard, on:
## {status: [ms left, ms to its next beat, thousandths of armour gone]}}. A body whose save was not taken up yet gives it back.
static func pack(rec: Dictionary) -> Dictionary:
	if rec.has("sf_saved"):
		return (rec["sf_saved"] as Dictionary).duplicate(true)
	var on: Dictionary = rec.get("sf_on", {})
	if on.is_empty() or not bool(rec.get("alive", true)):
		return {}
	var out := {}
	for s: String in on:
		var st: Dictionary = on[s]
		out[s] = [maxi(1, roundi(float(st.left) * 1000.0)), roundi(float(st.get("wait", 0.0)) * 1000.0), roundi(float(st.get("deep", 0.0)) * 1000.0)]
	return {"by": int(rec.get("sf_by", 0)), "on": out}


## Lays a saved body's statuses on it again, for as long as they had left. `rec`: its record in `host`, set down already.
func adopt(host: Object, rec: Dictionary, saved: Dictionary) -> void:
	_journey()
	var row := _row(host, rec)
	if row.is_empty() or not (saved.get("on") is Dictionary):
		return
	var e := {}
	for s: Variant in saved.on:
		var v: Variant = saved.on[s]
		var r := status_rule(String(s))
		if r.is_empty() or not (v is Array) or (v as Array).size() < 3 or float(v[0]) <= 0.0:
			continue
		if e.is_empty():
			e = _entry(row, int(saved.get("by", 0)))
		var st := {"left": float(v[0]) / 1000.0, "wait": clampf(float(v[1]) / 1000.0, 0.0, float(r.get("every_s", 0.0)))}
		if String(s) == "rotted":
			st["deep"] = clampf(float(v[2]) / 1000.0, 0.0, float(r.get("bare_max", 0.0)))
		(e.on as Dictionary)[String(s)] = st
		if String(s) == "frozen":                # held as fast as he was, and not to be frozen again sooner
			host.call(&"spell_stagger", String(row.id), float(st.left))
			e.guard = float(r.get("again_s", 0.0))
	if not e.is_empty():
		_write(e)


## What spells have to do with the player of `slot` now, for SpellCraft's save: his Will and how long none comes back,
## the mantle about him, a burn, a chill's limp. {} when there is nothing to say (Will whole, nothing on him).
func pack_slot(slot: int) -> Dictionary:
	if _mark != _journey_mark() or _due.has(slot):
		return (_due.get(slot, {}) as Dictionary).duplicate(true)
	var out := {}
	var a := _actor(slot)
	if a == null:
		return out
	var sp := _caster()
	if sp != null and sp.will.has(a.actor_id):
		var w := sp.will_of(a.actor_id)
		if float(w.cur) < float(w.max) - 0.01:
			out["will_m"] = roundi(float(w.cur) * 1000.0)
		var hush := sp.hush_left(a.actor_id)
		if hush > 0.0:
			out["hush_ms"] = roundi(hush * 1000.0)
	if _auras.has(slot):
		var au: Dictionary = _auras[slot]
		var rc: Dictionary = au.recipe
		out["mantle"] = {"school": String(rc.get("substance", "")), "mods": (rc.get("modifiers", []) as Array).duplicate(), "left_ms": maxi(1, roundi(float(au.left) * 1000.0)),
			"k_m": roundi(float(rc.get("intensity_mult", 1.0)) * 1000.0), "lasts_m": roundi(float(rc.get("lifetime_mult", 1.0)) * 1000.0)}
	var b: Dictionary = a.get_meta(FoeCaster.BURN_META, {})
	if float(b.get("s", 0.0)) > 0.0:
		out["burn"] = [maxi(1, roundi(float(b.s) * 1000.0)), roundi(float(b.hp_per_s) * 1000.0)]
	if a.vitals != null and a.vitals.limp > 0.0:
		out["limp_ms"] = maxi(1, roundi(a.vitals.limp * 1000.0))
	return out


func _take_slot(slot: int, d: Dictionary) -> void:
	var a := _actor(slot)
	if d.has("will_m") or d.has("hush_ms"):
		if _caster() == null and lv().has_method(&"_valley_spells"):
			lv().call(&"_valley_spells")
		var sp := _caster()
		if sp != null:
			var w := sp.will_of(a.actor_id)
			if d.has("will_m"):
				w["cur"] = clampf(float(d["will_m"]) / 1000.0, -float(w.max), float(w.max))
			if float(d.get("hush_ms", 0.0)) > 0.0:
				sp.hush_will(a.actor_id, float(d["hush_ms"]) / 1000.0)
	var m: Variant = d.get("mantle")
	if m is Dictionary and not school_rule(String((m as Dictionary).get("school", ""))).is_empty():
		var rc := {"substance": String(m.school), "form": "aura", "modifiers": m.get("mods", []), "intensity_mult": float(m.get("k_m", 1000)) / 1000.0,
			"lifetime_mult": float(m.get("lasts_m", 1000)) / 1000.0}
		_auras[slot] = {"ctx": _ctx(slot, rc), "recipe": rc, "left": float(m.get("left_ms", 0)) / 1000.0, "wait": 0.0}
		_show(String(m.school), "aura", a.global_position, a.global_position)
	var b: Variant = d.get("burn")
	if b is Array and (b as Array).size() == 2:
		_embers.burn(a, float(b[0]) / 1000.0, float(b[1]) / 1000.0)
	if a.vitals != null:
		a.vitals.limp = maxf(a.vitals.limp, float(d.get("limp_ms", 0)) / 1000.0)


func _journey_mark() -> int:
	var host := lv()
	var s: Variant = host.get(&"session") if host != null else null
	var gs: Variant = (s as Object).get(&"game_session") if is_instance_valid(s) and s is Object else null
	var ps: Variant = (gs as Object).get(&"slots") if is_instance_valid(gs) and gs is Object else null
	return (ps as Object).get_instance_id() if is_instance_valid(ps) and ps is Object else 0


## Another journey was loaded into this valley: nothing the last one's spells did belongs to it (its bodies' names are
## the same, so a status left here would sit on a stranger). Then what the save says of the players and the barrow.
func _journey() -> void:
	var m := _journey_mark()
	if m == 0:
		return
	if m != _mark:
		_mark = m
		for e: Dictionary in _st:
			_clear_fields(e.rec)
		_st.clear()
		_flights.clear()
		_town_due.clear()
		_auras.clear()
		_ward_again.clear()
		_embers._touches.clear()
		_barrow = 0
		_look_t = 0.0
		_due = {}
		_cast_due.clear()
		if bridge() != null:
			ice.restore(bridge().world_ice)
		var c := SpellCraft.of(lv().get(&"session") as Object)
		if c != null:
			c.live = weakref(self)
			_due = c.take_now()
	for slot: int in _due.keys():
		if _actor(slot) != null:
			var d: Dictionary = _due[slot]
			_due.erase(slot)
			_take_slot(slot, d)
	var w: Variant = lv().get(&"world")
	var b: Variant = (w as Object).get(&"dungeon_bestiary") if is_instance_valid(w) and w is Object else null
	if is_instance_valid(b) and b is DungeonBestiary and (b as Object).get_instance_id() != _barrow:
		_barrow = (b as Object).get_instance_id()
		for rec: Dictionary in (b as DungeonBestiary).occupants:
			if rec.has("sf_saved"):
				var saved: Dictionary = rec["sf_saved"]
				rec.erase("sf_saved")
				adopt(b, rec, saved)


# ------------------------------------------------------------------ the frame

func _below() -> bool:
	return lv() != null and bool(lv().get(&"_in_dungeon"))


## The player is held under the loading card (a load, an arrival: the ground before him is still to come): no burn, mantle, hush, rune
## or ice runs down while he can do nothing about it, and no Will comes back. There is one clock for all of it: it stands only while
## every player here is held, so that nobody's burn waits for another's loading card.
func _under_card() -> bool:
	var w: Variant = lv().get(&"world") if lv() != null else null
	if not is_instance_valid(w) or not w is Object or not (w as Object).has_method(&"is_held"):
		return false
	var held := false
	for slot: int in _seats():
		var a := _actor(slot)
		if a != null:
			if not bool((w as Object).call(&"is_held", a)):
				return false
			held = true
	return held


func tick(dt: float) -> void:
	_journey()
	var waits := _under_card()
	if _caster() != null:
		_caster().will_waits = waits
	if waits:                                  # what a load brought back is on them; its time begins when his does
		return
	var br := bridge()
	if br != null and _was_below and not _below():
		br.drop_under()
	_was_below = _below()
	var stands := br != null and br.step_world(dt)
	if not ice.is_empty():
		ice.tick(dt)
	if not _cast_due.is_empty():
		_land(dt)
	if not stands and not _walls.is_empty():
		_sync_walls([])
		_stood = []
		_runes_out = []
	if not _embers._touches.is_empty():
		_embers.tick_touches(dt)
	if not _town_due.is_empty():
		_town_step()
	if not stands and _st.is_empty() and _flights.is_empty() and _auras.is_empty():
		return
	if dt <= 0.0 or lv() == null:
		return
	if stands:
		_tick_ground(br, dt)
	if not _flights.is_empty():
		_fly(dt)
	if not _auras.is_empty():
		_tick_auras(dt)
	if not _st.is_empty():
		_tick_bodies(dt)


func _tick_auras(dt: float) -> void:
	for slot: int in _auras.keys():
		var au: Dictionary = _auras[slot]
		var a := _actor(slot)
		au["left"] = float(au.left) - dt
		if float(au.left) <= 0.0 or a == null or a.is_down():
			_auras.erase(slot)
			continue
		if String((au.ctx as Dictionary).school) in ["cold", "heat"]:
			au["ice_t"] = float(au.get("ice_t", 0.0)) - dt
			if float(au.ice_t) <= 0.0:                # he walks on it: the water is asked oftener than the bodies
				au["ice_t"] = float((RiverIce.rules().get("shapes", {}) as Dictionary).get("aura", {}).get("every_s", 0.25))
				_water_about(au.ctx, a.global_position, "aura:%d" % slot)
		au["wait"] = float(au.wait) - dt
		if float(au.wait) > 0.0:
			continue
		au["wait"] = float(shape("aura").get("pulse_s", 0.0))
		var ctx: Dictionary = au.ctx
		var reach := float(shape("aura").get("reach_m", 0.0)) * float(ctx.width)
		_burst(ctx, a.global_position, a.global_position + Vector3(0.0, 1.1, 0.0), reach)
		if String(ctx.school) == "sanctity":
			_mend(slot, "aura", a.global_position, maxf(reach, float((school_rule("sanctity").get("mend", {}) as Dictionary).get("aura_m", 0.0))))


## Every body within `reach` of a place on the ground, each once.
func _burst(ctx: Dictionary, at: Vector3, eye: Vector3, reach: float) -> void:
	ctx["hit"] = {}
	ctx["leapt"] = false
	for row: Dictionary in _rows(at, reach, true):
		if (ctx.hit as Dictionary).has(row.id) or not _in_area(row, {}):
			continue
		if _flat(row.pos, at) > float(row.r) + 0.9 and not _clear(eye, row):   # (whoever stands on it is struck, on a steep bank too)
			continue
		_hit(ctx, row, (row.pos as Vector3) - at, _mid(row), 1.0)
	_bones(ctx, at, reach)


# ------------------------------------------------------------------ runes and wards

func _site_xf(site_id: String) -> Variant:
	if site_id == ValleyM9SpellBridge.WORLD_SITE:
		return Transform3D.IDENTITY
	var sp := _caster()
	if sp != null:
		for s: ValleyMatterSite in sp.sites:
			if s.site_id == site_id:
				return s.xf
	return null


## What stands now, in world metres: {id, site_id, substance, pos, dir}.
func _standing(br: ValleyM9SpellBridge, kind: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rec: Dictionary in br.standing(kind):
		var xf: Variant = _site_xf(String(rec.site_id))
		if xf == null:
			continue
		rec["pos"] = (xf as Transform3D) * (rec.pos as Vector3)
		var d := (xf as Transform3D).basis * (rec.get("dir", Vector3.BACK) as Vector3)
		d.y = 0.0
		rec["dir"] = d.normalized() if d.length_squared() > 1e-6 else Vector3.BACK
		out.append(rec)
	return out


func _tick_ground(br: ValleyM9SpellBridge, dt: float) -> void:
	_look_t -= dt
	var look := _look_t <= 0.0
	if look:
		_look_t = LOOK_S
		_stood = _standing(br, "ward")
		_runes_out = _standing(br, "rune")
		_sync_walls(_stood)
		if (not _stood.is_empty() or not _runes_out.is_empty()) and _caster() == null and lv().has_method(&"_valley_spells"):
			lv().call(&"_valley_spells")         # a loaded game with a rune down: the view needs its caster
		if not _stood.is_empty():
			_bind_judge()
		for k: String in _ward_again.keys():
			_ward_again[k] = float(_ward_again[k]) - LOOK_S
			if float(_ward_again[k]) <= 0.0:
				_ward_again.erase(k)
		for r: Dictionary in _runes_out:
			_look_at_rune(br, r)
	if _stood.is_empty():
		return
	_mend_t -= dt
	var mend := _mend_t <= 0.0
	if mend:
		_mend_t = 1.0
	for w: Dictionary in _stood:
		_hold(br, w)
		if mend and String(w.substance) == "sanctity":
			_mend(int(br.get_ward(int(w.id)).get("caster_slot", 0)), "ward", w.pos, float(shape("ward").get("width_m", 0.0)))


## The first hostile foot on a rune sets it off: never its caster's, a friend's, a townsman's or a deer's.
func _look_at_rune(br: ValleyM9SpellBridge, r: Dictionary) -> void:
	var rec := br.get_rune(int(r.id))
	var foot := false
	for row: Dictionary in _rows(r.pos, float(rec.get("trigger_radius_m", 0.0))):
		if String(row.side) == "foe" and absf((row.pos as Vector3).y - (r.pos as Vector3).y) <= 1.6:
			foot = true
			break
	if not foot or br.spring_rune(int(r.id)).is_empty():
		return
	if _town() != null:
		_town().rune_sprung(int(r.id))
	var recipe: Dictionary = rec.get("recipe", {})
	var ctx := _ctx(int(rec.get("caster_slot", 0)), recipe)
	last = {"slot": int(ctx.slot), "school": String(ctx.school), "form": "rune", "hits": [], "bones": 0, "leapt": "", "rune": int(r.id)}
	ctx["log"] = last
	if String(ctx.school) == "heat":
		ice.thaw(RiverIce.disc(r.pos, _melt_m("rune")))
	_burst(ctx, r.pos, (r.pos as Vector3) + Vector3(0.0, 1.1, 0.0), float(shape("rune").get("reach_m", 0.0)) * float(ctx.width))


static func _solid(school: String) -> bool:
	return school in ((rules().get("turns", {}) as Dictionary).get("solid", []) as Array)


## A ward and the feet that come to it: stone and ice let none through, sanctity none of the dead, the rest burn, soak or
## shake whoever crosses them.
func _hold(br: ValleyM9SpellBridge, w: Dictionary) -> void:
	var s := shape("ward")
	var half := float(s.get("width_m", 0.0))
	var n: Vector3 = w.dir
	var side := Vector3(-n.z, 0.0, n.x)
	var school := String(w.substance)
	for row: Dictionary in _rows(w.pos, half + 0.5):
		if String(row.side) in ["friend", "post"]:
			continue
		var d := Vector3((row.pos as Vector3).x - (w.pos as Vector3).x, 0.0, (row.pos as Vector3).z - (w.pos as Vector3).z)
		if school == "sanctity":
			var gap := half + float(row.r) - d.length()
			if _is_dead(row) and gap > 0.0:
				row.host.call(&"nudge_target", String(row.id), (d.normalized() if d.length() > 0.01 else -n) * gap)
				var again := "%d:%s" % [int(w.id), String(row.id)]
				if not _ward_again.has(again):            # spec P44: he is seen to recoil, and his bar says so
					_ward_again[again] = float(s.get("again_s", 0.0))
					_put(row, int(br.get_ward(int(w.id)).get("caster_slot", 0)), "awed", 1.0)
			continue
		var off := d.dot(n)
		var thick := float(s.get("thick_m", 0.0)) + float(row.r)
		if absf(off) >= thick or absf(d.dot(side)) >= half + float(row.r) * 0.5:
			continue
		if _solid(school):
			row.host.call(&"nudge_target", String(row.id), n * ((1.0 if off >= 0.0 else -1.0) * (thick - absf(off))))
			continue
		var key := "%d:%s" % [int(w.id), String(row.id)]
		if String(row.side) == "foe" and not _ward_again.has(key):
			_ward_again[key] = float(s.get("again_s", 0.0))
			var ctx := _ctx(int(br.get_ward(int(w.id)).get("caster_slot", 0)), {"substance": school, "form": "ward"})
			_hit(ctx, row, d if d.length() > 0.05 else -n, _mid(row), 1.0)


## Earth and ice are real while they stand: a wall no arrow, bolt or hero's foot goes through.
func _sync_walls(wards: Array) -> void:
	var want := {}
	for w: Dictionary in wards:
		if not _solid(String(w.substance)):
			continue
		var id := int(w.id)
		want[id] = true
		var had: Variant = _walls.get(id, null)
		if is_instance_valid(had) and had is StaticBody3D and (had as StaticBody3D).get_meta(&"at") == w.pos:
			continue
		if is_instance_valid(had) and had is Node:
			(had as Node).queue_free()
		var s := shape("ward")
		var body := StaticBody3D.new()
		body.name = "SpellWall_%d" % id
		body.set_meta(&"at", w.pos)
		body.collision_layer = WALL_MASK
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var high := float(s.get("high_m", 0.0))
		box.size = Vector3(float(s.get("width_m", 0.0)) * 2.0, high, float(s.get("thick_m", 0.0)) * 2.0)
		cs.shape = box
		cs.position = Vector3(0.0, high * 0.5, 0.0)
		body.add_child(cs)
		body.position = w.pos
		body.rotation.y = atan2((w.dir as Vector3).x, (w.dir as Vector3).z)
		lv().add_child(body)
		_walls[id] = body
	for id: int in _walls.keys():
		if not want.has(id):
			if is_instance_valid(_walls[id]):
				(_walls[id] as Node).queue_free()
			_walls.erase(id)


# ------------------------------------------------------------------ what a ward turns

## Every player's body asks the wards about a blow, whichever seat is the local one.
## The seat whose body this is, -1 for nobody's.
func _slot_of(target: RigActor) -> int:
	for s: int in _seats():
		if target != null and _actor(s) == target:
			return s
	return -1


func _seats() -> Array:
	var host := lv()
	if host == null:
		return []
	var slots: Array = [int(host.get(&"local_slot")) if host.get(&"local_slot") != null else 0]
	var ses: Variant = host.get(&"session")
	var gs: Variant = (ses as Object).get(&"game_session") if is_instance_valid(ses) and ses is Object else null
	if gs is GameSession:
		slots.append_array((gs as GameSession).slots.players().map(func(r: Dictionary) -> int: return int(r.get("slot", 0))))
	return slots


func _bind_judge() -> void:
	for s: int in _seats():
		var a := _actor(s)
		if a != null and not a.ward_judge.is_valid():
			a.ward_judge = _judge


## RigActor.ward_judge: a blow or an arrow on its way to a player's body.
func _judge(info: Dictionary) -> float:
	var target := info.get("target") as RigActor
	var dmg := float(info.get("damage", 0.0))
	if target == null or dmg <= 0.0:
		return dmg
	return float(ward_turns(target.global_position, String(info.get("dtype", "cut")), dmg, info.get("from", Vector3.INF)).final)


## What is left of `damage` of `school` (or a blow's damage word) that would hurt a body at `point`: {final, turned, ward}.
## `from`, where it comes from: only a ward it has to cross turns it. Without it any ward within cover_m of the point does.
func ward_turns(point: Vector3, school: String, damage: float, from := Vector3.INF) -> Dictionary:
	var out := {"final": damage, "turned": false, "ward": 0}
	var br := bridge()
	if br == null or damage <= 0.0 or not point.is_finite():
		return out
	var turns: Dictionary = rules().get("turns", {})
	var best := 0.0
	for w: Dictionary in _standing(br, "ward"):
		if not _covers(w, point, from):
			continue
		var f := float(turns.get("else", 0.0))
		if _solid(String(w.substance)):
			f = float(turns.get("whole", 0.0))
		elif school in (br.get_ward(int(w.id)).get("counters", []) as Array):
			f = float(turns.get("counter", 0.0))
		if f > best:
			best = f
			out.ward = int(w.id)
	if best <= 0.0:
		return out
	out.final = maxf(0.0, damage * (1.0 - best))
	out.turned = true
	br.wear_ward(int(out.ward), damage * best)
	var sp := _caster()
	if sp != null:
		sp.ward_turned.emit(int(out.ward), point + Vector3(0.0, 1.1, 0.0), {"warded": true, "ward_id": out.ward, "final_damage": out.final})
	return out


static func _covers(w: Dictionary, point: Vector3, from: Vector3) -> bool:
	var s := shape("ward")
	if absf(point.y - (w.pos as Vector3).y) > float(s.get("high_m", 0.0)) + 0.6:
		return false
	var d := Vector2(point.x - (w.pos as Vector3).x, point.z - (w.pos as Vector3).z)
	if not from.is_finite():
		return d.length() <= float(s.get("cover_m", 0.0))
	var half := float(s.get("width_m", 0.0))
	var f := Vector2(from.x - (w.pos as Vector3).x, from.z - (w.pos as Vector3).z)
	if String(w.substance) == "sanctity":        # a ring of hallowed ground: what comes from outside it
		return d.length() <= half and f.length() > half
	var n := Vector2((w.dir as Vector3).x, (w.dir as Vector3).z)
	var a := f.dot(n)
	var b := d.dot(n)
	if a * b >= 0.0:
		return false
	var x := f.lerp(d, a / (a - b))
	return absf(x.dot(Vector2(-n.y, n.x))) <= half


# ------------------------------------------------------------------ seen and said

## Drawn on a body, in the air: nothing of it lies on the ground (each tick of a burn left a scorch hanging at his chest for 14 seconds).
func _show(school: String, form: String, from: Vector3, to: Vector3, ring := true) -> void:
	var host := lv()
	if host != null and host.has_method(&"spell_form_vfx"):
		(host.call(&"spell_form_vfx") as SpellFormVfx).play(school, form, from, to, {"quiet": true, "speed": 60.0, "scale": 0.7, "marks": false, "ring": ring})


static func _word(id: String, section := "") -> String:
	var d: Variant = DataPacks.theme_json("magic/walked.json")
	var v: Variant = (d as Dictionary).get(section if section != "" else id, "") if d is Dictionary else ""
	return String((v as Dictionary).get(id, "")) if v is Dictionary else String(v)


## The status by name on the target's bar, as it takes hold.
func _tell(row: Dictionary, status: String) -> void:
	var host := lv()
	var hud: Variant = host.get(&"hud") if host != null else null
	if not is_instance_valid(hud) or not (hud is Object) or not (hud as Object).has_method(&"show_combat_target"):
		return
	var hp := 1.0
	if row.host is DungeonBestiary:
		var ai := row.rec.ai as MonsterAI
		hp = ai.hp / maxf(1.0, ai.max_hp)
	else:
		hp = float(row.rec.get("hp", 1.0)) / maxf(1.0, float(row.rec.get("max_hp", 1.0)))
	(hud as Object).call(&"show_combat_target", String(row.name), hp, _word(status, "statuses"), 2.4)
