extends SceneTree
## Cloud SK magic (QA, ROWS_3 V72): a newcomer with his first staff has Flame, Tide and Storm under his fingers. From New
## Journey as a swordsman, by the physical keys (InputEventKey, not actions: the action hid that Tab opened the photo mode).
## A help, said here: 200 coppers.
##   FS0  he begins with no staff and no spell on the quick keys
##   FS1  the staff is bought at the writing table; in the hand, the three spells lie on free quick keys, each once
##   FS2  Tab steps to the next spell, and no photo mode opens
##   FS3  the number of a spell readies that spell
##   FS4  a key he clears stays clear, staff in hand, and after quick save and quick load
## Planted: SK_STAFF_FAULT=lay says he has had them already: FS1 fails; =tab gives photo mode Tab again: FS2 fails.
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_first_staff.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(500)])


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("sk_magic_first_staff: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 5 else 0)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await J.frames(self, 3)


## cell -> what lies there ("" for a thing or nothing): the spells' names.
func _laid() -> Dictionary:
	var out := {}
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		var e: Dictionary = v.valley_gear.gear.quick(c)
		if String(e.get("kind", "")) == "spell":
			out[c] = String(e["name"])
	return out


func _run() -> void:
	var fault := OS.get_environment("SK_STAFF_FAULT")
	var j: Dictionary = await J.begin(self, "sk_magic_first_staff", "blade")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("FS0", false, "New Journey boots the valley", j.get("error", ""))
		await _end(j)
		return
	await J.frames(self, 10)
	var slot := v.local_slot
	var c := ValleyMagicLife.craft(v)
	_gate("FS0", v.valley_gear.gear.spells().is_empty() and _laid().is_empty(), "a swordsman begins with no staff and no spell", _laid())
	if fault == "lay":
		c._st(slot)["laid"] = true
	if fault == "tab":
		var e := InputEventKey.new()
		e.keycode = KEY_TAB
		InputMap.action_add_event(&"debug_freecam_toggle", e)

	J.grant(v, 0, 200, [], [])
	await J.open_place(self, v, "table")
	var bought := await J.click(self, v, "staff")
	ValleyMagicLife.of(v).close_card()
	var held := await J.staff(self, v)
	await J.frames(self, 6)
	var laid := _laid()
	var names := laid.values()
	names.sort()
	_gate("FS1", bought and held and names == ["Flame", "Storm", "Tide"], "the first staff in his hand lays the three spells on free quick keys", laid)

	var sp := v._valley_spells()
	var was := String(sp.spell_of(slot).name)
	await _key(KEY_TAB)
	var now := String(sp.spell_of(slot).name)
	var photo: bool = v.hud_orchestrator.is_photo_mode_open()
	_gate("FS2", now != was and not photo, "Tab steps to the next spell, and opens no photo mode", "%s -> %s, photo %s" % [was, now, photo])
	if photo:
		v.hud_orchestrator.exit_photo_mode()

	var right := not laid.is_empty()
	for cell: int in laid:
		await _key((KEY_0 + cell) as Key)
		right = right and String(sp.spell_of(slot).name) == laid[cell]
	_gate("FS3", right, "the number of a spell readies it", laid)

	var storm: int = laid.find_key("Storm") if laid.values().has("Storm") else 7
	v.valley_gear.gear.set_quick(storm, {})
	await J.frames(self, 10)
	var cleared := not _laid().values().has("Storm")
	await J.press(self, &"quick_save")
	await J.frames(self, 30)
	await J.press(self, &"quick_load")
	await J.frames(self, 60)
	await J.staff(self, v)
	await J.frames(self, 10)
	_gate("FS4", cleared and not _laid().values().has("Storm") and _laid().size() == 2, "a key he clears stays clear, over a load too", _laid())
	await _end(j)
