# Usage, from a worktree's root (combat-anim's script, shared with the weapons lane):
#   GATES="fit13 grip arm ribbon cover rig" bash ../tools/gdrun.sh -t 900 -- bash tools/gate_batch.sh
#   GATES=probe PROBES="arming_sword:right:1 rondel_dagger:right:1" bash ../tools/gdrun.sh -- bash tools/gate_batch.sh
#   GATES="combat/tests/test_combat_rules.gd tests/l10n/test_l10n_string_table.gd" ... runs any test by its path under game/.
# The styles are rebuilt first, so the gates read what the code makes now.
# One Godot queue slot, several gates. Every gate prints its count line; failure lists are never cut.
G() { "$GODOT" --headless --fixed-fps 60 --path game --script "$@" 2>&1 | grep -a "passed=\|FAILED\|FAIL\]\|FAIL \|PASS\|SUMMARY\|checks,\|SCRIPT ERROR\|Parse Error\|cost" | grep -v "^  ok"; }
"$GODOT" --headless --path game --script res://rig/tools/make_styles.gd 2>&1 | grep -a "STYLE\|ERROR"
for t in $GATES; do
  case $t in
    face) echo "== face"; G res://rig/tests/test_windup_pose_face.gd ;;
    arm) echo "== arm_clear"; G res://rig/tests/test_arm_clear.gd ;;
    fit) echo "== fit"; G res://rig/tests/test_weapon_fit.gd -- view=3p ;;
    fit13) echo "== fit"; G res://rig/tests/test_weapon_fit.gd ;;
    shoulder) echo "== shoulder"; G res://rig/tests/test_shoulder_attach.gd ;;
    closed) echo "== shoulder_closed"; G res://rig/tests/test_shoulder_closed.gd ;;
    swing) echo "== swing"; G res://rig/tests/test_swing_contact.gd ;;
    rig) echo "== rig"; G res://actors/player/tests/test_rig.gd ;;
    relaxed) echo "== relaxed"; G res://rig/tests/test_relaxed_no_cost.gd ;;
    ride) echo "== ride"; G res://mounts/tests/test_ride_pose.gd ;;
    soles) echo "== soles"; G res://rig/tests/test_soles.gd ;;
    step) echo "== step"; G res://rig/tests/test_step_room.gd ;;
    npc) echo "== npc"; G res://rig/tests/test_npc_kits.gd ;;
    tele) echo "== tele"; G res://rig/tests/test_enemy_telegraph.gd ;;
    events) echo "== events"; G res://rig/tests/test_anim_events.gd ;;
    bow) echo "== bow"; G res://rig/tests/test_bow_draw_pose.gd ;;
    probe) for pr in $PROBES; do IFS=: read k d h <<< "$pr"; echo "== probe $k $d heavy=$h"; "$GODOT" --headless --fixed-fps 60 --path game --script res://rig/tests/tools/probe_edge.gd -- kit=$k dir=$d heavy=$h 2>&1 | grep -a "ACTIVE\|ATTACK\|ERROR"; done ;;
    grip) echo "== hand_grip"; G res://rig/tests/test_hand_grip.gd ;;
    ribbon) echo "== fp_ribbon"; G res://rig/tests/test_fp_ribbon.gd ;;
    cover) echo "== viewmodel_coverage"; G res://rig/tests/test_viewmodel_coverage.gd ;;
    figures) echo "== figures"; G res://rig/tests/test_figures.gd ;;
    *.gd) echo "== $t"; "$GODOT" --headless --fixed-fps 60 --path game --script res://$t > /dev/null 2>&1; echo "   exit $?" ;;   # any other test, by its path under game/
  esac
done
