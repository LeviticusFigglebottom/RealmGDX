"""Planted faults for tools/public_lint/public_lint.py."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), os.pardir))
import public_lint as L  # noqa: E402

SOME = "jo" + "hanna"


def _scan(tmp_path, name, data):
    p = tmp_path / name
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_bytes(data)
    return L.scan(str(tmp_path), [name])


def test_a_name_in_a_home_folder_is_found_in_every_form(tmp_path):
    for i, s in enumerate(["C:\\Users\\%s\\x", "C:\\\\Users\\\\%s\\\\x", "C:/Users/%s/x", "/mnt/c/Users/%s/x", "/home/%s/x"]):
        bad, _ = _scan(tmp_path, "f%d.txt" % i, ("one\n" + s % SOME).encode())
        assert len(bad) == 1 and ":2:" in bad[0], s
    assert len(_scan(tmp_path, "w.log", ("C:\\Users\\%s\\x" % SOME).encode("utf-16"))[0]) == 1
    assert len(_scan(tmp_path, "b.bin", b"\0\1C:/Users/" + SOME.encode() + b"/x\0")[0]) == 1


def test_neutral_forms_pass(tmp_path):
    text = "C:/Users/<user>/x ~/x $env:USERPROFILE\\x /c/Users/${USERNAME}/x /home/runner/work C:\\Users\\Public\\x"
    assert _scan(tmp_path, "ok.txt", text.encode()) == ([], 0)


def test_compiled_python_and_held_folders(tmp_path):
    assert len(_scan(tmp_path, "a/b.pyc", b"x")[0]) == 1
    assert _scan(tmp_path, "reference/a.txt", ("C:/Users/%s/x" % SOME).encode()) == ([], 1)
