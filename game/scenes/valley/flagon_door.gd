class_name FlagonDoor
extends Node
## WS2: Belorgard's tavern door enters the Sunken Flagon (slice plan Q3, lead decision (e): the valley is the spine,
## the inn scene is an interior of it, the F7 waypost stays fast travel).
##
## One node under LivingValley (`FlagonDoor.of(valley)`, built on first use). It owns:
##   - the door contract: `entry()` is World's `ValleyLandscapeBuilder.tavern_entry` when the world lane provides it
##     (branch overhaul-world, the walkable hall), else a minimal anchor with the same keys built from the tavern site's
##     own door (`SITE_DOORS["tavern"]`). `at_door(p)` asks World's `at_tavern_door` when present, else the same test;
##   - the interact hook (`try_interact`, one line in LivingValley.action_context_interact) and the HUD prompt
##     (`prompt_for`, one line in ValleyHud._resolve_parent_proximity_prompt);
##   - the hand-off to RealmLauncher.enter_interior (deferred: the valley is torn down by the swap);
##   - the arrival back through the door (`after_world_ready`, one line in LivingValley._ready): the time spent inside
##     moves the valley clock on, and the player stands on the forecourt facing out of the door;
##   - the OPENING in the valley's people (ValleyOpening), applied on every boot.
##
## Session state across the door is the realm-travel journey (WS1): the launcher's travel snapshot carries the
## Chronicle, purse, ledger, quests and position; the launcher carries seed, preset, background and OPENING preset.
## Per player slot; no singletons; no RNG.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const NODE_NAME := "FlagonDoor"
const HungLanternT := preload("res://rendering/hung_lantern.gd")
## The lamp over the door: this far out from the door's plane and above its sill (m).
const LAMP_OUT_M := 1.7
const LAMP_UP_M := 4.3
const INTERIOR_ID := "sunken_flagon"
## `session_config["arrive_at"]` for a valley entered back through the Flagon's door.
const ARRIVE_FLAGON := "flagon_door"
## The interact key works this far either side of the door's plane (m); World's own `at_tavern_door` uses 1.25.
const INTERACT_REACH_M := 1.6
## The door's step on the forecourt side: this far out from its plane and this far to either side of its middle the
## words are the door's own ("Enter the Sunken Flagon") and nothing else's (QA audit 2 #5: they showed only in the
## doorway itself, so everybody met "Rest at the Tavern" first). Past the step the room is asked for, as before.
const STEP_OUT_M := 1.9
const STEP_SIDE_M := 1.3
## What the door takes off its score in the interact pick: over the chest by the wall, a passer-by in the doorway.
const STEP_BIAS_DEG := 200.0
## Walking in: the feet cross into the doorway's inner half (this far past the door's plane, m) while moving inward
## faster than WALK_IN_SPEED (m/s along -out_dir).
const WALK_IN_DEPTH_M := 0.35
const WALK_IN_SPEED := 0.5
## The minimal anchor's numbers, matched to World's contract (overhaul-world `_register_tavern_entry`).
const DOOR_W := 1.25
const DOOR_H := 2.375
const OUT_STEP_M := 1.15
## Walking out, the hero steps this far onto the forecourt (less if something stands in the way): the camera's 4 m boom
## then hangs outside the walls too. From the plain door step it went back through the open doorway, and the first
## sight of the valley was the hollow inside of the Flagon's shell (first-look, round seven).
const ARRIVE_OUT_M := 4.4
const IN_STEP_M := 1.05
const _SitePlanT := preload("res://world/grammar/valley_site_plan.gd")
const _LandscapeT := preload("res://scenes/valley/valley_landscape_builder.gd")

var host: Node = null
## The last door step this node made or received (tests and the README's numbers read it).
var last_enter: Dictionary = {}
var last_arrival: Dictionary = {}
## inn-purse: JourneyPurse.apply_return's result for the last walk back out ({} when none).
var last_purse_return: Dictionary = {}
var _entry_cache: Dictionary = {}
var _entering := false
var _lamp: HungLanternT = null


## The door node under `valley` (a LivingValley), created on first use.
static func of(valley: Node) -> FlagonDoor:
	var _qt := ValleyLife.QB()
	var _qr: FlagonDoor = of_q55(valley)
	ValleyLife.QE("flagon_door.of", _qt)
	return _qr


static func of_q55(valley: Node) -> FlagonDoor:
	var n := valley.get_node_or_null(NODE_NAME)
	if n is FlagonDoor:
		return n as FlagonDoor
	var d := FlagonDoor.new()
	d.name = NODE_NAME
	d.host = valley
	valley.add_child(d)
	return d


## The RealmLauncher above `node` (worlds live under its world host), or null when the scene runs on its own.
static func launcher_of(node: Node) -> Node:
	var _qt := ValleyLife.QB()
	var _qr: Node = launcher_of_q55(node)
	ValleyLife.QE("flagon_door.launcher_of", _qt)
	return _qr


static func launcher_of_q55(node: Node) -> Node:
	var p := node.get_parent() if node != null else null
	while p != null:
		if p.has_method(&"enter_interior") and p.has_method(&"leave_interior"):
			return p
		p = p.get_parent()
	return null


## Minute of the day (0..1439) the valley is at: the sky clock the player sees, else the Chronicle's.
static func valley_minute_of_day(valley: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = valley_minute_of_day_q55(valley)
	ValleyLife.QE("flagon_door.valley_minute_of_day", _qt)
	return _qr


static func valley_minute_of_day_q55(valley: Node) -> int:
	var rig: Variant = valley.get("atmosphere_rig") if valley != null else null
	if rig is AtmosphereRig and is_instance_valid(rig):
		return clampi(int(floor((rig as AtmosphereRig).get_hour() * 60.0 + 0.0001)), 0, 1439)
	var s: Variant = valley.get("session") if valley != null else null
	if s != null and (s as Object).get("chronicle") != null:
		return posmod(int((s as Object).get("chronicle").call(&"get_tick")), 1440)
	return 18 * 60


## The Chronicle's tick at the start of the valley's day (-1 without one): the inn says the realm's date from it.
static func valley_day_tick(valley: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = valley_day_tick_q55(valley)
	ValleyLife.QE("flagon_door.valley_day_tick", _qt)
	return _qr


static func valley_day_tick_q55(valley: Node) -> int:
	var s: Variant = valley.get("session") if valley != null else null
	if s != null and (s as Object).get("chronicle") != null:
		var t := int((s as Object).get("chronicle").call(&"get_tick"))
		return t - posmod(t, 1440)
	return -1


# ------------------------------------------------------------------ the door contract

func _world() -> Node:
	var _qt := ValleyLife.QB()
	var _qr: Node = _world_q55()
	ValleyLife.QE("flagon_door._world", _qt)
	return _qr


func _world_q55() -> Node:
	return host.get("world") as Node if host != null else null


func _landscape() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _landscape_q55()
	ValleyLife.QE("flagon_door._landscape", _qt)
	return _qr


func _landscape_q55() -> Object:
	var w := _world()
	if w == null or not is_instance_valid(w):
		return null
	return w.get("landscape") as Object


## The Flagon's doorway (see the class notes for the keys): {site_id, name, interior, door, outside, inside, out_dir,
## yaw_out, door_width, door_height, floor_y, source = "world" | "minimal"}; empty before the world is built.
func entry() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = entry_q55()
	ValleyLife.QE("flagon_door.entry", _qt)
	return _qr


func entry_q55() -> Dictionary:
	var ls := _landscape()
	if ls == null:
		return {}
	var te: Variant = ls.get("tavern_entry")
	if te is Dictionary and not (te as Dictionary).is_empty():
		var d := (te as Dictionary).duplicate()
		d["source"] = "world"
		return d
	if not _entry_cache.is_empty():
		return _entry_cache
	_entry_cache = minimal_entry(ls)
	return _entry_cache


## The minimal anchor: the tavern site's door hook (`SITE_DOORS["tavern"]`) on its own quarter turn. Merge point:
## once overhaul-world lands, `tavern_entry` is non-empty and this is never used.
static func minimal_entry(ls: Object) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = minimal_entry_q55(ls)
	ValleyLife.QE("flagon_door.minimal_entry", _qt)
	return _qr


static func minimal_entry_q55(ls: Object) -> Dictionary:
	var plan: Variant = ls.get("site_plan")
	if plan == null:
		return {}
	for st: Dictionary in (plan as Object).get("sites"):
		if String(st.get("id", "")) != "tavern":
			continue
		var pos: Vector2 = st["pos"]
		var rot := int(st["rot"])
		var local_door: Vector2 = st.get("door", _LandscapeT.SITE_DOORS.get(String(st["type"]), _LandscapeT.SITE_DOORS["tavern"]))
		var od := _SitePlanT.turn(rot, Vector2(0.0, 1.0))
		var dw := pos + _SitePlanT.turn(rot, local_door)
		var ow := dw + od * OUT_STEP_M
		var iw := dw - od * IN_STEP_M
		var gy: float = ls.call(&"ground_y_at", dw.x, dw.y)
		return {
			"site_id": "tavern", "name": "sunken_flagon_tavern", "interior": INTERIOR_ID,
			"door": Vector3(dw.x, gy, dw.y),
			"outside": Vector3(ow.x, float(ls.call(&"ground_y_at", ow.x, ow.y)), ow.y),
			"inside": Vector3(iw.x, gy, iw.y),
			"out_dir": Vector3(od.x, 0.0, od.y), "yaw_out": atan2(-od.x, -od.y),
			"door_width": DOOR_W, "door_height": DOOR_H, "floor_y": gy, "rot": rot,
			"source": "minimal",
		}
	return {}


## True when `p` (a hero's feet) stands in or just before the Flagon's doorway, within `reach` m of its plane.
func at_door(p: Vector3, reach: float = INTERACT_REACH_M) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = at_door_q55(p, reach)
	ValleyLife.QE("flagon_door.at_door", _qt)
	return _qr


func at_door_q55(p: Vector3, reach: float = INTERACT_REACH_M) -> bool:
	var e := entry()
	if e.is_empty() or AwayTown.is_away(host):   # cloud Y: the Sunken Flagon is in the home town only
		return false
	var ls := _landscape()
	if String(e.get("source", "")) == "world" and ls != null and ls.has_method(&"at_tavern_door"):
		return bool(ls.call(&"at_tavern_door", p, reach))
	return door_test(e, p, reach)


## He is being shown the valley and Marta has not welcomed him: his goal is to go in, so the door has one verb, "Enter", as
## far out as the room would be offered (QA LOOK_1 no. 2: "Rest" two metres before the door, "Enter" on its step, and the
## goal said "Go into the Flagon"). Only by day, when no room is let yet: from dusk a tired man may ask for a bed at once.
func first_visit() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = first_visit_q55()
	ValleyLife.QE("flagon_door.first_visit", _qt)
	return _qr


func first_visit_q55() -> bool:
	if not one_verb:
		return false
	var hour := valley_minute_of_day(host) / 60 if host != null else 0
	if hour < ValleyOrientation.WAKE_HOUR or hour >= ValleyOrientation.SLEEP_FROM_HOUR:
		return false
	var o := host.get_node_or_null("ValleyOrientation") as ValleyOrientation if host != null else null
	var l: OrientationLine = o.line() if o != null else null
	var slot := int(host.get(&"local_slot")) if host != null and host.get(&"local_slot") != null else 0
	return l != null and l.is_active(slot) and not l.offer_pending(slot) and not l.is_welcomed(slot)


## Tests only: the shared journeys (test_flagon_door.make_launcher) ask for a room on their first afternoon and wait for dusk
## in the common room, as somebody Marta knows; they turn this off. test_z_one_on_the_way OW6 holds the rule itself.
static var one_verb := true


## Where the door has the words and the key: in the doorway, or on its step outside.
func on_step(p: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = on_step_q55(p)
	ValleyLife.QE("flagon_door.on_step", _qt)
	return _qr


func on_step_q55(p: Vector3) -> bool:
	if at_door(p):
		return true
	var e := entry()
	if e.is_empty() or AwayTown.is_away(host):
		return false
	if first_visit() and absf(p.y - (e["door"] as Vector3).y) < 1.0 \
			and Vector2(p.x - (e["door"] as Vector3).x, p.z - (e["door"] as Vector3).z).length() <= ValleyHUD.PROXIMITY_PROMPT_RADIUS_M:
		return true
	var d: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var rel := Vector2(p.x - d.x, p.z - d.z)
	var along := rel.dot(Vector2(od.x, od.z))
	return along > 0.0 and along <= STEP_OUT_M and absf(rel.dot(Vector2(-od.z, od.x))) <= STEP_SIDE_M and absf(p.y - d.y) < 1.0


static func door_test(e: Dictionary, p: Vector3, reach: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = door_test_q55(e, p, reach)
	ValleyLife.QE("flagon_door.door_test", _qt)
	return _qr


static func door_test_q55(e: Dictionary, p: Vector3, reach: float) -> bool:
	var d: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var rel := Vector2(p.x - d.x, p.z - d.z)
	var along := rel.dot(Vector2(od.x, od.z))
	var across := absf(rel.dot(Vector2(-od.z, od.x)))
	return absf(along) <= reach and across <= float(e["door_width"]) * 0.5 + 0.35 and absf(p.y - d.y) < 1.5


## Where "Rest at the Tavern" is offered: the Flagon's door (World's contract, or the minimal anchor), else
## `legacy` (the old `tavern_door` anchor, which World leaves in place for the wave 7/8 station tests).
func rest_point(legacy: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = rest_point_q55(legacy)
	ValleyLife.QE("flagon_door.rest_point", _qt)
	return _qr


func rest_point_q55(legacy: Vector3) -> Vector3:
	var e := entry()
	return e["door"] as Vector3 if not e.is_empty() else legacy


static func rest_point_for(valley: Node, legacy: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = rest_point_for_q55(valley, legacy)
	ValleyLife.QE("flagon_door.rest_point_for", _qt)
	return _qr


static func rest_point_for_q55(valley: Node, legacy: Vector3) -> Vector3:
	if not (valley is LivingValley) or valley.get("world") == null:
		return legacy
	return of(valley).rest_point(legacy)


## True when the feet are through the door's plane into the doorway's inner half, moving inward.
func walking_in(p: Vector3, vel: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = walking_in_q55(p, vel)
	ValleyLife.QE("flagon_door.walking_in", _qt)
	return _qr


func walking_in_q55(p: Vector3, vel: Vector3) -> bool:
	var e := entry()
	if e.is_empty() or not at_door(p, 1.0):
		return false
	var d: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var along := Vector2(p.x - d.x, p.z - d.z).dot(Vector2(od.x, od.z))
	return along <= -WALK_IN_DEPTH_M and Vector2(vel.x, vel.z).dot(Vector2(-od.x, -od.z)) >= WALK_IN_SPEED


## The HUD's prompt at the door (ValleyHud), "" elsewhere.
static func prompt_for(valley: Node, player_pos: Vector3) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = prompt_for_q55(valley, player_pos)
	ValleyLife.QE("flagon_door.prompt_for", _qt)
	return _qr


static func prompt_for_q55(valley: Node, player_pos: Vector3) -> String:
	if not (valley is LivingValley) or bool(valley.get("_in_dungeon")):
		return ""
	var n := valley.get_node_or_null(NODE_NAME)
	var door: FlagonDoor = n as FlagonDoor if n is FlagonDoor else null
	if door == null:
		if valley.get("world") == null:
			return ""
		door = of(valley)
	return ScreenWords.raw("valley.flagon_door.enter") if door.on_step(player_pos) and ThemeTown.offers("door:flagon") else ""


# ------------------------------------------------------------------ in through the door

## Walking through the open doorway goes in too (the world's hall has no leaf to open): the valley's taproom is the
## residents' (and the view through the door); the player's Flagon is the inn scene.
func _physics_process(_dt: float) -> void:
	var _qt := ValleyLife.QB()
	_physics_process_q55(_dt)
	ValleyLife.QE("flagon_door._physics_process", _qt)


func _physics_process_q55(_dt: float) -> void:
	if not ThemeTown.offers("door:flagon"):
		return                           # B5: the active theme has no such house to walk into
	if _entering or host == null or bool(host.get("_in_dungeon")) or launcher_of(host) == null:
		return
	var actor: Variant = host.get("player_actor")
	if not (actor is CharacterBody3D) or not is_instance_valid(actor):
		return
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	var a := actor as CharacterBody3D
	if walking_in(a.global_position, a.velocity):
		enter()


## The interact key at the door: step into the Flagon. False when `pos` is not at the door.
func try_interact(pos: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = try_interact_q55(pos)
	ValleyLife.QE("flagon_door.try_interact", _qt)
	return _qr


func try_interact_q55(pos: Vector3) -> bool:
	if not on_step(pos):
		return false
	return bool(enter().get("ok", false))


## Leaves the valley through the door. The swap is deferred one frame (it frees this scene).
func enter() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = enter_q55()
	ValleyLife.QE("flagon_door.enter", _qt)
	return _qr


func enter_q55() -> Dictionary:
	if _entering:
		return {"ok": false, "reason": "already_entering"}
	var launcher := launcher_of(host)
	if launcher == null:
		if host != null and host.get("hud") != null:
			host.get("hud").call(&"show_toast", ScreenWords.w("valley.flagon_door.barred"))
			WorldSound.tell(host, "door:locked", (entry().get("door", Vector3.ZERO) as Vector3) + Vector3.UP)   # cloud AU
		return {"ok": false, "reason": "no_launcher"}
	_entering = true
	WorldSound.tell(host, "door:open", (entry().get("door", Vector3.ZERO) as Vector3) + Vector3.UP)   # cloud AU
	var slot := int(host.get("local_slot"))
	var actor: Variant = host.get("player_actor")
	var pos: Vector3 = (actor as Node3D).global_position if actor is Node3D else Vector3.ZERO
	var s: Variant = host.get("session")
	last_enter = {
		"slot": slot,
		"minute_of_day": valley_minute_of_day(host),
		"chronicle_tick": int((s as Object).get("chronicle").call(&"get_tick")) if s != null else 0,
		"pos": pos,
		"entry_source": String(entry().get("source", "")),
	}
	var opts := {
		"slot": slot,
		"interior": INTERIOR_ID,
		"via": "door",
		"interior_minute": int(last_enter["minute_of_day"]),
		"interior_day_tick": valley_day_tick(host),
		"local_place": String((s as Object).call(&"settlement_name", (s as Object).get("active_settlement_id"))) if s != null else "",
		"journey_purse": JourneyPurse.capture(s as Object, slot),   # inn-purse: the inn uses this purse and ledger
	}
	# P1 perf: behind the launcher's loading card when it has one (never a frozen frame at the door).
	launcher.call_deferred(&"enter_interior_veiled" if launcher.has_method(&"enter_interior_veiled") else &"enter_interior", INTERIOR_ID, opts)
	return {"ok": true, "deferred": true, "minute_of_day": int(last_enter["minute_of_day"])}


# ------------------------------------------------------------------ back out through the door

## Called once from LivingValley._ready after the world, the player and WS7's restore are in place: the valley's
## OPENING, then (for a valley entered back through the door) the clock and the player's place on the forecourt.
## What was bought, lifted, fined or earned inside (door or F7 out), and the inn's deeds, into the valley: on a
## fresh valley (after_world_ready) and on a parked one walked back into (RealmLauncher._start_parked_valley).
## `staying`: a save made inside (RealmLauncher.save_journey_from_interior); what it carries is told again with the rest
## of the visit when the traveller walks out (`deeds.recorded`), but entered only once.
func apply_purse_return(cfg: Dictionary, staying := false) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = apply_purse_return_q55(cfg, staying)
	ValleyLife.QE("flagon_door.apply_purse_return", _qt)
	return _qr


func apply_purse_return_q55(cfg: Dictionary, staying := false) -> Dictionary:
	last_purse_return = {}
	if cfg.get("journey_purse") is Dictionary:
		last_purse_return = JourneyPurse.apply_return(host.get("session") as Object, int(host.get("local_slot")), cfg["journey_purse"] as Dictionary)
		last_purse_return["deeds"] = InnDeedsBridge.apply_to_valley(host.get("session") as Object, int(host.get("local_slot")),
			(cfg["journey_purse"] as Dictionary).get("deeds", []) as Array)   # ws7b: the inn's deeds reach Belorgard
		var all: Array = _told_inside + ((last_purse_return["deeds"] as Dictionary).get("recorded", []) as Array)
		(last_purse_return["deeds"] as Dictionary)["recorded"] = all
		_told_inside = all.duplicate() if staying else []
	return last_purse_return


var _told_inside: Array = []                         # this visit's deeds that a save made inside has carried already


func after_world_ready() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = after_world_ready_q55()
	ValleyLife.QE("flagon_door.after_world_ready", _qt)
	return _qr


func after_world_ready_q55() -> Dictionary:
	ValleyOpening.of(host).apply_all()
	_hang_lamp()
	var cfg: Dictionary = host.get("session_config") as Dictionary if host.get("session_config") is Dictionary else {}
	apply_purse_return(cfg)
	if cfg.get("vault_road_home") is Dictionary:
		VaultJourney.come_home(host, cfg["vault_road_home"] as Dictionary)
	if String(cfg.get("arrive_at", "")) != ARRIVE_FLAGON:
		return {}
	return arrive_from_interior(int(cfg.get("interior_minute", -1)), int(cfg.get("interior_elapsed_min", 0)))


## prod-first-look: the Flagon's lamp, on an iron bracket over the door and high enough to be seen across the market's
## awnings: the light a traveller on the lane walks toward at dusk.
func _hang_lamp() -> void:
	var _qt := ValleyLife.QB()
	_hang_lamp_q55()
	ValleyLife.QE("flagon_door._hang_lamp", _qt)


func _hang_lamp_q55() -> void:
	if not ThemeTown.offers("door:flagon"):
		return
	var e := entry()
	if e.is_empty() or (_lamp != null and is_instance_valid(_lamp)):
		return
	var od: Vector3 = e["out_dir"]
	_lamp = HungLanternT.new()
	_lamp.hang(self, "FlagonLamp", (e["door"] as Vector3) + od * LAMP_OUT_M + Vector3.UP * LAMP_UP_M, Basis(Vector3.UP, atan2(od.x, od.z)),
		{"scale": 2.6, "kind": LightPool.Kind.FIRE, "energy": 1.5, "reach": 70.0, "bracket": LAMP_OUT_M, "seen": 160.0})


func _process(_dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q55(_dt)
	ValleyLife.QE("flagon_door._process", _qt)


func _process_q55(_dt: float) -> void:
	var rig: Variant = host.get("atmosphere_rig") if _lamp != null and host != null else null
	if rig is AtmosphereRig and is_instance_valid(rig):
		_lamp.burn(WeatherActs.lamp_hour(host, (rig as AtmosphereRig).get_hour()))


## The valley as the player walks out: the Chronicle as it was left (the snapshot), then moved on by the minutes
## spent inside so the sky shows `entry_minute + elapsed`; the player on the forecourt, facing out of the door.
func arrive_from_interior(entry_minute: int, elapsed_min: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = arrive_from_interior_q55(entry_minute, elapsed_min)
	ValleyLife.QE("flagon_door.arrive_from_interior", _qt)
	return _qr


func arrive_from_interior_q55(entry_minute: int, elapsed_min: int) -> Dictionary:
	_entering = false   # P1 perf: a parked valley (RealmLauncher.park_valley_at_door) comes back with this same door
	var res := pass_time(entry_minute, elapsed_min)
	if not res.has("minute_of_day"):
		return res
	res["placed"] = _stand_outside()
	res["ok"] = true
	last_arrival = res
	if elapsed_min > 0 and host is LivingValley:
		(host as LivingValley)._unsaved_s += LeaveQuestion.NOTHING_LOST_S     # what he did inside is not in the last save
	ValleyOrientation.on_flagon_return(host, elapsed_min)
	return res


## The Chronicle and the sky `elapsed_min` after `entry_minute` of the day he left at (-1: after the Chronicle's own hour).
func pass_time(entry_minute: int, elapsed_min: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = pass_time_q55(entry_minute, elapsed_min)
	ValleyLife.QE("flagon_door.pass_time", _qt)
	return _qr


func pass_time_q55(entry_minute: int, elapsed_min: int) -> Dictionary:
	var s: Object = host.get("session") as Object
	var res := {"ok": false}
	if s == null or s.get("chronicle") == null:
		return res
	var ch: Object = s.get("chronicle")
	var t_restored := int(ch.call(&"get_tick"))
	res["restored_tick"] = t_restored
	res["restored_hash"] = String(ch.call(&"state_hash"))
	res["elapsed_min"] = maxi(0, elapsed_min)
	# The target moment: the minute the player went in (the sky's, which runs ahead of the Chronicle's whole-hour
	# steps) plus the time inside. The Chronicle never runs backwards.
	var day_start := int(floor(float(t_restored) / 1440.0)) * 1440
	var target := t_restored + maxi(0, elapsed_min)
	var base := ValleyOrientation.day_base(host, t_restored)
	if entry_minute >= 0:
		var sky := day_start + entry_minute
		if t_restored - sky > 720:
			sky += 1440            # the sky passed midnight before the Chronicle's next hourly step
		# Less behind than that, an order had run the Chronicle on past the sky: no day is lost for it (it was, before).
		target = maxi(target, sky + maxi(0, elapsed_min))
		base = ValleyOrientation.day_base(host, sky)
	var clock: Variant = host.get("living_clock")
	var lc: LivingClock = clock as LivingClock if clock is LivingClock and is_instance_valid(clock) else null
	if target > t_restored:
		if lc != null:
			lc.advance_minutes(target - t_restored)
			lc.flush_jobs()
		else:
			ch.call(&"run_to_tick", target)
			s.call(&"sync_all")
	# The Chronicle steps hour by hour (it reports the last hour it ran), the sky shows the minute: the sky goes to
	# `target`, and the living clock carries the minutes past that hour, as it does between its own hourly steps.
	var t_now := int(ch.call(&"get_tick"))
	res["advanced_min"] = target - t_restored
	res["tick"] = t_now
	res["target_tick"] = target
	var rig: Variant = host.get("atmosphere_rig")
	if rig is AtmosphereRig and is_instance_valid(rig):
		var r := rig as AtmosphereRig
		r.set_hour(float(posmod(target, 1440)) / 60.0, r.is_clock_held())
		ValleyOrientation.set_day_for(r, target, base)
		r.acknowledge_tick(t_now)
	if lc != null:
		lc.settle(target - t_now)
	res["minute_of_day"] = posmod(target, 1440)
	return res


## Where the hero stands, walking out: ARRIVE_OUT_M straight out of the door, or short of the first thing in the way
## (a ray at waist height), never nearer than the door step `outside`.
func arrive_point(e: Dictionary, body: CollisionObject3D = null) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = arrive_point_q55(e, body)
	ValleyLife.QE("flagon_door.arrive_point", _qt)
	return _qr


func arrive_point_q55(e: Dictionary, body: CollisionObject3D = null) -> Vector3:
	var outside: Vector3 = e["outside"]
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var d := ARRIVE_OUT_M
	if body != null and body.is_inside_tree():
		var from := Vector3(outside.x, outside.y + 0.9, outside.z)
		var q := PhysicsRayQueryParameters3D.create(from, from + od * (ARRIVE_OUT_M - OUT_STEP_M + 0.6))
		q.exclude = [body.get_rid()]
		var hit := body.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			d = clampf(OUT_STEP_M + from.distance_to(hit["position"] as Vector3) - 0.6, OUT_STEP_M, ARRIVE_OUT_M)
	if d <= OUT_STEP_M + 0.01:
		return outside
	var p := door + od * d
	var ls := _landscape()
	var gy: float = float(ls.call(&"ground_y_at", p.x, p.z)) if ls != null else outside.y
	if absf(gy - outside.y) > 0.8:
		return outside          # a step or a bank out there: the door step it is
	return Vector3(p.x, gy, p.z)


func _stand_outside() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _stand_outside_q55()
	ValleyLife.QE("flagon_door._stand_outside", _qt)
	return _qr


func _stand_outside_q55() -> bool:
	var e := entry()
	var actor: Variant = host.get("player_actor")
	if e.is_empty() or not (actor is CharacterBody3D) or not is_instance_valid(actor):
		return false
	var a := actor as CharacterBody3D
	a.global_position = arrive_point(e, a) + Vector3(0.0, 0.05, 0.0)
	a.velocity = Vector3.ZERO
	var yaw_out := float(e["yaw_out"])
	# RigActor.face_yaw is the body's heading; the controller's camera yaw looks the same way out of the door.
	if a.get("face_yaw") != null:
		a.set("face_yaw", atan2(float((e["out_dir"] as Vector3).x), float((e["out_dir"] as Vector3).z)))
	var ctrl: Variant = host.get("player_ctrl")
	if ctrl != null and is_instance_valid(ctrl) and (ctrl as Object).get("cam_yaw") != null:
		(ctrl as Object).set("cam_yaw", yaw_out)
	if a.has_method(&"reset_physics_interpolation"):
		a.reset_physics_interpolation()
	return true
