extends RefCounted
## What the hero keeps in mind of a riddle whose answer is cut in another room of the place, so that nobody walks back to read
## it again (the owner's playtest, 29 December: "go back and forth and read random things in different rooms").
##   line    he comes up to the riddle and has read some of it elsewhere: those words, once each time he comes
##   mark    he has read the riddle's own sign, and a stone (or the key) it speaks of is on this floor and unread: where it is, for
##           the compass, until he has it
## Read from the riddles themselves (SitePuzzleStage); only which signs he has looked at is kept, with the level that stands.
## Per player slot; no singletons.

const NEAR_M := 4.5
const GONE_M := 8.0

static var planted_forgets := false        # tests: as it was, nothing said and nothing marked
static var planted_at_once := false        # tests: said at once, fight or no fight


static func _stage(lv: Node, slot: int) -> SitePuzzleStage:
	var w := lv.get(&"world") as ValleyWorld
	return w.site_dungeons.puzzle_stage(slot) if w != null and w.site_dungeons != null and slot > 0 else null


## Four times a second below ground (LivingValley.site_dungeon_room_tick).
static func tick(lv: Node, slot: int) -> void:
	var st := _stage(lv, slot)
	var hud: Variant = lv.get(&"hud")
	if st == null or not is_instance_valid(hud):
		return
	var told := due(st, int(lv.get(&"local_slot")), (lv.get(&"player_actor") as Node3D).global_position, bool((hud as Object).call(&"free_to_say")))
	if told != "":
		(hud as Object).call(&"show_toast", told)


## `line`, held back until the HUD is `free` (the fight over, the room's name read), then once. Away from the riddle or with it solved
## it is let go.
static func due(st: SitePuzzleStage, who: int, at: Vector3, free: bool) -> String:
	var held: Dictionary = st.get_meta(&"riddles_due", {})
	var said := line(st, who, at)
	if planted_at_once:
		return said
	if said != "":
		held[who] = said
	var by: Dictionary = st.get_meta(&"riddles_by", {})
	var here := by.keys().any(func(k: String) -> bool: return k.begins_with("%d|" % who) and not bool(st.state_of(k.get_slice("|", 1)).solved))
	var out := String(held.get(who, "")) if free and here else ""
	if out != "" or not here:
		held.erase(who)
	st.set_meta(&"riddles_due", held)
	return out


## Thing `id` ("<riddle>/<piece>", as nearest_use names it) was worked by player `who`: its sign is a look at the riddle.
static func looked(st: SitePuzzleStage, id: String, who: int) -> void:
	if st != null and id.trim_prefix("h|").ends_with("/sign"):
		var asked: Dictionary = st.get_meta(&"riddles_asked", {})
		asked["%d|%s" % [who, id.trim_prefix("h|").get_slice("/", 0)]] = true
		st.set_meta(&"riddles_asked", asked)


## What he has read elsewhere of the riddle he has just come up to; "" when there is nothing, or it was said this time already.
static func line(st: SitePuzzleStage, who: int, at: Vector3) -> String:
	if planted_forgets:
		return ""
	var by: Dictionary = st.get_meta(&"riddles_by", {})
	var out := ""
	for w: Dictionary in st.works:
		var pid := String(w.id)
		var key := "%d|%s" % [who, pid]
		if not st.has_puzzle(pid) or not st.has_thing(pid, "sign"):
			continue
		var d := st.thing_at(pid, "sign").distance_to(at)
		if d > GONE_M:
			by.erase(key)
		elif d <= NEAR_M and not by.has(key) and not bool(st.state_of(pid).solved):
			by[key] = true
			var words: Array[String] = []
			var pz: Dictionary = w.pz
			for i in (pz.clues as Array).size():
				if String(pz.clues[i].room) != String(pz.room) and _has(st, who, "%s/clue%d" % [pid, i]):
					words.append(SitePuzzles.clue_line(st.plan, pz.clues[i]))
			if out == "" and not words.is_empty():
				out = "%s %s" % [st.say("say", "known"), " ".join(words)]
	st.set_meta(&"riddles_by", by)
	return out


## The nearest unread stone (or hanging key) of a riddle whose sign he has read, on this floor. Vector3.INF for none.
static func mark(st: SitePuzzleStage, who: int, at: Vector3) -> Vector3:
	var asked: Dictionary = st.get_meta(&"riddles_asked", {})
	var best := Vector3.INF
	if planted_forgets or asked.is_empty():
		return best
	for id: String in st.far_things():
		var ref := id.trim_prefix("thing:")
		var pid := ref.get_slice("/", 0)
		if not asked.has("%d|%s" % [who, pid]) or bool(st.state_of(pid).solved) or _has(st, who, ref):
			continue
		var p := st.thing_at(pid, ref.get_slice("/", 1))
		if p != Vector3.INF and p.distance_squared_to(at) < best.distance_squared_to(at):
			best = p
	return best


## The same for the compass: {title, pos} as QuestGoal.pin gives it, {} for none.
static func pin(lv: Node, who: int) -> Dictionary:
	var at := (lv.get(&"player_actor") as Node3D).global_position
	var st := _stage(lv, ValleyWorld.dungeon_slot_at(at))
	var p := mark(st, who, at) if st != null else Vector3.INF
	return {"id": -1, "title": "", "pos": p, "leads": true} if p != Vector3.INF else {}


static func _has(st: SitePuzzleStage, who: int, clue: String) -> bool:
	var save := ValleySiteDungeons.save_of(st.sd.world.get(&"session"))
	return save != null and save.has_read(who, st.site_id, clue)
