extends SceneTree
## B9 fixture generator, run INSIDE a checkout of tag playtest-2026-12-18 (copied to res://_b9_gen.gd, then removed).
## Writes the save and preferences a player of that build had on disk, through that build's own code:
##   ValleySession.save_valley (what autosave / quick save call) and ClientPrefsStore.save_slot / save_host.
## Args: -- --out=<dir>   For another tag, replace the date throughout this copy; the test lists the tags (PLAYTESTS).
const SEED := 4242

func _initialize() -> void:
	call_deferred(&"_run")

func _run() -> void:
	var out := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var s := ValleySession.new()
	var b := s.boot({"seed": SEED, "player_slots": [0], "jump_in_year": 1, "config_overrides": {"world.size": "small"}})
	if not bool(b.get("ok", false)):
		printerr("boot failed: %s" % String(b.get("error", "")))
		quit(1)
		return
	var dl := s.deeds
	dl.join_slot(0, "Fixture Wayfarer", "a grey cloak")
	var bd := s.quest_board
	bd.on_sync({})
	var accepted: Array = []
	for n: Dictionary in bd.notices(0):
		if not bool(n.accepted):
			bd.accept(0, String(n.quest_id))
			accepted.append(String(n.quest_id))
	dl.advance_days(2)
	dl.advance_to_hour(11)
	s.ensure_hub_models(0, "Fixture Wayfarer")
	var path := out.path_join("playtest-2026-12-18_valley_f3.rlmsav")
	var sv := s.save_valley(path, {}, {})
	var env := SaveGame.validate_file(path)
	var hdr: Dictionary = (env.get("envelope", {}) as Dictionary).get("header", {})
	var expect := {
		"source_tag": "playtest-2026-12-18",
		"seed": SEED, "boot": {"jump_in_year": 1, "config_overrides": {"world.size": "small"}},
		"chunks": sv.get("chunks", []),
		"chronicle_tick": dl.chronicle_tick(),
		"chronicle_hash": String(s.chronicle.call(&"state_hash")) if s.chronicle != null else "",
		"people_hash": str(int(dl.store.state_hash())) if dl.store != null else "0",
		"accepted_quests": accepted,
		"format_version": int((env.get("envelope", {}) as Dictionary).get("format_version", 0)),
		"game_build": String(hdr.get("game_build", "")),
	}
	# Preferences, as that build's Settings window wrote them (non-default values so a load that ignores them shows).
	var store := ClientPrefsStore.new(true, "", out)
	store.set_pref(0, "accessibility.text_size", 1.25)
	store.set_pref(0, "accessibility.colour_blind_cues", "deuteranopia")
	store.set_pref(0, "accessibility.motion_reduction", true)
	store.set_pref(0, "accessibility.caption_speaker_names", false)
	store.set_pref(0, "display.ui_scale", 1.5)
	store.set_pref(0, "input.toggle_sprint", true)
	store.set_pref(0, "camera.perspective", "third_person")
	store.set_pref(0, "audio.music_volume", 0.4)
	var ps := store.save_slot(0)
	store.set_host_pref("save.autosave_slots", 5)
	var ph := store.save_host()
	expect["prefs_slot0"] = store.get_slot_prefs(0)
	expect["prefs_host"] = store.get_host_prefs()
	expect["prefs_paths"] = [String(ps.get("path", "")).get_file(), String(ph.get("path", "")).get_file()]
	var f := FileAccess.open(out.path_join("playtest-2026-12-18_expect.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(expect, "\t", true))
	f.close()
	print("GEN ok=%s env_ok=%s chunks=%s" % [str(sv.get("ok", false)), str(env.get("ok", false)), str(sv.get("chunks", []))])
	quit(0)
