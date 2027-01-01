class_name PlaceMoment
extends RefCounted
## One moment at one place (docs/cloud/y/MOMENTS.md): what is done there in the world, at the thing itself, with the key, his feet and the
## clock. A kind is one script, res://world/wild/moments/kinds/<kind>.gd (extends this), and one file of words and numbers,
## data/surfacing/moments/<kind>.json. PlaceMoments makes one when somebody comes near a standing body of that kind, and lets it go after.
##
## A kind writes these (all optional):
##   ready()          it was just made, or a load brought another state: set down what is there (`thing`, `folk`, `lamp`)
##   spots()          [{key, at: Vector3, text, reach?}]: where the key does something now, and the words beside it
##   use(key)         the key was pressed at that spot
##   near(dt, me)     every frame while he is within LIVE_M of its middle: `me` his feet
##   chose(id)        he took a row of a card this moment opened with `ask`
## Its file may say how far off it lives (`live_m`, default 95) and what the place's own body is to know (`shows`: ends, or numbers that are
## not 0): the body then has "mo_<name>" among what was done there (PoiBody.did), and grows again.
## It keeps what is so in whole numbers (`num`, `put`): they lie in the place's shared state, go into the save and come back.
## `ready` runs again when the ground under the body has come (another `floor_y`), after an end and after a load: whatever it has worked out before must go then.
## It never waits on a timer that a load would lose: what is half done after a load begins again from the last thing kept.

const S := PoiCanvas.S
const PRE := "mo_"                       # its numbers in the place's state
const END := "end"                       # ... how it ended: 1 and up, in the order of the file's `ends`; 0 not yet

var pm: PlaceMoments = null
var lv: Node = null
var id := ""
var kind := ""
var doc: Dictionary = {}                 # its file
var told := 0                            # which of its tales this place tells (PlaceMoments.tale_for)
var tale := 0                            # ... and which of the three that is played as: what stands there and what is done goes by it
var node: Node3D = null                  # all it set down
var folks: StandIns = null
var mid := Vector2.ZERO                  # the body's middle, its turn and its floor, in the world
var yaw := 0.0
var floor_y := 0.0
var half := Vector2.ONE
var time := 0.0                          # seconds since it was made or loaded
var _things: Dictionary = {}             # name -> Node3D
var _made: Dictionary = {}               # name -> what it was made from
var _herds: Dictionary = {}              # name -> {rows, seen, crowd (null while nobody can see it), species}
var _many: Dictionary = {}               # name -> Array[Transform3D]


func ready() -> void:
	pass


func spots() -> Array:
	return []


func use(_key: String) -> void:
	pass


func near(_dt: float, _me: Vector3) -> void:
	pass


func chose(_choice: String) -> void:
	pass


## A fire of its own that burns now: what hunts by night holds off from whoever stands at it, as from any fire (HungryNight). INF: none.
func fire() -> Vector3:
	return Vector3.INF


## While it says so the wood's pack starts on nobody, as beside a great story's meeting (ValleyPlaces._calm_pack): it answers a blow all the same.
func peace() -> bool:
	return false


# ------------------------------------------------------------------ what is kept

func state() -> Dictionary:
	return pm.pl.store(lv).place(id)


func num(key: String, dflt := 0) -> int:
	return int(state().get(PRE + key, dflt))


func put(key: String, v: int) -> void:
	state()[PRE + key] = v


func ended() -> int:
	return num(END)


# ------------------------------------------------------------------ where things are

## A point of the body (metres from its middle, +z its front) in the world, on what one can stand on there.
func at(x: float, z: float) -> Vector3:
	var q := mid + PoiBody.turn(Vector2(x, z), yaw)
	return foot(Vector3(q.x, floor_y, q.y))


## The same height over the floor, whatever lies there.
func over(x: float, y: float, z: float) -> Vector3:
	var q := mid + PoiBody.turn(Vector2(x, z), yaw)
	return Vector3(q.x, floor_y + y, q.y)


## A point of the world in the body's own metres (x, z).
func local(p: Vector3) -> Vector2:
	return PoiBody.turn(Vector2(p.x, p.z) - mid, -yaw)


## The first thing under a point that bears a man: the body's own floor or stones, else the land.
func foot(p: Vector3) -> Vector3:
	var land := PlaceMoments.ground(lv, p)
	var a := lv.get(&"player_actor") as Node3D
	if a == null or not a.is_inside_tree():
		return Vector3(p.x, land, p.z)
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, maxf(p.y, land) + 2.4, p.z), Vector3(p.x, minf(p.y, land) - 2.0, p.z), 1)
	if a is CollisionObject3D:
		q.exclude = [(a as CollisionObject3D).get_rid()]
	var hit := a.get_world_3d().direct_space_state.intersect_ray(q)
	return Vector3(p.x, maxf(float((hit["position"] as Vector3).y), land) if not hit.is_empty() else land, p.z)


## A spot out in the land before the place that he can go to from `from`: over dry, even ground with nothing in the way, at the first of the
## distances `ms` that has one (else the least bad of them all). Asked once and kept: a moment asks it in `ready`, when its ground has come.
func way_out(from: Vector3, ms: Array, turns: Array = [0.35, -0.35, 0.75, -0.75, 1.15, -1.15, 0.0]) -> Vector3:
	var best := from
	var least := INF
	for m: Variant in ms:
		for a: float in turns:
			var v := PoiBody.turn(Vector2(sin(a), cos(a)), yaw)
			var bad := way_cost(from, Vector3(v.x, 0.0, v.y), float(m))
			if bad < least:
				least = bad
				best = from + Vector3(v.x, 0.0, v.y) * float(m)
		if least < 1.0:
			break
	return Vector3(best.x, PlaceMoments.ground(lv, best), best.z)


## How hard it is to go `far` metres that way: water counts most, then walls, then steps in the ground. 0 is an open meadow.
func way_cost(from: Vector3, way: Vector3, far: float) -> float:
	var w: Variant = lv.get(&"world")
	var reg: Variant = (w as Object).get(&"region") if w is Object else null
	var pager := reg as Object if reg is Object and is_instance_valid(reg) and (reg as Object).has_method(&"water_y") else null
	var out := 0.0
	var was := from.y
	var d := 2.0
	while d <= far + 3.0:
		var q := from + way * d
		var y := PlaceMoments.ground(lv, q)
		out += maxf(absf(y - was) - 0.9, 0.0) * 2.0
		if pager != null and float(pager.call(&"water_y", q.x, q.z)) > -1000.0:
			out += 4.0
		was = y
		d += 2.0
	var a := lv.get(&"player_actor") as Node3D
	if a != null and a.is_inside_tree():
		for side: float in [-0.7, 0.7]:
			var off := way.cross(Vector3.UP) * side + Vector3(0.0, 1.0, 0.0)
			var to := from + way * (far + 1.0)
			to.y = PlaceMoments.ground(lv, to)
			var ray := PhysicsRayQueryParameters3D.create(from + off, to + off, 1)
			if a is CollisionObject3D:
				ray.exclude = [(a as CollisionObject3D).get_rid()]
			if not a.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				out += 1.5
		out += 1.2 * float(_low_fences(a, from, way, far))
	return out


## Knee-high things across that way (a field's fence, a low wall): one jumps them, if one thinks of it. Looked for along the ground.
func _low_fences(a: Node3D, from: Vector3, way: Vector3, far: float) -> int:
	var n := 0
	var was := Vector3(from.x, PlaceMoments.ground(lv, from), from.z)
	var d := 3.0
	while d <= far + 1.0:
		var q := from + way * d
		q.y = PlaceMoments.ground(lv, q)
		var up := Vector3(0.0, 0.4, 0.0)
		var ray := PhysicsRayQueryParameters3D.create(was + up, q + up, 1)
		if a is CollisionObject3D:
			ray.exclude = [(a as CollisionObject3D).get_rid()]
		var hit := a.get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and absf((hit["normal"] as Vector3).y) < 0.6:
			n += 1
		was = q
		d += 3.0
	return n


## A named hook of the body (act:help, person:miller, smoke ...) in the world: {pos, yaw}, {} when it has none.
func hook(name: String) -> Dictionary:
	var hs: Array = pm.hooks_at(id, name)
	return hs[0] if not hs.is_empty() else {}


## Its place on the ground, or `x, z` of the body when it has no such hook.
func hook_at(name: String, x: float, z: float) -> Vector3:
	var h := hook(name)
	return foot(h["pos"]) if not h.is_empty() else at(x, z)


func spot() -> Vector3:
	return pm.pl.plan_row(id).get("pos", pm.row_of(id)["pos"])      # (a den is in no plan of places)


## The first of `places` that lies clear of the place's own spot, where the key opens its card (worldgen may have set that elsewhere than the
## body has it); else the one farthest from it. A moment's first thing to do stands there, or the card could not be opened.
const OWN_SPOT_M := 3.7


func clear_of_spot(places: Array[Vector3]) -> Vector3:
	var best := places[0]
	for p in places:
		if flat(p, spot()) >= OWN_SPOT_M:
			return p
		if flat(p, spot()) > flat(best, spot()):
			best = p
	return best


static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func me() -> Vector3:
	var a := lv.get(&"player_actor") as Node3D
	return a.global_position if a != null and is_instance_valid(a) else Vector3.INF


## The way he looks, flat.
func looks() -> Vector2:
	var f := pm.pl.facing(lv)
	return Vector2(f.x, f.z).normalized()


## How fast he goes, metres a second.
func pace() -> float:
	return pm.pl._speed


## How fast his legs go: his body's own speed. `pace` is metres over the frame's time, and where the machine is slower than the game a run
## is a walk by that; whether he runs is asked here.
func legs() -> float:
	var a := lv.get(&"player_actor") as CharacterBody3D
	return maxf(Vector2(a.velocity.x, a.velocity.z).length(), pace()) if a != null and is_instance_valid(a) else pace()


# ------------------------------------------------------------------ the hour, the sky

func hour() -> float:
	return ValleyPlaces.hour(lv)


func day() -> int:
	return ValleyPlaces.today(lv)


## In the hours [from, to) of its file's `hours` row (past midnight when to is less).
func in_hours(key := "hours") -> bool:
	var h: Array = doc.get(key, [0.0, 24.0])
	return PoiBodyStand.hour_in(hour(), float(h[0]), float(h[1]))


## The wind: {to: Vector2 (x east, y south: where it blows), mps, wet, from_deg}.
func wind() -> Dictionary:
	var s := ValleyPlaces._session(lv)
	return WildScent.wind_of(s.get(&"weather_sim") as Object if s != null else null) if pm.wind_said.is_empty() else pm.wind_said


## What the weather over it is (PoiSky: {state, acts ...}).
func sky() -> Dictionary:
	return pm.pl.sky_of_place(lv, pm.row_of(id)["row"] if pm.built.has(id) else pm.pl.plan_row(id))


# ------------------------------------------------------------------ words

## The words of its file under `key`; the tale's own (tales[n].words) go before the file's.
func word(key: String, with := {}) -> String:
	var own: Dictionary = tale_row().get("words", {})
	return WildPlaces.fill(String(own.get(key, (doc.get("words", {}) as Dictionary).get(key, ""))), with)


func tale_row() -> Dictionary:
	return PlaceMoments.tale_of(doc, told)


## The people in whose land it lies.
func people() -> String:
	return String(pm.row_of(id).get("culture", ""))


## A number of its file, the tale's own first.
func rule(key: String, dflt := 0.0) -> float:
	return float(tale_row().get(key, doc.get(key, dflt)))


## A line on the screen, as the game says small things.
func say(key: String, with := {}) -> void:
	tell(word(key, with))


func tell(text: String) -> void:
	if text != "":
		pm.said.append(text)
		if pm.said.size() > 40:
			pm.said.remove_at(0)
		pm.pl._toast(lv, text)


## A card of this moment's own: `rows` [{id, text, hint?, enabled?}]; `chose` is told which.
func ask(title: String, text: String, rows: Array) -> void:
	pm.open_card(self, title, text, rows)


## A card that only tells.
func show(title: String, text: String) -> void:
	ask(title, text, [{"id": "leave", "text": PlaceMoments.common("on")}])


# ------------------------------------------------------------------ sounds and things

func sound(cue: String, p: Vector3, db := 0.0, pitch := 1.0, far := 40.0) -> void:
	pm.sound(cue, p, db, pitch, far)


## A sound its file names (`cues`: what it is for -> the bank's cue).
func cue(key: String, p: Vector3, db := 0.0, pitch := 1.0, far := 40.0) -> void:
	sound(String((doc.get("cues", {}) as Dictionary).get(key, "")), p, db, pitch, far)


## Sets a thing down (or lets it be when it is there already, made from the same `sig`). `draw(c: PoiCanvas)` draws it in 1/8 m voxels round
## its foot, its front +z; `half_m`, `high` its room; draw with `lump`, `bar`, `box`, which take metres. `solid`: one walks round it. Nothing is drawn without a display, walls stand anyway.
func thing(name: String, p: Vector3, turn_yaw: float, half_m: Vector2, high: float, draw: Callable, solid := false, sig := 0) -> Node3D:
	var key := hash([sig, half_m, high, solid])
	if _things.has(name) and _made.get(name) == key:
		(_things[name] as Node3D).global_transform = Transform3D(Basis(Vector3.UP, turn_yaw), p)
		return _things[name]
	gone(name)
	var n := pm.shape(self, name, half_m, high, draw, solid)
	node.add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, turn_yaw), p)
	_things[name] = n
	_made[name] = key
	return n


## The same, drawn as the places' own things are: what slants has no stairs, and `draw` may also carve in true metres with PoiFine.put(c, what, at,
## basis, {"draw": func(f: PoiFine, more)}): poles, cloth, turned wood, much finer than a voxel. For whatever a hand has made.
func carved(name: String, p: Vector3, turn_yaw: float, half_m: Vector2, high: float, draw: Callable, solid := false, sig := 0) -> Node3D:
	var key := hash([sig, half_m, high, solid, "carved"])
	if not (_things.has(name) and _made.get(name) == key):
		gone(name)
		_things[name] = pm.shape(self, name, half_m, high, draw, solid, true)
		_made[name] = key
		node.add_child(_things[name])
	(_things[name] as Node3D).global_transform = Transform3D(Basis(Vector3.UP, turn_yaw), p)
	return _things[name]


## A small thing with small parts (a hat, a cup, a stone in the hand): drawn `k` times as large and set down as small as it is, so that a voxel
## is a k-th of 1/8 m. `half_m`, `high` its true room; `draw` takes true metres times `k`. Whoever sets its transform later keeps its scale.
func fine(name: String, p: Vector3, turn_yaw: float, k: float, half_m: Vector2, high: float, draw: Callable, sig := 0) -> Node3D:
	var n := thing(name, p, turn_yaw, half_m * k, high * k, draw, false, hash([sig, k]))
	n.scale = Vector3.ONE / k
	return n


func has_thing(name: String) -> bool:
	return _things.has(name)


func get_thing(name: String) -> Node3D:
	return _things.get(name) as Node3D


func gone(name: String) -> void:
	if _things.has(name):
		var n: Node3D = _things[name]
		for b: CollisionObject3D in n.find_children("*", "CollisionObject3D", true, false):
			b.collision_layer = 0                    # now, not when it is freed: what is set down next is not to stand on it
		if n.get_parent() != null:
			n.get_parent().remove_child(n)
		n.queue_free()
		_things.erase(name)
		_made.erase(name)
		_many.erase(name)


## PoiCanvas draws in voxels from its corner; these draw in metres from the thing's foot: a lump, a bar, a box from corner to corner.
static func lump(c: PoiCanvas, role: String, p: Vector3, r: Vector3, rough := 0.2) -> void:
	c.blob(role, _vox(c, p), r / S, rough)


static func bar(c: PoiCanvas, role: String, a: Vector3, b: Vector3, thick := 1) -> void:
	c.beam(role, _vox(c, a), _vox(c, b), thick)


static func box(c: PoiCanvas, role: String, a: Vector3, b: Vector3) -> void:
	c.fill(role, c.vi(minf(a.x, b.x)), c.vy(minf(a.y, b.y)), c.vk(minf(a.z, b.z)), c.vi(maxf(a.x, b.x)), c.vy(maxf(a.y, b.y)), c.vk(maxf(a.z, b.z)))


static func _vox(c: PoiCanvas, p: Vector3) -> Vector3:
	return Vector3(float(c.cx) + p.x / S, float(c.gy) + p.y / S, float(c.cz) + p.z / S)


## One form set down many times in one draw (border stones, prints of hoofs, men at their oars): drawn once as in `thing`, never solid.
## `fine_cut`: drawn as in `carved`. `put_one` moves a single one; `lies` tells where they are, also without a display.
func many(name: String, at_all: Array[Transform3D], half_m: Vector2, high: float, draw: Callable, sig := 0, fine_cut := false) -> void:
	var key := hash([sig, half_m, high, at_all.size()])
	if not (_things.has(name) and _made.get(name) == key):
		gone(name)
		var n := pm.shape_many(self, name, at_all.size(), half_m, high, draw, fine_cut)
		node.add_child(n)
		n.global_transform = Transform3D.IDENTITY
		_things[name] = n
		_made[name] = key
	_many[name] = at_all.duplicate()
	for i in at_all.size():
		put_one(name, i, at_all[i])


func put_one(name: String, i: int, x: Transform3D) -> void:
	if i < 0 or i >= (_many.get(name, []) as Array).size():      # it went in this very frame (an end, a load), and its owner is not done moving it
		return
	_many[name][i] = x
	var n := _things.get(name) as MultiMeshInstance3D
	if n != null and n.multimesh != null:
		n.multimesh.set_instance_transform(i, x)


func lies(name: String) -> Array:
	return _many.get(name, [])


## Many of one built species (CreatureLibrary) in one draw: a host, a herd, a ghost's horses. `rows` [{pos, yaw, clip, shown?, tint?, coat?,
## scale?}] are the owner's to change every frame: who is moved walks or runs, who stands does his `clip`. The rows are kept without a
## display as well, so a test can count them. Drawn as far as `seen` metres.
func host_of(name: String, species: String, rows: Array, seen := 95.0) -> Array:
	no_host(name)
	_herds[name] = {"species": species, "rows": rows, "seen": seen, "crowd": null}
	return rows


func host_rows(name: String) -> Array:
	return (_herds.get(name, {}) as Dictionary).get("rows", [])


func no_host(name: String) -> void:
	var h: Dictionary = _herds.get(name, {})
	if h.get("crowd") != null and is_instance_valid(h["crowd"]):
		(h["crowd"] as Node).queue_free()
	_herds.erase(name)


## He is carried so far (a deck that moves under him, a horse that bears him): what he stands on moves, and he with it.
func bear(by: Vector3) -> void:
	var a := lv.get(&"player_actor") as Node3D
	if a != null and is_instance_valid(a):
		a.global_position += by


## A light of a palette role (lamp, ember, glow, crystal ...).
func lamp(name: String, p: Vector3, role := "lamp", energy := 1.4, reach := 6.0) -> OmniLight3D:
	var l := get_thing(name) as OmniLight3D
	if l == null:
		l = OmniLight3D.new()
		l.name = name
		l.light_color = pm.colour(self, role)
		l.shadow_enabled = false
		node.add_child(l)
		_things[name] = l
	l.light_energy = energy
	l.omni_range = reach
	l.global_position = p
	return l


## Somebody who stands there (StandIns.person): `who` {role, sex, age_band}.
func folk(name: String, who: Dictionary, p: Vector3, turn_yaw: float, does := "idle_look", holds := "") -> void:
	folks.person(name, who if who.has("culture") or people() == "" else who.merged({"culture": StringName(people())}), p, turn_yaw, StringName(does), StringName(holds))


func no_folk(name: String) -> void:
	folks.drop_person(name)
	_to_pale.erase(name)


## One of the dead: a person in what was worn then, through whom one sees a little, and who throws no shadow.
const PALE := 0.45
var _to_pale: Dictionary = {}              # name -> how pale: who has no body yet that could be made so

func ghost(name: String, who: Dictionary, p: Vector3, turn_yaw: float, does := "idle_look", holds := "", pale := PALE) -> void:
	folk(name, who, p, turn_yaw, does, holds)
	_to_pale[name] = pale


## (PlaceMoments asks it every frame while somebody is still solid.)
func _make_pale() -> void:
	for name: String in _to_pale.keys():
		var r := folks.rig_of(name)
		if r != null:
			r.set_fade(float(_to_pale[name]), -9)
			r.set_pallor(1.0)
			r.set_casts_shadow(false)
			_to_pale.erase(name)


## A beast of a built species: its record ("pos" moves it, "shown" hides it), {} without a display.
func beast(species: String, p: Vector3, turn_yaw: float, clip := "stand", scale_k := 1.0) -> Dictionary:
	return folks.beast(species, p, turn_yaw, clip, 0, scale_k)


## Everything it set down goes; `ready` sets down what is so now.
func again() -> void:
	for k: String in _things.keys():
		gone(k)
	for k: String in _herds.keys():
		no_host(k)
	folks.clear()
	_to_pale.clear()
	ready()


# ------------------------------------------------------------------ what it costs and gives

## {item, count, pay_cp, cost_cp, boon, boon_days, heal, hurt, minutes, reveal, text}: given now, by the places' own hands. What he has no
## pack for is said. Returns the words that go with it.
func give(what: Dictionary) -> String:
	return pm.give(self, what)


func can_pay(cp: int) -> bool:
	return pm.pl._money(lv) >= cp


## Hours pass (alone in the world only, as with every deed).
func pass_minutes(n: int) -> void:
	if n > 0:
		pm.pass_minutes(lv, n)


## A number between 0 and 1 that is this place's own and today's: the same after a load.
func draw01(what: String, by_day := true) -> float:
	return RealmRng.draw_f01(pm.pl._seed(lv), RealmRng.hash_string(id + "|" + what) & 0x7FFFFFFF, ValleyPlaces.STREAM_HUNT, day() if by_day else 0, 12288)


## It is over: `how` names a row of the file's `ends` [{id, title, text, win {...}, after, heard, again}]. What the row gives is given
## once, the card tells it, the next town hears of it (`heard`), the place's own card says `after` from then on.
func end(how: String, with := {}) -> void:
	pm.end(self, how, with)


func end_row() -> Dictionary:
	return PlaceMoments.end_of(doc, ended(), told)
