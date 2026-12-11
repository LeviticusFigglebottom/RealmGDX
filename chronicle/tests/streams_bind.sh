#!/bin/bash
# §13.3 stream-scale bindings that no Chronicle system draws yet (so no hash can see them): read the resolved
# scale with `chronicle_cli --stream-scale <id>` (16.16; 65536 = 1.0). S11 step 0 bound MON_Migrate (0x0903)
# to monsters.migration_rate (the §13.3 row note) instead of monsters.raid_rate (verifier 2026-12-11 finding 6).
cd "$(dirname "$0")/.."
CLI=${CLI:-./build/linux/chronicle_cli}; P=../data/config/presets/old_empire.json
rc=0
scale() { $CLI --preset $P --seed 1 --quiet --no-rules --stream-scale "$1" "${@:2}" 2>/dev/null | grep -oE 'chance_scale [0-9-]+' | cut -d' ' -f2; }
chk() {   # <label> <stream> <expected chance scale> [--set ...]
  got=$(scale "$2" "${@:4}")
  if [ "$got" = "$3" ]; then echo "  $1: $got OK"; else echo "  $1: got '$got', want $3 FAILED"; rc=1; fi
}
chk "MON_Migrate, defaults"                      0x0903 65536
chk "MON_Migrate, monsters.migration_rate=2.0"   0x0903 131072 --set monsters.migration_rate=2.0
chk "MON_Migrate, monsters.raid_rate=2.0"        0x0903 65536  --set monsters.raid_rate=2.0
chk "MON_Raid,    monsters.raid_rate=2.0"        0x0902 131072 --set monsters.raid_rate=2.0
chk "MON_Raid,    monsters.migration_rate=2.0"   0x0902 65536  --set monsters.migration_rate=2.0
[ $rc = 0 ] && echo "STREAM BINDINGS: PASS" || echo "STREAM BINDINGS: FAILURES"
exit $rc
