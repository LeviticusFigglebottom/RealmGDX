class_name DelveBotBands
extends RefCounted
## The pass/fail bands of the proof bots' CI mode (data/dungeons/db/bots.json `bands`, docs/cloud/db/BOTS.md). Pure:
## it reads result rows (DelveBot.run) and says which band each breaks. Every band has a planted fault in
## game/world/dungeons/db/tests/test_db_bots.gd (a row made to break it, which check must refuse).
##   B1 steady_clears_tier1             a steady bot clears every tier-1 sample (none unwinnable for most players)
##   B2 expert_deaths_per_run_max       an expert dies at most this often in one run
##   B3 expert_deaths_total_max         ... and at most this often over the whole sample
##   B4 untold_deaths_max               deaths by a blow with no tell on screen (unfair)
##   B5 dead_end_rooms_max              no sample has a dead end of more empty rooms than this (dull)
##   B6 empty_rooms_in_a_row_max        no bot walks through more empty rooms one after another (dull)
##   B7 steady_revisit_ratio_max        a steady bot's rooms entered again over rooms seen (dull: going round; runs with
##                                      no fall and no going back up, whose walk back to the place is no fault of it)
##   B8 stuck_max                       runs that ended with nothing left to do and the place not cleared
##   B9 steady_minutes_over_band_max    a steady clear takes at most this times the size band's longest minutes
## `bands.known`: faults already found and handed to their owner ({band, kind, size?, owner, why}); a row breaking
## that band for that kind is listed under `known`, not failed (only per-row bands: B1, B2, B5, B6, B7, B9).

const ALL := ["B1", "B2", "B3", "B4", "B5", "B6", "B7", "B8", "B9"]


## {ok, fails: [{band, site_id, what}], counts: {band: number of rows breaking it}}.
static func check(results: Array, bands: Dictionary) -> Dictionary:
	var fails: Array = []
	var exp_deaths := 0
	var untold := 0
	var stuck := 0
	for r: Dictionary in results:
		var sid := String(r.get("site_id", "?"))
		var sk := String(r.get("skill", ""))
		if bool(bands.get("steady_clears_tier1", true)) and sk == "steady" and int(r.get("tier", 0)) == 1 and not bool(r.get("cleared", false)):
			fails.append(_f("B1", sid, "steady did not clear a tier-1 sample (%s)" % String(r.get("ended", ""))))
		if sk == "expert":
			exp_deaths += int(r.get("deaths", 0))
			if int(r.get("deaths", 0)) > int(bands.get("expert_deaths_per_run_max", 1)):
				fails.append(_f("B2", sid, "expert died %d times" % int(r.get("deaths", 0))))
		untold += int(r.get("untold_deaths", 0))
		if int(r.get("longest_dead_end", 0)) > int(bands.get("dead_end_rooms_max", 3)):
			fails.append(_f("B5", sid, "a dead end of %d empty rooms" % int(r.get("longest_dead_end", 0))))
		if int(r.get("empty_in_a_row", 0)) > int(bands.get("empty_rooms_in_a_row_max", 4)):
			fails.append(_f("B6", sid, "%d empty rooms in a row" % int(r.get("empty_in_a_row", 0))))
		if sk == "steady" and int(r.get("deaths", 0)) + int(r.get("retreats", 0)) == 0 and float(r.get("revisits", 0)) / maxf(float(r.get("rooms_seen", 0)), 1.0) > float(bands.get("steady_revisit_ratio_max", 2.5)):
			fails.append(_f("B7", sid, "steady entered rooms again %d times for %d seen" % [int(r.get("revisits", 0)), int(r.get("rooms_seen", 0))]))
		if String(r.get("ended", "")) == "stuck":
			stuck += 1
		var mb: Array = r.get("minutes_band", [])
		if sk == "steady" and bool(r.get("cleared", false)) and mb.size() == 2 and float(r.get("minutes", 0.0)) > float(mb[1]) * float(bands.get("steady_minutes_over_band_max", 2.5)):
			fails.append(_f("B9", sid, "steady took %.1f min, the band says at most %s" % [float(r.get("minutes", 0.0)), str(mb[1])]))
	if exp_deaths > int(bands.get("expert_deaths_total_max", 2)):
		fails.append(_f("B3", "*", "experts died %d times over the sample" % exp_deaths))
	if untold > int(bands.get("untold_deaths_max", 0)):
		fails.append(_f("B4", "*", "%d deaths by a blow with no tell" % untold))
	if stuck > int(bands.get("stuck_max", 0)):
		fails.append(_f("B8", "*", "%d runs stuck (nothing to do, not cleared)" % stuck))
	# a fault already found and given to its owner (bands.known: band, kind, size?, owner, why) is reported, not failed;
	# it hides that band for that kind (and size) only
	var kind_of := {}
	for r: Dictionary in results:
		kind_of[String(r.get("site_id", "?"))] = [String(r.get("kind", "")), String(r.get("size", ""))]
	var known_rows: Array = bands.get("known", [])
	var kept: Array = []
	var known: Array = []
	for f: Dictionary in fails:
		var ks: Array = kind_of.get(String(f.site_id), ["", ""])
		var hit := false
		for k: Dictionary in known_rows:
			if String(k.get("band", "")) == String(f.band) and String(k.get("kind", "")) == String(ks[0]) \
					and (String(k.get("size", "")) == "" or String(k.get("size", "")) == String(ks[1])):
				hit = true
		if hit:
			known.append(f)
		else:
			kept.append(f)
	var counts := {}
	for f: Dictionary in kept:
		counts[String(f.band)] = int(counts.get(String(f.band), 0)) + 1
	return {ok = kept.is_empty(), fails = kept, counts = counts, known = known}


static func _f(band: String, sid: String, what: String) -> Dictionary:
	return {band = band, site_id = sid, what = what}
