"""Tests for tools/fork_drift/fork_drift.py.

Each test builds a small fake repo (game/ + spikes/*/ with project.godot) in tmp_path.
No conftest.py on purpose: other tools' conftest files clash in one pytest run.
"""
import json
import os
import subprocess
import sys

import pytest

TOOL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if TOOL not in sys.path:
    sys.path.insert(0, TOOL)

import fork_drift as fd  # noqa: E402

BASE = (
    "extends Node\n"
    "class_name Thing\n"
    "\n"
    "const COLOR := \"#ff0000\"\n"
    "\n"
    "func run(x: int) -> int:\n"
    "\tvar y := x * 2\n"
    "\treturn y + 1\n"
)


def write(root, rel, text, crlf=False):
    p = root / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    data = text.replace("\n", "\r\n") if crlf else text
    with open(p, "w", encoding="utf-8", newline="") as f:
        f.write(data)
    return p


def make_projects(root, *names):
    for n in names:
        write(root, f"{n}/project.godot", "[application]\n")


def group(rep, name):
    return next(g for g in rep.groups if g.name == name)


GIT = ["git", "-c", "user.name=t", "-c", "user.email=t@example.invalid", "-c", "commit.gpgsign=false",
       "-c", "init.defaultBranch=main"]


def git(root, *args, date=None):
    env = dict(os.environ)
    if date:
        env["GIT_AUTHOR_DATE"] = env["GIT_COMMITTER_DATE"] = date
    subprocess.run([*GIT, "-C", str(root), *args], check=True, capture_output=True, env=env)


# ---------------------------------------------------------------- normalizing
def test_strip_comments_keeps_hashes_inside_strings():
    src = ('var a = "#not a comment" # real comment\n'
           "var b = '#x' ## doc comment\n"
           'var c = "esc \\" # still string" # gone\n'
           'var d = """multi\n# inside triple\n""" # gone\n'
           'var e = &"#name" + ^"path#1"\n')
    out = fd.strip_comments(src)
    assert "real comment" not in out and "doc comment" not in out and "gone" not in out
    assert '"#not a comment"' in out and "'#x'" in out
    assert '"esc \\" # still string"' in out
    assert "# inside triple" in out
    assert '&"#name"' in out and '^"path#1"' in out


def test_normalize_drops_crlf_trailing_ws_blank_lines_and_comments():
    a = fd.normalize(BASE.encode())
    b = fd.normalize(("# header\n\n" + BASE.replace("x * 2", "x * 2   # double") + "\n\n").replace("\n", "\r\n").encode())
    assert a == b
    assert all(ln == ln.rstrip() and ln for ln in a)
    assert "\tvar y := x * 2" in a  # indentation is kept


def test_changed_lines_counts_added_and_removed():
    a = ["a", "b", "c"]
    assert fd.changed_lines(a, a) == 0
    assert fd.changed_lines(a, ["a", "B", "c"]) == 2
    assert fd.changed_lines(a, ["a", "b", "c", "d"]) == 1


# ---------------------------------------------------------------- scanning
def test_identical_copies_and_excluded_paths(tmp_path):
    make_projects(tmp_path, "game", "spikes/one", "spikes/two")
    write(tmp_path, "game/core/thing.gd", BASE)
    write(tmp_path, "spikes/one/core/thing.gd", BASE)
    write(tmp_path, "spikes/two/lib/thing.gd", BASE)
    write(tmp_path, "game/only_here.gd", "extends Node\n")
    # excluded or not part of a project
    for rel in ("spikes/one/tests/helper.gd", "spikes/two/tests/helper.gd",
                "spikes/one/.godot/cache.gd", "spikes/two/.godot/cache.gd",
                "spikes/one/bin/b.gd", "spikes/two/bin/b.gd",
                "spikes/one/results/r.gd", "spikes/two/results/r.gd",
                "spikes/one/reference/x.gd", "spikes/two/reference/x.gd",
                "spikes/one/analysis/y.gd", "spikes/two/analysis/y.gd",
                "spikes/noproject/thing.gd", "spikes/one/notes.txt"):
        write(tmp_path, rel, "extends Node\n# " + rel + "\n")
    rep = fd.analyse(str(tmp_path), use_git=False)
    assert rep.projects == ["game", "spikes/one", "spikes/two"]
    assert [g.name for g in rep.groups] == ["thing.gd"]
    g = group(rep, "thing.gd")
    assert (g.status, g.exact_versions, g.norm_versions, g.max_diff) == ("identical", 1, 1, 0)
    assert [c.path for c in g.copies] == ["game/core/thing.gd", "spikes/one/core/thing.gd", "spikes/two/lib/thing.gd"]
    assert g.canonical == "game/core/thing.gd" and g.rule == "game-nodates"
    s = fd.summary_counts(rep)
    assert s["scripts"] == 4 and s["shared_names"] == 1 and s["identical"] == 1


def test_whitespace_and_comment_only_drift(tmp_path):
    make_projects(tmp_path, "game", "spikes/a", "spikes/b")
    write(tmp_path, "game/thing.gd", BASE)
    write(tmp_path, "spikes/a/thing.gd", BASE)
    write(tmp_path, "spikes/b/thing.gd", "## Doc line\n" + BASE.replace("return y + 1", "return y + 1  # plus one") + "\n\n",
          crlf=True)
    rep = fd.analyse(str(tmp_path), use_git=False)
    g = group(rep, "thing.gd")
    assert g.status == "whitespace/comments only"
    assert (g.exact_versions, g.norm_versions, g.max_diff) == (2, 1, 0)
    assert g.ws_only_paths == ["spikes/b/thing.gd"]
    by = {c.path: c for c in g.copies}
    assert by["game/thing.gd"].exact_version == "N1a" and by["spikes/b/thing.gd"].exact_version == "N1b"
    assert by["spikes/b/thing.gd"].vs_canonical == "whitespace/comments only"
    s = fd.summary_counts(rep)
    assert (s["diverged_bytes"], s["whitespace_comment_only"], s["diverged_normalized"]) == (1, 1, 0)


def test_real_drift_counts_lines_against_most_common(tmp_path):
    make_projects(tmp_path, "game", "spikes/a", "spikes/b", "spikes/c")
    write(tmp_path, "game/thing.gd", BASE)
    write(tmp_path, "spikes/a/thing.gd", BASE)
    write(tmp_path, "spikes/b/thing.gd", BASE.replace("x * 2", "x * 3"))
    write(tmp_path, "spikes/c/thing.gd", BASE.replace('"#ff0000"', '"#00ff00"') + "\nfunc extra():\n\tpass\n")
    rep = fd.analyse(str(tmp_path), use_git=False)
    g = group(rep, "thing.gd")
    assert g.status == "diverged"
    assert (g.exact_versions, g.norm_versions) == (3, 3)
    by = {c.path: c for c in g.copies}
    assert by["game/thing.gd"].norm_version == "N1" == by["spikes/a/thing.gd"].norm_version
    assert by["spikes/b/thing.gd"].diff_vs_mode == 2
    assert by["spikes/c/thing.gd"].diff_vs_mode == 4  # 1 changed constant (2) + 2 added lines
    assert g.max_diff == 4 and g.total_diff == 6
    assert g.mode_version == "N1"
    assert fd.summary_counts(rep)["diverged_normalized"] == 1
    assert "`thing.gd`" in fd.top_block(rep)


def test_class_name_collision_with_different_file_names(tmp_path):
    make_projects(tmp_path, "game", "spikes/a")
    write(tmp_path, "game/rig/rig_arena.gd", "extends Node3D\nclass_name RigArena\n")
    write(tmp_path, "spikes/a/scenes/arena.gd", "@tool\nextends Node3D\nclass_name RigArena\n")
    # same file name + same class_name in two projects is a copy, not a collision
    write(tmp_path, "game/thing.gd", BASE)
    write(tmp_path, "spikes/a/thing.gd", BASE)
    # a class_name inside a comment or a string does not count
    write(tmp_path, "spikes/a/other.gd", '# class_name Thing\nvar s = "class_name Thing"\n')
    rep = fd.analyse(str(tmp_path), use_git=False)
    assert [c["class_name"] for c in rep.collisions] == ["RigArena"]
    col = rep.collisions[0]
    assert col["file_names"] == ["arena.gd", "rig_arena.gd"]
    assert col["same_project"] == []
    assert fd.summary_counts(rep)["class_name_collisions"] == 1
    assert "RigArena" in fd.to_markdown(rep)


def test_class_name_collision_inside_one_project_is_marked(tmp_path):
    make_projects(tmp_path, "game", "spikes/a")
    write(tmp_path, "game/a.gd", "class_name Dup extends Node\n")
    write(tmp_path, "game/b.gd", "class_name Dup\n")
    rep = fd.analyse(str(tmp_path), use_git=False)
    assert rep.collisions[0]["same_project"] == ["game"]


# ---------------------------------------------------------------- git dates and canonical rule
def test_no_git_is_graceful(tmp_path, monkeypatch):
    make_projects(tmp_path, "spikes/a", "spikes/b")
    write(tmp_path, "spikes/a/thing.gd", BASE)
    write(tmp_path, "spikes/b/thing.gd", BASE.replace("x * 2", "x * 5"))
    write(tmp_path, "spikes/c/project.godot", "")
    write(tmp_path, "spikes/c/thing.gd", BASE.replace("x * 2", "x * 5"))
    monkeypatch.setenv("PATH", str(tmp_path / "no-bin-here"))  # no git binary at all
    rep = fd.analyse(str(tmp_path))
    assert rep.git_ok is False
    g = group(rep, "thing.gd")
    assert all(c.date == "unknown" for c in g.copies)
    assert g.rule == "common-nodates" and g.canonical == "spikes/b/thing.gd"
    assert g.confidence == "low"
    out = tmp_path / "r.md"
    assert fd.main(["--root", str(tmp_path), "--out", str(out), "--quiet"]) == 0
    assert "unknown" in out.read_text(encoding="utf-8")


def test_not_a_git_repo_and_untracked_files(tmp_path):
    if subprocess.run(["git", "--version"], capture_output=True).returncode != 0:
        pytest.skip("git not installed")
    make_projects(tmp_path, "game", "spikes/a")
    write(tmp_path, "game/thing.gd", BASE)
    rep = fd.analyse(str(tmp_path))
    # tmp dirs are normally outside any repo; if not, dates may be known, which is also fine
    git(tmp_path, "init", "-q")
    git(tmp_path, "add", "game")
    git(tmp_path, "commit", "-q", "-m", "one", date="2026-01-01T00:00:00+00:00")
    write(tmp_path, "spikes/a/thing.gd", BASE + "\nfunc newer():\n\tpass\n")  # untracked: no history
    rep = fd.analyse(str(tmp_path))
    by = {c.path: c for c in group(rep, "thing.gd").copies}
    assert by["game/thing.gd"].date.startswith("2026-01-01")
    assert by["spikes/a/thing.gd"].date == "unknown"
    assert group(rep, "thing.gd").canonical == "game/thing.gd"


@pytest.fixture
def dated_repo(tmp_path):
    if subprocess.run(["git", "--version"], capture_output=True).returncode != 0:
        pytest.skip("git not installed")
    make_projects(tmp_path, "game", "spikes/a", "spikes/b")
    git(tmp_path, "init", "-q")
    return tmp_path


def commit(root, rel, text, date):
    write(root, rel, text)
    git(root, "add", rel)
    git(root, "commit", "-q", "-m", rel, date=date)


def test_game_copy_wins_when_equal_or_newer(dated_repo):
    r = dated_repo
    commit(r, "spikes/a/thing.gd", BASE.replace("x * 2", "x * 7"), "2026-01-01T00:00:00+00:00")
    commit(r, "game/thing.gd", BASE, "2026-01-02T00:00:00+00:00")
    commit(r, "spikes/b/thing.gd", BASE.replace("x * 2", "x * 9"), "2026-01-02T00:00:00+00:00")
    g = group(fd.analyse(str(r)), "thing.gd")
    assert g.canonical == "game/thing.gd" and g.rule == "game"
    assert g.confidence == "normal"


def test_newest_wins_when_game_is_older(dated_repo):
    r = dated_repo
    commit(r, "game/thing.gd", BASE, "2026-01-01T00:00:00+00:00")
    commit(r, "spikes/a/thing.gd", BASE.replace("x * 2", "x * 7"), "2026-02-01T00:00:00+00:00")
    commit(r, "spikes/b/thing.gd", BASE, "2026-01-15T00:00:00+00:00")
    g = group(fd.analyse(str(r)), "thing.gd")
    assert g.canonical == "spikes/a/thing.gd" and g.rule == "newest"
    by = {c.path: c for c in g.copies}
    assert by["game/thing.gd"].vs_canonical == "2 changed lines"
    assert by["spikes/b/thing.gd"].vs_canonical == "2 changed lines"


def test_newest_tie_broken_by_most_common_and_game_twin(dated_repo):
    r = dated_repo
    write(r, "spikes/c/project.godot", "")
    write(r, "game/thing.gd", BASE)
    git(r, "add", ".")
    git(r, "commit", "-q", "-m", "old", date="2026-01-01T00:00:00+00:00")
    write(r, "spikes/a/thing.gd", BASE.replace("x * 2", "x * 7"))
    write(r, "spikes/b/thing.gd", BASE)
    write(r, "spikes/c/thing.gd", BASE)
    git(r, "add", ".")
    git(r, "commit", "-q", "-m", "same day", date="2026-03-01T00:00:00+00:00")
    g = group(fd.analyse(str(r)), "thing.gd")
    # b and c tie on date with a; their content is more common; game/ holds the same bytes
    assert g.rule == "newest-common+game-twin"
    assert g.canonical == "game/thing.gd"


def test_newest_tie_broken_by_most_common_without_game(dated_repo):
    r = dated_repo
    write(r, "spikes/c/project.godot", "")
    write(r, "spikes/a/thing.gd", BASE.replace("x * 2", "x * 7"))
    write(r, "spikes/b/thing.gd", BASE)
    write(r, "spikes/c/thing.gd", BASE)
    git(r, "add", ".")
    git(r, "commit", "-q", "-m", "same day", date="2026-03-01T00:00:00+00:00")
    g = group(fd.analyse(str(r)), "thing.gd")
    assert g.rule == "newest-common" and g.canonical == "spikes/b/thing.gd"


# ---------------------------------------------------------------- doc check / write
DOC = ("# Fork drift\n\nIntro.\n\n" + fd.SUMMARY_START + "\nold\n" + fd.SUMMARY_END + "\n\n"
       + fd.TOP_START + "\nold table\n" + fd.TOP_END + "\n\nOutro.\n")


def small_tree(root):
    make_projects(root, "game", "spikes/a")
    write(root, "game/thing.gd", BASE)
    write(root, "spikes/a/thing.gd", BASE.replace("x * 2", "x * 3"))


def test_check_stale_then_write_then_fresh(tmp_path):
    small_tree(tmp_path)
    doc = write(tmp_path, "FORK_DRIFT.md", DOC)
    args = ["--root", str(tmp_path), "--no-git", "--quiet"]
    assert fd.main(args + ["--check", str(doc)]) == 1
    assert fd.main(args + ["--write-doc", str(doc)]) == 0
    text = doc.read_text(encoding="utf-8")
    assert text.startswith("# Fork drift\n\nIntro.") and text.endswith("Outro.\n")
    assert "old" not in text.replace("older", "")
    assert "`thing.gd`" in text
    assert fd.main(args + ["--check", str(doc)]) == 0
    # a script that exists in one project only moves the file total, which --check leaves out
    write(tmp_path, "game/solo.gd", "extends Node\n")
    assert fd.main(args + ["--check", str(doc)]) == 0
    # the tree changes: a new shared name makes the counts stale again
    write(tmp_path, "game/more.gd", "extends Node\n")
    write(tmp_path, "spikes/a/more.gd", "extends Node\n")
    assert fd.main(args + ["--check", str(doc)]) == 1


def test_check_ignores_top_table_and_missing_markers(tmp_path):
    small_tree(tmp_path)
    doc = write(tmp_path, "FORK_DRIFT.md", DOC)
    args = ["--root", str(tmp_path), "--no-git", "--quiet"]
    assert fd.main(args + ["--write-doc", str(doc)]) == 0
    # editing a copy changes the top table's line count but not the summary counts
    write(tmp_path, "spikes/a/thing.gd", BASE.replace("x * 2", "x * 3") + "\nfunc more():\n\tpass\n")
    assert fd.main(args + ["--check", str(doc)]) == 0
    bare = write(tmp_path, "BARE.md", "# no markers\n")
    assert fd.main(args + ["--check", str(bare)]) == 1
    assert fd.main(args + ["--write-doc", str(bare)]) == 2
    assert fd.main(args + ["--check", str(tmp_path / "missing.md")]) == 2


def test_write_doc_keeps_crlf(tmp_path):
    small_tree(tmp_path)
    doc = write(tmp_path, "FORK_DRIFT.md", DOC, crlf=True)
    assert fd.main(["--root", str(tmp_path), "--no-git", "--quiet", "--write-doc", str(doc)]) == 0
    raw = doc.read_bytes()
    assert b"\r\n" in raw and raw.count(b"\n") == raw.count(b"\r\n")
    assert fd.main(["--root", str(tmp_path), "--no-git", "--quiet", "--check", str(doc)]) == 0


# ---------------------------------------------------------------- CLI outputs
def test_cli_writes_markdown_and_json(tmp_path):
    small_tree(tmp_path)
    md, js = tmp_path / "out" / "r.md", tmp_path / "out" / "r.json"
    md.parent.mkdir()
    assert fd.main(["--root", str(tmp_path), "--no-git", "--quiet", "--out", str(md), "--json", str(js)]) == 0
    doc = json.loads(js.read_text(encoding="utf-8"))
    assert doc["summary"]["shared_names"] == 1 and doc["summary"]["diverged_normalized"] == 1
    name = doc["names"][0]
    assert name["name"] == "thing.gd" and name["normalized_versions"] == 2
    assert {c["path"] for c in name["copy_list"]} == {"game/thing.gd", "spikes/a/thing.gd"}
    assert doc["canonical_map"] == {"thing.gd": name["canonical"]["path"]}
    text = md.read_text(encoding="utf-8")
    for heading in ("## Summary", "## Most drifted names", "## class_name collisions",
                    "## Canonical-owner map (proposal)", "## Per-name detail"):
        assert heading in text
    # deterministic output
    md2 = tmp_path / "out" / "r2.md"
    fd.main(["--root", str(tmp_path), "--no-git", "--quiet", "--out", str(md2)])
    assert md2.read_bytes() == md.read_bytes()


def test_no_projects_exits_2(tmp_path):
    assert fd.main(["--root", str(tmp_path), "--no-git", "--quiet"]) == 2
