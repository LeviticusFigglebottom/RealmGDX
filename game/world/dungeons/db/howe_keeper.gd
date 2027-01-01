class_name HoweKeeper
extends Node3D
## Berend, who lights the lamps of the Lamplit Howe (composer idea "bearers_fire"). He stands in the room of the horses on the first
## floor, on the way to the stair, by his last lamp; no foe, and he goes nowhere with anybody. His words are talks that own their
## rows (data/quests/talks/howe_berend*.json, TalkScenes of PEOPLE); this is their owner. The king's name is scratched into the
## wall beside his lamp, read with the key: whoever never speaks with him, or finds him gone, still learns it.
##
## What stands of it in the save are tags among the place's own (SiteDungeonSave oneways_opened, "keeper:..."): the same for
## everybody of the journey, and an older journey has no such place.
##   buyer_known(session)        he has owned to the oil (QUESTS: Wilkin's row)
##   oil_paid(session)           whose money buys it now: "", "hero", "marta"
##   light_seen(session)         the light stands in the howe again at night
##   sits_by_the_fire(session)   the king is cut down, and some days have gone by: he is at the Flagon

const HOOP := &"iron"                   # theme-lint: ok (a voxel group of the palette)
const S := 1.0 / 16.0
const PRESET := "made_bearers_fire_1"
const KEY := "howe_berend"
const OWNER := "howe_keeper"
const SCENES := ["howe_berend", "howe_berend_slain", "howe_berend_rest"]
const NODE_NAME := "HoweKeeper"
const TAG := "keeper:"
const WINTER_CP := 36                    # what a season's oil costs him who pays it
const SEASON_DAYS := 90
const FIRE_AFTER_DAYS := 3
const LOOK := {"person_seed": 60413, "lineage_seed": 20817, "role": "commoner", "wealth": "poor", "sex": "m", "age_band": "elder", "stature": 0.92}
const TALKS := &"talk_scenes"            # the session's meta of TalkScenes

var sd: ValleySiteDungeons = null
var slot := 0
var site_id := ""
var plan: Dictionary = {}
var given := ""
var rig: CrowdRig = null
var mark := Vector3.ZERO                 # before the scratched name
var _anim: RigAnimator = null
var _acc := 0.0


## The place as it is mounted: its keeper, or null when this is not his floor or he is no longer in it.
static func make(p_sd: ValleySiteDungeons, p_slot: int, prep: Dictionary, site: Dictionary) -> HoweKeeper:
	var pl: Dictionary = site.get("plan", {})
	if String(pl.get("preset", "")) != PRESET or int(prep.get("level", 0)) != 0:
		return null
	var pieces: Array = (pl.get("mission", {}) as Dictionary).get("set_pieces", [])
	if pieces.is_empty():
		return null
	var n := HoweKeeper.new()
	n.name = NODE_NAME
	n.sd = p_sd
	n.slot = p_slot
	n.plan = pl
	n.site_id = String(site.get("site_id", ""))
	n.given = String(DbBossBook.card(pl, site.get("near", {})).get("given", ""))
	n.set_meta(&"spot", spot(prep, String((pieces[0] as Dictionary).room)))
	return n if not (n.get_meta(&"spot") as Dictionary).is_empty() else null


## Where he stands: {at, wall (cells), into (the way from the wall)}. By a wall of his room, open floor about him, away from its
## doors; the same for the same place.
static func spot(prep: Dictionary, room: String) -> Dictionary:
	var built: Dictionary = prep.get("built", {})
	var cells: Array = (prep.get("room_cells", {}) as Dictionary).get(room, [])
	var rm: Dictionary = (built.get("rooms", {}) as Dictionary).get(room, {})
	if cells.is_empty() or rm.is_empty():
		return {}
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var lo := (rm.lo as Vector3i) - o
	var hi := (rm.hi as Vector3i) - o
	var free := {}
	for c: Vector3i in cells:
		free[c] = true
	var doors: Array = []
	for e: Variant in rm.get("exits", []):
		doors.append(Vector3(e as Vector3i) - Vector3(o))
	var best := {}
	var cost := INF
	for c: Vector3i in cells:
		for d: Array in [[c.x - lo.x, Vector3i(1, 0, 0)], [hi.x - 1 - c.x, Vector3i(-1, 0, 0)], [c.z - lo.z, Vector3i(0, 0, 1)], [hi.z - 1 - c.z, Vector3i(0, 0, -1)]]:
			if int(d[0]) < 14 or int(d[0]) > 24:
				continue
			var into: Vector3i = d[1]
			var side := Vector3i(into.z, 0, into.x)
			var open := true
			for k: Vector3i in [into * 18, into * 10, side * 10, side * -10]:
				open = open and (free.has(c + k) or free.has(c + k + Vector3i.UP) or free.has(c + k + Vector3i.DOWN))
			if not open:
				continue
			var near := INF
			for q: Vector3 in doors:
				near = minf(near, Vector2(q.x - c.x, q.z - c.z).length())
			var v := absf(float(d[0]) - 16.0) * 4.0 + (400.0 if near < 40.0 else 0.0) + Vector2(c.x - (lo.x + hi.x) * 0.5, c.z - (lo.z + hi.z) * 0.5).length() * 0.2
			if v < cost:
				cost = v
				best = {at = c, wall = c - into * int(d[0]), into = into}
	return best


## The place that is his, among those of the journey: "" where it has none.
static func site_of(session: Object) -> String:
	var r: Dictionary = session.get(&"site_dungeon_roster") if session != null and session.get(&"site_dungeon_roster") is Dictionary else {}
	for id: String in (r.get("plans_by_site_id", {}) as Dictionary):
		if String((r.plans_by_site_id[id] as Dictionary).get("preset", "")) == PRESET:
			return id
	return ""


static func _tags(session: Object) -> Array:
	var save := SiteDungeonSave.of(session) if session != null else null
	var id := site_of(session)
	if save == null or id == "":
		return []
	return (save.site_state(id).get("oneways_opened", []) as Array).filter(func(t: Variant) -> bool: return String(t).begins_with(TAG)).map(func(t: Variant) -> String: return String(t).trim_prefix(TAG))


static func buyer_known(session: Object) -> bool:
	return _tags(session).has("told")


## "slain", "rest", or "" while the king is up.
static func ending(session: Object) -> String:
	var save := SiteDungeonSave.of(session) if session != null else null
	var id := site_of(session)
	if save == null or id == "":
		return ""
	if save.boss_end_tags(id).has("rest"):
		return "rest"
	return "slain" if int(save.site_state(id).get("boss_slain", 0)) != 0 else ""


## Whose money it is this season, and "" when nobody's: what was paid lasts SEASON_DAYS; Marta goes on by herself.
static func oil_paid(session: Object) -> String:
	var out := ""
	for t: String in _tags(session):
		if t == "marta":
			return "marta"
		if t.begins_with("paid@") and DbBossEnd.today(session) < int(t.trim_prefix("paid@")) + SEASON_DAYS:
			out = "hero"
	return out


static func light_seen(session: Object) -> bool:
	return ending(session) == "rest" and oil_paid(session) != ""


static func sits_by_the_fire(session: Object) -> bool:
	if ending(session) != "slain":
		return false
	for t: String in _tags(session):
		if t.begins_with("fell@"):
			return DbBossEnd.today(session) >= int(t.trim_prefix("fell@")) + FIRE_AFTER_DAYS
	return false


## The boy of Hollowbone is out from behind his door (DbBarrowRefuge).
static func boy_home(session: Object) -> bool:
	var save := SiteDungeonSave.of(session) if session != null else null
	return save != null and (save.site_state(DbBarrow.site_id_of()).get("oneways_opened", []) as Array).has(DbBarrowRefuge.ID)


static func marta_lives(session: Object) -> bool:
	var deeds: Variant = session.get(&"deeds") if session != null else null
	if not deeds is Object or not (deeds as Object).has_method(&"person_by_key"):
		return false
	var pid := int((deeds as Object).call(&"person_by_key", "marta_quillfeather"))
	var store: Variant = (deeds as Object).get(&"store")
	var all: Variant = (store as Object).get(&"persons") if store is Object else null
	var row: Variant = (all as Dictionary).get(pid) if all is Dictionary and pid > 0 else null
	return row != null and int(row.flags) & preload("res://people/people_enums.gd").P_ALIVE != 0


# ------------------------------------------------------------------ he stands there

func _session() -> Object:
	return sd.world.get(&"session") if sd != null and sd.world != null else null


func _ready() -> void:
	var at: Dictionary = get_meta(&"spot")
	var into := Vector3(at.into as Vector3i)
	var feet := sd._stand_world(slot, at.at as Vector3i)
	mark = feet + Vector3(into.z, 0.0, into.x) * 0.9
	var end := ending(_session())
	if end == "slain" and not _tags(_session()).any(func(t: String) -> bool: return t.begins_with("fell@")):
		_tag("fell@%d" % DbBossEnd.today(_session()))
	if sits_by_the_fire(_session()):
		return                                     # he has gone up; the lamp is out, the name is still on the wall
	var body := Node3D.new()
	body.name = "Berend"
	add_child(body)
	body.global_position = feet
	body.rotation.y = atan2(into.x, into.z)
	_lamp(feet + Vector3(-into.z, 0.0, -into.x) * 0.55 - into * 0.25)
	if sd.world.get(&"build_visuals_enabled"):
		_figure(body)
	_owns(body)


func _lamp(at: Vector3) -> void:
	var l := OmniLight3D.new()
	l.name = "LastLamp"
	l.light_color = Color("ffb361")   # theme-lint: ok (lamp light, as every flame of the place)
	l.light_energy = 1.6
	l.omni_range = 5.0
	l.omni_attenuation = 1.3
	add_child(l)
	l.global_position = at + Vector3(0.0, 0.55, 0.0)
	if not sd.world.get(&"build_visuals_enabled"):
		return
	var b := DbBarrowRefuge._new_builder(Vector3i(8, 10, 8))
	b.box(Vector3i(2, 0, 2), Vector3i(6, 1, 6), HOOP)
	b.box(Vector3i(3, 1, 3), Vector3i(5, 3, 5), HOOP)
	b.box(Vector3i(3, 3, 3), Vector3i(5, 6, 5), &"ember")
	b.box(Vector3i(2, 6, 2), Vector3i(6, 7, 6), HOOP)
	for x: int in [2, 5]:
		for z: int in [2, 5]:
			b.box(Vector3i(x, 1, z), Vector3i(x + 1, 6, z + 1), HOOP)
	var m := MeshInstance3D.new()
	m.name = "Lamp"
	m.mesh = b.volume.build_mesh_merged(Vector2i.ZERO, Vector2i(8, 8), S, Vector3(-4.0, 0.0, -4.0))
	ValleySiteDungeons._dress_mesh(m, sd.world.get(&"dungeon_view"))
	add_child(m)
	m.global_position = at


func _figure(body: Node3D) -> void:
	var person := {person_seed = int(LOOK.person_seed), lineage_seed = int(LOOK.lineage_seed), culture = &"hearthfolk", role = StringName(String(LOOK.role)),
		wealth = StringName(String(LOOK.wealth)), sex = StringName(String(LOOK.sex)), age_band = StringName(String(LOOK.age_band))}
	var d := CrowdRigFactory._describe(person, {culture = &"hearthfolk", wealth = person.wealth, variety = 1.0, gore = "off"})
	var sm := ShaderMaterial.new()
	sm.shader = ResourceLoader.load("res://shaders/voxel.gdshader") as Shader
	var gm := ShaderMaterial.new()
	gm.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader") as Shader
	rig = CrowdRig.from_desc(d["desc"], sm, gm)
	rig.name = "Figure"
	rig.set_meta(&"speaker", "Berend")   # l10n: ok (his name)
	rig.scale = Vector3.ONE * float(LOOK.stature)
	body.add_child(rig)
	_anim = RigAnimator.new(RigWorld.style())
	_anim.on_floor = true


func _process(dt: float) -> void:
	if _anim != null and rig != null and is_instance_valid(rig):
		_anim.speed = 0.0
		_anim.local_vel = Vector3.ZERO
		rig.set_pose(_anim.evaluate(dt))
	_acc += dt
	if _acc > 0.5:
		_acc = 0.0
		_turn_of_things()


# ------------------------------------------------------------------ the talk

func _talks() -> Object:
	var s := _session()
	return s.get_meta(TALKS) as Object if s != null and s.has_meta(TALKS) else null


func _me() -> int:
	var v: Node = sd.world.get_parent() if sd != null and sd.world != null else null
	return int(v.get(&"local_slot")) if v != null and v.get(&"local_slot") != null else 0


func _owns(body: Node3D) -> void:
	var t := _talks()
	if t == null:
		return
	t.call(&"own", OWNER, self)
	t.call(&"place_person", _me(), KEY, "Berend", body, {"rig": rig, "reach_m": 2.5})   # l10n: ok (his name)
	_turn_of_things()


## The talk that has had its day gives way: of the king who is up when he is down, of the oil once it is paid for; and when a
## season's oil is burnt he asks again.
func _turn_of_things() -> void:
	var t := _talks()
	if t == null:
		return
	var end := ending(_session())
	var now := String(t.call(&"running", _me(), KEY))
	if now == SCENES[0] and end != "" or now == SCENES[1] and end != "slain" or now == SCENES[2] and (end != "rest" or oil_paid(_session()) != ""):
		t.call(&"finish", _me(), now)
	if end == "rest" and oil_paid(_session()) == "" and _tags(_session()).any(func(q: String) -> bool: return q.begins_with("paid@") or q == "nobody"):
		t.call(&"keep_row", _me(), KEY, "oil", words("oil"), SCENES[2], "start")
	elif end == "rest" and oil_paid(_session()) != "":
		t.call(&"drop_row", _me(), "oil")


func _exit_tree() -> void:
	var t := _talks()
	if t != null:
		t.call(&"remove_person", _me(), KEY)


func talk_fact(pslot: int, fact: StringName, _person: String) -> Variant:
	var s := _session()
	var tags := _tags(s)
	match fact:
		&"given": return given
		&"still_up": return ending(s) == ""
		&"slain": return ending(s) == "slain"
		&"rested": return ending(s) == "rest"
		&"paid": return oil_paid(s) != ""
		&"price": return WINTER_CP
		&"can_pay": return DbBossEnd.purse(s, pslot) >= WINTER_CP
		&"oil_known": return boy_home(s)          # whoever let the boy out has heard from him whose oil it was
		&"oil_told": return tags.has("told")
		&"boy_home": return boy_home(s)
		&"marta_lives": return marta_lives(s)
	return null


func talk_act(pslot: int, act: StringName, _person: String) -> Dictionary:
	match act:
		&"told_oil":
			_tag("told", pslot)
		&"teach":
			_learn(pslot)
		&"pay":
			if DbBossEnd.purse(_session(), pslot) < WINTER_CP or oil_paid(_session()) != "":
				return {"ok": false, "to": "", "says": []}
			DbBossEnd._move_coin(_session(), pslot, -WINTER_CP)
			_tag("paid@%d" % DbBossEnd.today(_session()), pslot)
		&"ask_marta":
			_tag("marta", pslot)
		&"nobody":
			_tag("nobody", pslot)
	return {"ok": true, "to": "", "says": []}


func _tag(t: String, pslot := -1) -> void:
	var s := _session()
	if s != null and s.has_method(&"submit_sim_command"):
		s.call(&"submit_sim_command", pslot if pslot >= 0 else _me(), &"site_dungeon_progress", {site_id = site_id, action = "open_oneway", arg = TAG + t})


func _learn(pslot: int) -> void:
	var s := _session()
	if s != null and s.has_method(&"submit_sim_command"):
		s.call(&"submit_sim_command", pslot, &"site_dungeon_progress", {site_id = site_id, action = "boss_learn", arg = "keeper"})


# ------------------------------------------------------------------ the name on the wall

func words(which: String) -> String:
	return SitePreset.word(plan, "keeper_" + which).replace("{given}", given)


func read_the_wall(pslot: int) -> String:
	_learn(pslot)
	return words("wall")
