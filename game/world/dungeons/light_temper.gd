class_name LightTemper
extends RefCounted
## What a flame does to those who live in the dark (data/themes/<theme>/monsters/light.json, by species; who is not in it
## does not care). Asked of `LightHere`, so a torch that has gone out frightens nobody.
##
##   shuns  {keep_m, nerve_s, dash_s, rage_s}   it does not come nearer than keep_m to the flame at the hero: it goes back
##          from it, or walks round it with its eyes on him. After nerve_s of that it dares, for dash_s, one rush; and who
##          hurts it makes it forget the flame for rage_s. So a torch is room to breathe, never a wall to stand behind.
##   catches {keep_m, back_mps, again_s, thrown_m}   it is dry as tinder: a blow from a hero with a flame at his hand sets it alight (SpellField,
##          the same burning as a spell's). While it burns it has neither rage nor nerve and gives way before him; put out, it is
##          again_s before it catches again. By day too.
##   seeks  {from_m, near_m, lose_s}            at peace it goes to the brightest flame it can see and stays by it; and a hero who
##          puts his own out while another burns is forgotten after lose_s
##
## A flame counts only where the hero is (HIS_M): a torch on a wall between them bars no way. By day it counts for nothing.

const TABLE := "monsters/light.json"
const HIS_M := 2.0
const BACK_MPS := 1.9
const ROUND_MPS := 0.9
const UNLIT := 0.15
const BY_DAY := 0.5                      # a flame in daylight frightens nobody
const LOOK_EVERY_S := 1.0
const REELS_S := 0.7                     # it can do nothing else for so long when it catches
const NEAR_M := 6.0                      # whom a blow of his can have met


static func of(rec: Dictionary) -> Dictionary:
	if not rec.has("light_temper"):
		rec["light_temper"] = (ThemeData.table(TABLE).get("species", {}) as Dictionary).get(String(rec.species), {})
	return rec["light_temper"]


## One step of a body that is awake and shuns the flame. True when the flame ruled this step.
static func shuns(b: DungeonBestiary, rec: Dictionary, hero: RigActor) -> bool:
	var t: Dictionary = of(rec).get("shuns", {})
	if t.is_empty() or b.light_here == null or hero == null or (rec.ai as MonsterAI).state == &"telegraph":
		return false
	var c: Dictionary = of(rec).get("catches", {})
	if not c.is_empty() and burns(rec):
		rec["rage_till"] = -1.0
		rec["nerve"] = 0.0
		return _gives_way(b, rec, hero, float(c.keep_m), float(c.back_mps))
	if float(rec.hurt_t) >= 0.0:
		rec["rage_till"] = b.sim_time + float(t.rage_s)
	if b.sim_time < float(rec.get("rage_till", -1.0)):
		return false
	var hw := hero.global_position
	var flame := b.light_here.brightest_near(hw + Vector3(0.0, 1.1, 0.0), HIS_M)
	if flame.is_empty() or (b.light_here.daylight.is_valid() and float(b.light_here.daylight.call(hw)) > BY_DAY):
		rec["nerve"] = 0.0
		return false
	var me := b.cell_to_world(rec.cell)
	var from := Vector3(me.x - hw.x, 0.0, me.z - hw.z)
	var d := from.length()
	var keep := float(t.keep_m)
	if d > keep + 0.5 or d < 0.05:
		return false                                     # not at the edge yet: it comes on
	rec["nerve"] = float(rec.get("nerve", 0.0)) + 1.0 / b.AI_HZ
	if float(rec.nerve) > float(t.nerve_s):
		if float(rec.nerve) > float(t.nerve_s) + float(t.dash_s):
			rec["nerve"] = 0.0
		return false                                     # now it dares
	var out := from / d
	var side := 1.0 if int(rec.get("mm_index", 0)) % 2 == 0 else -1.0
	var step := out * minf(keep - d, BACK_MPS / b.AI_HZ) if d < keep - 0.1 else out.cross(Vector3.UP) * side * ROUND_MPS / b.AI_HZ
	rec.cell = b._move_clamped(rec, Vector3(rec.cell), Vector3(rec.cell) + step / b.S)
	b._face(rec, hw)
	return true


static func burns(rec: Dictionary) -> bool:
	return (rec.get("sf_on", {}) as Dictionary).has("burning")


## Away from him, his face to him, until it is keep off; there it stands and burns.
static func _gives_way(b: DungeonBestiary, rec: Dictionary, hero: RigActor, keep: float, mps: float) -> bool:
	var hw := hero.global_position
	var me := b.cell_to_world(rec.cell)
	var from := Vector3(me.x - hw.x, 0.0, me.z - hw.z)
	if from.length() < keep and from.length() > 0.05:
		rec.cell = b._move_clamped(rec, Vector3(rec.cell), Vector3(rec.cell) + from.normalized() * mps / b.AI_HZ / b.S)
	b._face(rec, hw)
	return true


## A blow of the hero in `slot` has landed (DungeonFight.land_swing; `res`: the host's word on it): whether it set the body alight.
static func struck(host: Object, slot: int, res: Dictionary, dir: Vector3) -> bool:
	if not (host is Node) or not bool(res.get("hit", false)) or bool(res.get("blocked", false)) or bool(res.get("defeated", false)):
		return false
	var c: Dictionary = ((ThemeData.table(TABLE).get("species", {}) as Dictionary).get(String(res.get("target_kind", "")), {}) as Dictionary).get("catches", {})
	var hero := host.get(&"player_actor") as RigActor
	var world: Variant = host.get(&"world")
	if c.is_empty() or hero == null or not is_instance_valid(world):
		return false
	var light := (world as Object).get(&"light_here") as LightHere
	if light == null or not light.carries(slot):
		return false
	var hand := (host as Node).get_node_or_null(WeHandLight.NODE_NAME) as WeHandLight
	if hand != null and hand.lit != 0 and hand._burns_as != "torch":
		return false                          # (a lantern keeps its flame to itself)
	var sf := SpellField.of(host as Node)
	var id := String(res.get("target_id", ""))
	for row: Dictionary in sf._rows(hero.global_position, NEAR_M):
		if String(row.id) != id or not (row.host is DungeonBestiary):
			continue
		var rec: Dictionary = row.rec
		var now := (row.host as DungeonBestiary).sim_time
		if burns(rec) or now < float(rec.get("caught_till", -1.0)):
			return false
		rec["caught_till"] = now + float(c.again_s)
		if not sf.blow(slot, {"substance": "heat", "form": "blow", "modifiers": [], "intensity_mult": 1.0, "lifetime_mult": 1.0}, id, dir) or not bool(rec.alive):
			return false
		(row.host as DungeonBestiary).spell_stagger(id, REELS_S)          # whatever it was about: it is thrown back, and one sees why
		SpellField._shove(row, dir, float(c.thrown_m))
		WorldAudioBridge.told(host as Node, "dead.kindles", (row.host as DungeonBestiary).cell_to_world(rec.cell) + Vector3.UP)
		return true
	return false


## A body at peace that seeks the light goes to it. True when it went, or hangs there.
static func seeks(b: DungeonBestiary, rec: Dictionary) -> bool:
	var t: Dictionary = of(rec).get("seeks", {})
	if t.is_empty() or b.light_here == null or b.paths == null:
		return false
	var me := b.cell_to_world(rec.cell)
	if b.sim_time >= float(rec.get("lamp_at", -1.0)):
		rec["lamp_at"] = b.sim_time + LOOK_EVERY_S
		var l := b.light_here.brightest_near(me + Vector3(0.0, 1.1, 0.0), float(t.from_m))
		var was: Vector3 = rec.get("lamp", Vector3.INF)
		if l.is_empty():
			rec.erase("lamp")
			rec.erase("lamp_way")
		elif not was.is_finite() or was.distance_to(l.pos as Vector3) > 0.6:
			rec["lamp"] = l.pos
			var under := l.pos as Vector3
			rec["lamp_way"] = {way = b.paths.way(Vector3(rec.cell), b.world_to_cell(Vector3(under.x, me.y, under.z)), b._wide(rec)), i = 0}
	if not rec.has("lamp"):
		return false
	var lamp: Vector3 = rec.lamp
	if Vector2(lamp.x - me.x, lamp.z - me.z).length() > float(t.near_m) and not (rec.lamp_way.way as PackedVector3Array).is_empty():
		b._along(rec, rec.lamp_way, b.AI_WALK_MPS * maxf(float(rec.pace), 1.0) * 0.8)
	else:
		b._face(rec, lamp)
	return true


## Whether one that seeks the light has forgotten the hero: his own is out, he is not at its throat, and another burns.
static func forgets(b: DungeonBestiary, rec: Dictionary, hero: RigActor) -> bool:
	var t: Dictionary = of(rec).get("seeks", {})
	if t.is_empty() or b.light_here == null or hero == null:
		return false
	var hw := hero.global_position + Vector3(0.0, 1.1, 0.0)
	var me := b.cell_to_world(rec.cell) + Vector3(0.0, 1.1, 0.0)
	if float(rec.hurt_t) >= 0.0 or hw.distance_to(me) < 2.5 or b.light_here.light_at(hw) > UNLIT \
			or b.light_here.brightest_near(me, float(t.from_m)).is_empty():
		rec["unlit_s"] = 0.0
		return false
	rec["unlit_s"] = float(rec.get("unlit_s", 0.0)) + 1.0 / b.AI_HZ
	return float(rec.unlit_s) > float(t.lose_s)
