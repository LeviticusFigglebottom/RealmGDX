class_name DoorWords
extends RefCounted
## What a shut door below ground says to whoever tries it, when a riddle holds what opens it (owner, 29 December: "the puzzles, I
## think I solved by accident or weren't really well explained"). It is said when he tries, never when he only looks, and never the answer.
##   the first time     as ever: it is locked, the key is somewhere below. If the riddle stands in another room, which room that is
##   he comes back      a riddle in this very room is named too: the first link was his to find
##   a third time       nothing solved since: which of its things nobody has put a hand to yet
## Coming back is having gone AWAY_M from it. Something solved in the place begins the count anew. Kept with the level that stands, per
## player slot; nothing of it is saved.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const AWAY_M := 6.0
const NAMED := 3                            # so many untouched things are named, no more

static var planted_mute := false            # tests: as it was, the same line every time
static var planted_wrong := false           # tests: the door names some other riddle's room


## He used point `point_id` of slot `slot`, standing in `room`, and it gave `res`. The words for it, "" to leave what was to be said.
static func tried(sd: ValleySiteDungeons, slot: int, point_id: String, who: int, room: String, at: Vector3, res: Dictionary) -> String:
	if planted_mute or bool(res.get("ok", false)) or not sd.slots.has(slot) or not point_id.get_slice(":", 0) in ["lock", "key", "reward"]:
		return ""
	var st: Dictionary = sd.slots[slot]
	var save := ValleySiteDungeons.save_of(sd.world.get(&"session"))
	var pz := riddle_of(st.plan, point_id)
	if pz.is_empty() or save == null or save.is_puzzle_solved(String(st.site_id), String(pz.id)):
		return ""
	var visits := _visit(st, "%d|%s" % [who, point_id], at, (save.site_state(String(st.site_id)).get("puzzles_solved", []) as Array).size())
	var works: Object = sd.puzzle_stage(slot)
	var left := PackedStringArray()
	if works != null and works.has_method(&"untouched"):  # signal_fit: ok (SitePuzzleStage has it from claude/prod-dungeons-r29 on, which joins with this batch)
		left = works.call(&"untouched", String(pz.id))
	return words(st.plan, pz, room, visits, left, String(res.get("text", "")))


## The riddle that holds what opens `point_id`, {} for none.
static func riddle_of(plan: Dictionary, point_id: String) -> Dictionary:
	var kind := "reward" if point_id.begins_with("reward:") else "key"
	var pid := SiteLive.guard_of(plan, kind, point_id.get_slice(":", 1))
	if pid == "":
		return {}
	if planted_wrong:
		for pz: Dictionary in (SiteLive.site(plan).puzzles as Dictionary).get("puzzles", []):
			if SiteDungeonStory.room_label(plan, String(pz.room)) != SiteDungeonStory.room_label(plan, String(SiteLive.puzzle_of(plan, pid).room)):
				return pz
	return SiteLive.puzzle_of(plan, pid)


## `base`: what the door says by itself. `left`: what nobody has tried, in words.
static func words(plan: Dictionary, pz: Dictionary, room: String, visits: int, left: PackedStringArray, base: String) -> String:
	var here := String(pz.room) == room
	var out: Array[String] = []
	if here and visits >= 2:
		out.append(ScreenWords.w("valley.door_words.worked_here"))
	elif not here:
		out.append(ScreenWords.w("valley.door_words.worked_there", {"room": SiteDungeonStory.room_label(plan, String(pz.room))}))
	if out.is_empty():
		return ""
	if base != "" and not here:
		out.push_front(base)
	if visits >= 3 and not left.is_empty():
		out.append(ScreenWords.w("valley.door_words.untouched", {"things": _list(left)}))
	return " ".join(out)


static func _list(left: PackedStringArray) -> String:
	var some := left.slice(0, NAMED)
	return some[0] if some.size() == 1 else ScreenWords.w("valley.door_words.or", {"first": ", ".join(some.slice(0, -1)), "last": some[-1]})


## The how manieth visit this is, counted in `st`.
static func _visit(st: Dictionary, key: String, at: Vector3, solved: int) -> int:
	var all: Dictionary = st.get_or_add("door_tries", {})
	var v: Dictionary = all.get(key, {})
	if v.is_empty() or int(v.solved) != solved:
		v = {"n": 0, "solved": solved, "away": true}
	if bool(v.away):
		v.n = int(v.n) + 1
	v.away = false
	v.at = at
	all[key] = v
	return int(v.n)


## Four times a second below ground: whose door he has walked away from.
static func tick(st: Dictionary, who: int, at: Vector3) -> void:
	for key: String in (st.get("door_tries", {}) as Dictionary):
		var v: Dictionary = st.door_tries[key]
		if key.begins_with("%d|" % who) and (v.at as Vector3).distance_to(at) > AWAY_M:
			v.away = true


## The prompt of a riddle's thing with the state no eye can tell behind it ("Put it on the pan. The left pan is heavier by 3.").
static func with_state(works: Object, id: String, prompt: String) -> String:
	if prompt == "" or works == null or not works.has_method(&"state_word"):
		return prompt
	var state := String(works.call(&"state_word", id))
	return prompt if state == "" or prompt.contains(state.trim_suffix(".")) else "%s %s" % [prompt if prompt[-1] in ".!?:" else prompt + ".", state]
