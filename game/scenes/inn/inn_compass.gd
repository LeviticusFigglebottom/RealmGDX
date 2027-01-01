extends Control
## The valley's compass inside the Sunken Flagon, for one who came in by its door: the quest he follows leads to Marta,
## or to whoever in here it asks for, else to the way out. Nothing without a journey (`--scene inn`) and nothing with
## gameplay.quest_marks off. One-line hook: InnCompass.tick(self, way out) in InnEvening._process.

const NAME := "InnCompass"
const HudT := preload("res://scenes/valley/valley_hud.gd")
const QuestGoal := preload("res://quests/quest_goal.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")
const Where := preload("res://quests/quest_where.gd")
const INSIDE_STEPS := ["flagon", "ask", "home"]      # WilkinLine: the steps that are Marta's

static var planted_marta_only := false      # tests: as it was, every errand leads out of the door
var ribbon: HudT._CompassRibbon
var goal := {}                         # {pos, person}, {} for none
var door := Vector3.ZERO               # the way out
var _next_ms := 0


static func tick(inn: Node, way_out: Vector3) -> void:
	var root: Node = (inn.get(&"hud") as Object).get(&"_root") if is_instance_valid(inn.get(&"hud")) else null
	if root == null:
		return
	var n := root.get_node_or_null(NAME)
	if n == null:
		n = load("res://scenes/inn/inn_compass.gd").new()
		n.name = NAME
		root.add_child(n)
	n.set(&"door", way_out)
	n.call(&"look", inn)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon = HudT._CompassRibbon.new()
	add_child(ribbon)


func look(inn: Node) -> void:
	var pc: Variant = inn.get(&"pc")
	var cross: Variant = (inn.get(&"hud") as Object).get(&"_cross")
	visible = is_instance_valid(pc) and cross is Control and (cross as Control).visible
	if not visible:
		return
	var s := minf(get_viewport_rect().size.x / 1920.0, get_viewport_rect().size.y / 1080.0)
	if not is_equal_approx(ribbon._s, s):
		ribbon.apply(s, Art.ink("hud_iron"), ribbon._gilt)
	position = Vector2((get_viewport_rect().size.x - ribbon.size.x) * 0.5, 40.0 * s)
	if Time.get_ticks_msec() >= _next_ms:
		_next_ms = Time.get_ticks_msec() + 100
		goal = where(inn, door)
	var at: Vector3 = ((pc as Object).get(&"actor") as Node3D).global_position
	var mark := {}
	if not goal.is_empty():
		var d := (goal["pos"] as Vector3) - at
		mark = {"bearing": HudT.compass_bearing(d), "dist_m": Vector2(d.x, d.z).length(), "level": 0 if absf(d.y) < HudT.LEVEL_M else int(signf(d.y))}
	ribbon.set_goals(mark, {})
	ribbon.set_heading(float((pc as Object).get(&"cam_yaw")), [])


## Where the followed quest leads from in here.
static func where(inn: Node, way_out: Vector3) -> Dictionary:
	if not bool(inn.call(&"is_interior")):
		return {}
	var slot := int(inn.get(&"local_slot"))
	var launcher := FlagonDoor.launcher_of(inn)
	var valley: Variant = launcher.get(&"_parked_valley") if launcher != null else null
	var step := ""
	var asked: Array = []
	if valley is Node and is_instance_valid(valley):
		var ps: Variant = (valley as Node).get(&"prefs_store")
		if ps is ClientPrefsStore and not bool((ps as ClientPrefsStore).get_pref(slot, HudT.QUEST_MARKS_PREF)):
			return {}
		var e := QuestGoal.tracked(valley, slot)
		if e.is_empty():
			return {}
		var o := (valley as Node).get_node_or_null(ValleyOrientation.NODE_NAME) as ValleyOrientation
		step = o.current_step_id(slot) if o != null and String(e["quest_id"]).begins_with(LineT.QUEST_PREFIX) else ""
		for key: String in ([] if planted_marta_only else Where.people(valley, slot, e)):      # an errand's next word is with somebody who sits in here
			if ValleyErrandTalk.INN_VALLEY_KEYS.values().has(key):
				asked.append(String(ValleyErrandTalk.INN_VALLEY_KEYS.find_key(key)))
	else:                                   # the valley was written away at the door: the step is read from what was written
		step = OrientationInteriorCard.step(inn)
		if step == "":
			return {}
	for key: String in (["marta"] if step in INSIDE_STEPS else asked):
		var b: Object = inn.get(&"bubble")
		var who: Variant = (b.get(&"npcs") as Dictionary).get(int((b.get(&"store") as Object).call(&"person_by_key", StringName(key))))
		if who is Node3D and is_instance_valid(who) and (who as Node3D).is_inside_tree():
			return {"pos": (who as Node3D).global_position, "person": true}
	return {"pos": way_out, "person": false}
