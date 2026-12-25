class_name LiveCadence
extends RefCounted
## Live politics cadence (SIM_CONTRACT §20.9; lane M, claude/cloud-m-cadence). At the live time scale a realm decides
## once a game month (~15 real hours), so a play session never sees a new war. Chronicle has five staged world knobs
## that act only while a player slot is joined (history and worlds without a player are unchanged at any value):
## the faction/injector decisions every `time.live_politics_days` days (chances scaled so the monthly rate is kept),
## then war/peace boosts, army speed and siege rate. This class is the one switch that sets them for live journeys.
##
## **The switch for the PC lead: `ENABLED_BY_DEFAULT`.** false = no knob is added and every hash is as before.
## true = every live journey (ValleySession.boot, the New Journey wizard's watch-mode world) gets `LIVE_KNOBS`. The
## knobs are world scope, so they enter the KNOB line and the state hash of those worlds (the six Chronicle goldens
## have no player and do not move); a test that pins a live session's state hash after the join would re-bless.
## A session may still choose per run: session config / boot opts `live_cadence` (bool) beats the default, and the
## environment variable REALM_LIVE_CADENCE=1/0 (test runs) beats both. A user override of any of these keys wins.

const ENABLED_BY_DEFAULT := false
const OPT_KEY := "live_cadence"
const ENV_KEY := "REALM_LIVE_CADENCE"

## Measured on old_empire, seeds 1-16, join at year 2 (chronicle/tests/cadence.sh): with these values a war or a
## peace near the player's realm in 6/16 worlds within 3 game days (3 real sessions of 30 min) and 8/16 within 10
## days (11 wars, 5 peaces); with the defaults 0/16 in both windows. politics.army_speed stays 1 (left out): hosts
## already march 600 m per game hour (160 voxels a tick), and a faster host can step past the 1 km meeting radius;
## sieges (at least 10 game days = 5 real hours at 1) are the slow part, hence siege_rate 8 (~30 game hours).
const LIVE_KNOBS := {
	"time.live_politics_days": 1,
	"politics.live_war_boost": 300.0,
	"politics.live_peace_boost": 60.0,
	"politics.siege_rate": 8.0,
}


## Is the live cadence on for this session? opts[`live_cadence`] if given, else the env, else the default.
static func enabled(opts: Dictionary = {}) -> bool:
	var zzt := Time.get_ticks_usec()
	var env := OS.get_environment(ENV_KEY).strip_edges()
	zzt = LoadTrace.zz(zzt, "live_cadence.gd enabled:36")
	if env == "1" or env == "true":
		return true
	zzt = LoadTrace.zz(zzt, "live_cadence.gd enabled:38")
	if env == "0" or env == "false":
		return false
	zzt = LoadTrace.zz(zzt, "live_cadence.gd enabled:40")
	if opts.has(OPT_KEY):
		return bool(opts[OPT_KEY])
	zzt = LoadTrace.zz(zzt, "live_cadence.gd enabled:42")
	return ENABLED_BY_DEFAULT


## The world overrides with the live set merged under them (a key the user set keeps the user's value).
static func with_live_knobs(overrides: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not enabled(opts):
		return overrides
	zzt = LoadTrace.zz(zzt, "live_cadence.gd with_live_knobs:49")
	var out := overrides.duplicate(true)
	zzt = LoadTrace.zz(zzt, "live_cadence.gd with_live_knobs:50")
	for k: String in LIVE_KNOBS.keys():
		if not out.has(k):
			out[k] = LIVE_KNOBS[k]
	zzt = LoadTrace.zz(zzt, "live_cadence.gd with_live_knobs:53")
	return out


## The same for a Chronicle.create_with `sets` Dictionary (knob key -> canonical text), as watch mode builds it.
static func with_live_sets(sets: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not enabled(opts):
		return sets
	zzt = LoadTrace.zz(zzt, "live_cadence.gd with_live_sets:60")
	var out := sets.duplicate(true)
	zzt = LoadTrace.zz(zzt, "live_cadence.gd with_live_sets:61")
	for k: String in LIVE_KNOBS.keys():
		if not out.has(k):
			var v: Variant = LIVE_KNOBS[k]
			out[k] = str(v) if v is int else String.num(float(v), 3)
	zzt = LoadTrace.zz(zzt, "live_cadence.gd with_live_sets:65")
	return out
