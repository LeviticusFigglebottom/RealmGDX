"""tools/ci/sanitizer_reports.py: ours counts, the engine's own is only said, and who made a thread is no fault."""
import importlib.util
import pathlib

SRC = pathlib.Path(__file__).resolve().parents[1] / "sanitizer_reports.py"
spec = importlib.util.spec_from_file_location("sanitizer_reports", SRC)
sr = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sr)

ENGINE = "    #0 <null> <null> (Godot_v4.8-beta5_linux.x86_64+0x15) (BuildId: aa)\n"
VOXEL = "    #0 VoxelVolume::mark_cover(bool) <null> (realm_voxel.linux.template_debug.x86_64.so+0x28) (BuildId: bb)\n"


def report(first, second, tail=""):
    return ("==================\nWARNING: ThreadSanitizer: data race (pid=1)\n  Write of size 4 at 0x1 by thread T2:\n" + first + ENGINE
            + "\n  Previous read of size 4 at 0x1 by thread T3:\n" + second + "\n" + tail + "SUMMARY: ThreadSanitizer: data race\n==================\n")


def run(tmp_path, capsys, text):
    f = tmp_path / "x_threads.1"
    f.write_text(text)
    rc = sr.main([str(f)])
    return rc, capsys.readouterr().out.strip().splitlines()[-1]


def test_planted_ours_is_red(tmp_path, capsys):
    assert run(tmp_path, capsys, report(VOXEL, VOXEL)) == (1, "OURS 1 ENGINE 0")


def test_ours_in_the_second_stack_only_is_red(tmp_path, capsys):
    assert run(tmp_path, capsys, report(ENGINE, VOXEL)) == (1, "OURS 1 ENGINE 0")


def test_the_engines_own_is_said_and_not_judged(tmp_path, capsys):
    assert run(tmp_path, capsys, report(ENGINE, ENGINE) * 3) == (0, "OURS 0 ENGINE 3")


def test_a_thread_made_by_ours_is_no_fault_of_ours(tmp_path, capsys):
    tail = "  Thread T2 (tid=5, running) created by main thread at:\n" + VOXEL + "\n"
    assert run(tmp_path, capsys, report(ENGINE, ENGINE, tail)) == (0, "OURS 0 ENGINE 1")


def test_one_of_ours_among_many_is_found(tmp_path, capsys):
    assert run(tmp_path, capsys, report(ENGINE, ENGINE) * 40 + report(VOXEL, ENGINE)) == (1, "OURS 1 ENGINE 40")
