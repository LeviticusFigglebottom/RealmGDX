extends RefCounted
## The region golden's race classifier (tools/golden.gd item "region").
##
## The reference RegionBuilder._forest() plants ferns from rows running at once on WorkerThreadPool; a
## fern's fronds reach into rows other threads are testing, so the reference forest floor differs run to
## run (docs/M0_PERF.md). There is no single oracle output to be byte-equal to. This classifier makes the
## comparison strict anyway:
##
##  1. Footprint. From the region's own (order-independent) data, every column that *could* hold a fern
##     (mat == forest floor and the fern hash under its threshold, ignoring the racy "is it still empty"
##     test) marks a box x/z +-REACH, y ground+1 .. ground+HIGH. The race can only move voxels in there.
##  2. Oracle spread. N >= 3 oracle runs. Every voxel where any two runs differ is "oracle-variable"; the
##     set of values each run had there is recorded. The oracle's own variation must lie inside the
##     footprint (validates the model) and must exist at all: if every run agrees, the region item FAILS
##     unless the candidate is byte-identical (it never passes silently on agreeing oracles).
##  3. Candidate. Against oracle run 0:
##       a. outside the footprint: byte-exact;
##       b. every differing voxel has a fern or tuft on one side (no other material may move);
##       c. at every oracle-variable voxel it differs on, the candidate holds a value some oracle run
##          produced there (it took a branch the reference itself takes);
##       d. "novel" voxels (candidate differs where no oracle run varied) are no more than a real oracle
##          run shows: leave-one-out, each run k is tested against the variation of the other runs, and
##          the candidate may not exceed the largest such count. N runs never see every branch the race
##          can take, so a genuine run is itself a little novel; this bounds the candidate by that;
##       e. the candidate's distance to the nearest oracle run is <= the largest oracle-vs-oracle distance.
##
## Volume data layout (VoxelVolume.get_data): index = x + nx * (z + nz * y).

const REACH := 6          # flora.fern: fronds reach at most 6 out (length 4..6)
const HIGH := 6           # fronds arc to ground + 1 + 3; mushrooms' _ground_near can stand on a frond: +2 margin
const CHUNK := 1 << 16


## Indices where a and b differ (fast: compares 64 KiB slices natively, loops only inside differing slices).
static func diff_indices(a: PackedByteArray, b: PackedByteArray) -> PackedInt32Array:
	var out := PackedInt32Array()
	if a.size() != b.size():
		return out
	var n := a.size()
	var i := 0
	while i < n:
		var j := mini(i + CHUNK, n)
		if a.slice(i, j) != b.slice(i, j):
			for k in range(i, j):
				if a[k] != b[k]:
					out.append(k)
		i = j
	return out


## Per-column race footprint from a built RegionBuilder: {lo: PackedInt32Array, hi: PackedInt32Array}
## (y range per (x, z) column, lo > hi = not in the footprint), plus the candidate count.
static func footprint(r: RegionBuilder) -> Dictionary:
	var nx := r.nx
	var nz := r.nz
	var lo := PackedInt32Array()
	var hi := PackedInt32Array()
	lo.resize(nx * nz)
	hi.resize(nx * nz)
	lo.fill(1 << 30)
	hi.fill(-1)
	var cands := 0
	for z in nz:
		for x in nx:
			var i := z * nx + x
			if r.mat[i] != 5:
				continue
			var rr := r.vhash(x, 51, z)
			var fern := rr < 0.022 * (0.4 + r.vnoise(x / 20.0, z / 20.0, 52))
			var tuft := rr > 0.985
			if not (fern or tuft):
				continue
			cands += 1
			var h: int = r.ground[i]
			var reach := REACH if fern else 0
			for zz in range(maxi(0, z - reach), mini(nz, z + reach + 1)):
				for xx in range(maxi(0, x - reach), mini(nx, x + reach + 1)):
					var j := zz * nx + xx
					lo[j] = mini(lo[j], h + 1)
					hi[j] = maxi(hi[j], h + 1 + HIGH)
	return {lo = lo, hi = hi, candidates = cands, nx = nx, nz = nz}


static func in_footprint(fp: Dictionary, idx: int) -> bool:
	var nx: int = fp.nx
	var nz: int = fp.nz
	var x := idx % nx
	var rest := idx / nx
	var z := rest % nz
	var y := rest / nz
	var j := z * nx + x
	return y >= (fp.lo as PackedInt32Array)[j] and y <= (fp.hi as PackedInt32Array)[j]


static func race_ids() -> Dictionary:
	var pal := VoxelPalette.new()
	var ids := {}
	for g: StringName in [&"fern", &"tuft"]:
		for id: int in pal.groups[g]:
			ids[id] = true
	return ids


## Classify `cand` against oracle runs `runs` (Array of PackedByteArray, >= 3). Returns
## {ok: bool, reasons: PackedStringArray, notes: PackedStringArray, stats: Dictionary}.
static func classify(cand: PackedByteArray, runs: Array, fp: Dictionary) -> Dictionary:
	var reasons := PackedStringArray()
	var notes := PackedStringArray()
	var base: PackedByteArray = runs[0]
	if runs.size() < 3:
		reasons.append("only %d oracle runs (need >= 3)" % runs.size())
	# Oracle spread: variable voxels and the values each run had there.
	var seen := {}                      # idx -> {value: true}
	var max_pair := 0
	var pair_counts: PackedStringArray = []
	var diffs_vs_base: Array = [PackedInt32Array()]
	for k in range(1, runs.size()):
		var d := diff_indices(base, runs[k])
		diffs_vs_base.append(d)
		for idx in d:
			if not seen.has(idx):
				seen[idx] = {base[idx]: true}
			seen[idx][(runs[k] as PackedByteArray)[idx]] = true
	# Values of every run at every variable voxel (a run equal to base there contributes base's value).
	for idx: int in seen:
		for k in range(1, runs.size()):
			seen[idx][(runs[k] as PackedByteArray)[idx]] = true
	for a in runs.size():
		for b in range(a + 1, runs.size()):
			var n := diff_indices(runs[a], runs[b]).size() if a > 0 else (diffs_vs_base[b] as PackedInt32Array).size()
			max_pair = maxi(max_pair, n)
			pair_counts.append(str(n))
	var outside_oracle := 0
	for idx: int in seen:
		if not in_footprint(fp, idx):
			outside_oracle += 1
	if outside_oracle > 0:
		reasons.append("oracle runs differ at %d voxels OUTSIDE the modelled fern footprint (model wrong)" % outside_oracle)
	# Candidate vs run 0.
	var race := race_ids()
	var dn := diff_indices(base, cand)
	var out_fp := 0
	var non_race := 0
	var not_variable := 0
	var unseen_value := 0
	for idx in dn:
		if not in_footprint(fp, idx):
			out_fp += 1
		if not (race.has(base[idx]) or race.has(cand[idx])):
			non_race += 1
		if not seen.has(idx):
			not_variable += 1
		elif not seen[idx].has(cand[idx]):
			unseen_value += 1
	# Leave-one-out novelty of the real runs: run k's differences from the base that no other run shows.
	var max_novel := 0
	var novel_counts: PackedStringArray = []
	for k in runs.size():
		var others := {}
		for j in range(1, runs.size()):
			if j != k:
				for idx in (diffs_vs_base[j] as PackedInt32Array):
					others[idx] = true
		var novel := 0
		if k == 0:
			# run 0 is novel where every other run agrees with the others but not with it
			for idx: int in seen:
				var all_differ := true
				for j in range(1, runs.size()):
					if (runs[j] as PackedByteArray)[idx] == base[idx]:
						all_differ = false
						break
				if all_differ:
					var vals := {}
					for j in range(1, runs.size()):
						vals[(runs[j] as PackedByteArray)[idx]] = true
					if vals.size() == 1:
						novel += 1
		else:
			for idx in (diffs_vs_base[k] as PackedInt32Array):
				if not others.has(idx):
					novel += 1
		max_novel = maxi(max_novel, novel)
		novel_counts.append(str(novel))
	var nearest := dn.size()
	for k in range(1, runs.size()):
		nearest = mini(nearest, diff_indices(runs[k], cand).size())
	if seen.is_empty():
		if dn.size() > 0:
			reasons.append("all %d oracle runs agree (no race observed this time) and the candidate differs in %d voxels: cannot classify" % [runs.size(), dn.size()])
		else:
			notes.append("all oracle runs agree and the candidate is byte-identical")
	if out_fp > 0:
		reasons.append("%d differing voxels outside the fern footprint" % out_fp)
	if non_race > 0:
		reasons.append("%d differing voxels with no fern/tuft on either side" % non_race)
	if not_variable > max_novel:
		reasons.append("%d novel voxels (differ where no oracle run varied) > a real run's leave-one-out novelty %d" % [not_variable, max_novel])
	if unseen_value > 0:
		reasons.append("%d voxels hold a value no oracle run produced there" % unseen_value)
	if nearest > max_pair:
		reasons.append("distance to the nearest oracle run %d > largest oracle-vs-oracle distance %d" % [nearest, max_pair])
	var stats := {runs = runs.size(), oracle_pairs = ",".join(pair_counts), oracle_variable = seen.size(),
			oracle_novel = ",".join(novel_counts), candidate_vs_run0 = dn.size(), candidate_nearest = nearest,
			candidate_novel = not_variable, footprint_candidates = fp.candidates}
	notes.append("%d oracle runs (pairwise %s; leave-one-out novel %s; %d oracle-variable voxels). Candidate: %d diffs vs run0, %d vs nearest run (<= %d), %d novel (<= %d), %d outside footprint, %d non-fern/tuft, %d unseen values" % [
			runs.size(), stats.oracle_pairs, stats.oracle_novel, seen.size(), dn.size(), nearest, max_pair, not_variable,
			max_novel, out_fp, non_race, unseen_value])
	return {ok = reasons.is_empty(), reasons = reasons, notes = notes, stats = stats}
