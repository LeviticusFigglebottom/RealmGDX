extends SceneTree
## The whole of a mod's stay in one journey: the example mod (tools/mod_lint/examples/heathland_kit) is met in a new world,
## saved, taken out, lived without, and put back. docs/MODDING.md "From a copy to a world and back" is this walk in words.
##
## Four parts, each a start of the game of its own (a child process), so that the mod is turned on and off as a player does it:
## by the list in the mods folder, read once when the game starts. No cache is dropped by hand and no country switch is set:
## the country is the one every new journey has.
##   play   the mod is on. Title, New Journey, the mod's own realm, Begin
##     PW1  he walks on the mod's land: the ground is it, the name on the screen is one of its names
##     PW2  the mod's beast is there, alive, with its own body; it comes for him, his blade meets it under its name, it falls
##     PW3  a mouth of the mod's kind of dungeon: the prompt names it, the key takes him in, the place names it again
##     PW4  three of its errands are taken from the board, one is done and paid with a thing and a spell of the mod's; the game is
##          saved on the heath, and once more down in the cutting
##   off    the mod is out. Continue
##     PW5  the journey opens and the screen says which mod is off and what went with it
##     PW6  no beast, bed, kind of dungeon, errand or spell of it is left; where its land lay the ground is in its neighbour's
##          looks; its open errands wait, with words, and what he was given is still his
##     PW7  it saves, and that save opens; the save made down in the cutting opens too, in a place of the game's own
##   fresh  a new journey with the mod out shows nothing of it and says nothing of it, nor does its save
##   on     the mod is back: the same save has it all again, and the errand can be handed in
## Each check has its planted fault beside it ("planted"): the same question where the answer must be no.
##
## What is a player's command and what is not: the title's, New Journey's and the board's buttons are pressed as a click presses
## them; E, F5, F9 and the blade are input events; walking is a step a frame along the ground (tests/townlife/town_drive.gd).
## He is SET DOWN near the heath, the mouth and the board: the way there on foot is not walked here. His health is kept up in the
## fight. The timber is bought by the market's own order, without the way to the stall. Coming up from the
## cutting is the key at the way out; should it fail he is set down at the mouth.
## The parts themselves are pack_whole_parts.gd; this file loads nothing of the game, so that no two games are held at once.
##   godot --headless --path game --script res://tests/modkit/test_pack_whole_e2e.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const PACK := "heathland_kit"
const PARTS := "res://tests/modkit/pack_whole_parts.gd"

var u: Object


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	u = U.new("pack_whole_e2e")
	var mods := OS.get_user_data_dir().path_join("whole_mods")
	_copy_tree(ProjectSettings.globalize_path("res://").path_join("../tools/mod_lint/examples").path_join(PACK).simplify_path(), mods.path_join(PACK))
	OS.set_environment("REALM_MODS_DIR", mods)
	OS.set_environment("REALM_NO_MODS", "")
	for step: Array in [["play", [PACK]], ["off", []], ["fresh", []], ["on", [PACK]]]:
		var f := FileAccess.open(mods.path_join("enabled.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify({"format": "realm-pack-enabled/1", "enabled": step[1]}))
		f.close()
		var out: Array = []
		var t0 := Time.get_ticks_msec()
		var rc := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", PARTS, "--", "part=" + String(step[0])], out, true)
		print(String(out[0]))
		u.check(rc == 0 and String(out[0]).contains("TEST pack_whole_%s PASS" % step[0]) and not String(out[0]).contains("SCRIPT ERROR"),
			"part %s, a start of its own with %s: ends with %d after %d s" % [step[0], "the mod on" if not (step[1] as Array).is_empty() else "the mod off", rc, (Time.get_ticks_msec() - t0) / 1000])
		if rc != 0 and step[0] == "play":
			break                             # nothing was saved that the others could open
	quit(u.finish())


func _copy_tree(src: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for f: String in DirAccess.get_files_at(src):
		DirAccess.copy_absolute(src.path_join(f), dst.path_join(f))
	for s: String in DirAccess.get_directories_at(src):
		_copy_tree(src.path_join(s), dst.path_join(s))
