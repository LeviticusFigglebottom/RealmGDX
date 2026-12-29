# The last build's countries (86ae59887), as sums

What `game/world/region/tools/country_sums.gd` prints on 86ae59887 for seeds 1 and 6, numbers 0, 1, 2 (20,397 lines beginning with SUM, sorted; laid twice for s1 r0, the same both times).
To compare a branch B with it, for each seed and number:

    REALM_REGION=1 godot --headless --path game --script res://world/region/tools/country_sums.gd -- seeds=1 revs=0 | grep '^SUM' | sort > b.txt
    diff s1_r0.txt b.txt | grep '^[<>]' | grep -vE '\.(shape|own_houses) '

No line left: the same, bit for bit. On B alone every place's `shape` and `own_houses` are expected.
