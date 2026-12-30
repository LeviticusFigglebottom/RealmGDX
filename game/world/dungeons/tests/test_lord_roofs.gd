extends SceneTree
## A lord's raised blow and the roof over him (LordShow.under_roof, DungeonBestiary.roof_over), in every hall a plan may give
## him: each boss's kinds of place (data/dungeons/db/bosses.json) at tiers TIERS, his room as SiteDungeonBuilder builds it, he
## stands on a grid of the floor a man can reach and turns four ways.
##   LR1  the shape he strikes in goes under the roof there, or no shape of his does and it is the lowest he has
##   LR2  the hall is as high as he strikes: the blow he raises (PARRY) goes under the roof over MOST of the fighting floor
##        (the circle of `arena.boss_clear_m`, data/dungeons/db/bosses.json, about the middle of his room)
##   LR3  a plain blow does too, so a phase keeps one to parry, one to guard and one to step away from
## Planted: without the choice his raised blow goes through some roof; a hall with its roof let down to 3 m fails LR2.
## godot --headless --path game --script res://world/dungeons/tests/test_lord_roofs.gd [-- --kinds a,b]

const TIERS := [2, 3, 5]
const MOST := 0.95
## The heart of a blight stands by its wall, as high as two men, and no blow goes through it: whoever faces it there has it before him, not
## the roof over him (looked at place by place, 30 December: the roof is 5.2 m).
const STANDS := {"blight": 0.85}
const STEP := 12                       # voxels between the places he is tried on

var _pass := 0
var _fail := 0
var _mutex := Mutex.new()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if ok else "FAIL", id, what])
	_pass += int(ok)
	_fail += int(not ok)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## The roof over the floor of the boss's room of this plan: one height for each place and way to turn; `let_down`: the roof
## at this height at the most (metres).
static func roofs_of(plan: Dictionary, clear_m: float, let_down := INF) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var pk := DbBossBook.boss_pack(plan)
	if pk.is_empty():
		return out
	var lv := int(pk.get("level", 0))
	var built := SiteDungeonBuilder.build_level(plan, lv)
	var w := SiteDungeonWalk.lint(built, plan, lv, {keep_reach = true})
	var reach: Dictionary = w.get("reach", {})
	var room: Dictionary = (built.rooms as Dictionary).get(String(pk.get("room", built.get("hero_room", ""))), {})
	if room.is_empty():
		return out
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var lo := (room.lo as Vector3i) - o
	var hi := (room.hi as Vector3i) - o
	var fy := int(room.get("floor_y", (room.lo as Vector3i).y)) - o.y
	var mid := Vector2(lo.x + hi.x, lo.z + hi.z) * 0.5
	for z in range(lo.z + 8, hi.z - 8, STEP):
		for x in range(lo.x + 8, hi.x - 8, STEP):
			if Vector2(x, z).distance_to(mid) * DungeonBestiary.S > clear_m * 0.5:
				continue
			for dy in range(-3, 12):
				var c := Vector3i(x, fy + dy, z)
				if reach.has(c):
					for q in 4:
						out.append(minf(let_down, DungeonBestiary.roof_over(built.volume as VoxelVolume, c, float(q) * PI * 0.5, 1.6)))
					break
	return out


## [share of the places where the shape he strikes in goes under the roof (or is his lowest), share where the raised blow fits,
## share where a plain one fits, how many he would strike through the roof without the choice]
static func judge(spec: Dictionary, roofs: PackedFloat32Array) -> Array:
	var under := 0
	var raised := 0
	var plain := 0
	var through := 0
	var low := minf(LordShow.blow_height(spec, "", false, 1.0), LordShow.blow_height(spec, "sweep", false, 1.0))
	for roof in roofs:
		var good := true
		for shape: Array in [["heavy", false], ["heavy", true], ["sweep", false], ["gaze", false], ["", false]]:
			var got := LordShow.under_roof(spec, String(shape[0]), bool(shape[1]), 1.0, roof)
			var lies := bool(shape[1]) and got == String(shape[0])
			var h := LordShow.blow_height(spec, got, lies, 1.0)
			good = good and (h <= roof or h <= low + 0.01)
		under += int(good)
		raised += int(LordShow.blow_height(spec, "heavy", false, 1.0) + LordShow.ROOF_GAP_M <= roof)
		plain += int(LordShow.blow_height(spec, "", false, 1.0) + LordShow.ROOF_GAP_M <= roof)
		through += int(LordShow.blow_height(spec, "heavy", false, 1.0) > roof)
	var n := maxf(1.0, float(roofs.size()))
	return [float(under) / n, float(raised) / n, float(plain) / n, through]


## A place of a new journey (LordHalls.fits): of an older one the halls stay as they were, and there a lord goes by the roof he has (LR1).
static func _record(kind: String, tier: int) -> Dictionary:
	return SiteDungeonRecord.from_dict({site_id = "roof_%s_%d" % [kind, tier], seed = 4000 + tier * 131, kind = kind, tier = tier}).merged({"fits": true}, true)


func _run() -> void:
	print("== test_lord_roofs ==")
	var args := OS.get_cmdline_user_args()
	var at := args.find("--kinds")
	var only: PackedStringArray = args[at + 1].split(",") if at >= 0 else PackedStringArray()
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	SiteDungeonBuilder.species_family("")
	var lords := {}                         # kind -> [body]
	for def: Dictionary in DbBossBook.data().get("bosses", []):
		var body := String(def.get("body", "boss_" + String(def.id)))
		if CreatureLibrary.has(body) and LordShow.is_lord(CreatureLibrary.spec_of(body)):
			for kind: Variant in def.get("kinds", []):
				if only.is_empty() or only.has(String(kind)):
					lords.get_or_add(String(kind), []).append(body)
	var clear_m := float((DbBossBook.rules().get("arena", {}) as Dictionary).get("boss_clear_m", 12.0))
	var jobs: Array = []
	for kind: String in lords:
		for tier: int in TIERS:
			jobs.append([kind, tier, SiteDungeonPlanner.plan(_record(kind, tier), knobs)])
	var got := {}
	var grp := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var r := roofs_of(jobs[j][2] as Dictionary, clear_m)
		_mutex.lock()
		got[j] = r
		_mutex.unlock(), jobs.size(), 4, true, "lords' roofs")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	var through := 0
	var asked := 0
	for j in jobs.size():
		var kind := String(jobs[j][0])
		var roofs := got[j] as PackedFloat32Array
		if roofs.is_empty():
			print("     %s tier %d: no boss's room" % [kind, jobs[j][1]])
			continue
		var sorted := roofs.duplicate()
		sorted.sort()
		print("     %s tier %d: %d places, roof %.1f / %.1f / %.1f m (lowest, middle, highest)" % [kind, jobs[j][1], roofs.size() / 4, sorted[0], sorted[sorted.size() / 2], sorted[-1]])
		for body: String in lords[kind]:
			var r := judge(CreatureLibrary.spec_of(body), roofs)
			asked += 1
			through += int(r[3])
			var who := "%s in %s tier %d" % [body, kind, jobs[j][1]]
			_ok("LR1", float(r[0]) >= 0.999, "%s: under the roof in %.0f of a hundred" % [who, float(r[0]) * 100.0])
			_ok("LR2", float(r[1]) >= float(STANDS.get(kind, MOST)), "%s: room to raise it in %.0f" % [who, float(r[1]) * 100.0])
			_ok("LR3", float(r[2]) >= float(STANDS.get(kind, MOST)), "%s: a plain blow in %.0f" % [who, float(r[2]) * 100.0])
	_ok("LR0", asked > 0, "%d halls asked for their lords" % asked)
	_ok("LR0", through > 0, "planted: without the choice he strikes through the roof in %d places" % through)
	var flat := PackedFloat32Array()
	flat.resize(40)
	flat.fill(3.0)
	var bad := judge(CreatureLibrary.spec_of("boss_pillar_troll"), flat)
	_ok("LR0", float(bad[1]) < MOST and float(bad[0]) >= 0.999, "planted: a roof at 3 m has no room for the troll's pillar, and he strikes low")
	print("LORD ROOFS: %d checks, %d failed" % [_pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)
