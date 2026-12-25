"""Turn a resolver report into text a pack author can read, and into JSON for tools."""
from __future__ import annotations

VERB = {"add": "add", "override": "override", "remove": "remove", "set": "set", "replace_list": "replace list",
        "add_file": "add file", "replace_file": "replace file", "remove_file": "remove file"}


# An add / add_file whose previous is another pack puts back what that pack removed.
CONFLICT_ACTIONS = ("add", "add_file", "override", "remove", "set", "replace_list", "replace_file", "remove_file")


def conflicts(events) -> list:
    """The events where one pack changed what another pack had written (not core, not the theme)."""
    return [e for e in events if e["action"] in CONFLICT_ACTIONS and e["previous"].startswith("pack:")
            and e["previous"] != e["layer"]]


def _subject(e) -> str:
    bits = [b for b in (e["where"], e["id"]) if b]
    return "  ".join(bits)


def render_text(layers, report, lint_new=None, title="mod_lint") -> str:
    lines = [title, "", "Layers (applied top to bottom; a later layer wins):"]
    for layer in layers:
        extra = ""
        if layer["kind"] == "pack":
            extra = "  priority %d  version %s  (%d files)" % (layer["priority"], layer["version"], layer["files"])
        elif layer["kind"] == "theme":
            extra = "  (%d override files)" % layer["files"]
        lines.append("  %d  %s%s" % (layer["order"], layer["id"], extra))

    changes = [e for e in report.events if e["action"] in VERB]
    lines += ["", "Changes (%d):" % len(changes)]
    last = None
    for e in changes:
        if e["file"] != last:
            last = e["file"]
            lines.append("  " + last)
        won = e["layer"]
        if e["previous"] == e["layer"]:
            won += " (after its own remove)"
        elif e["previous"]:
            won += " over " + e["previous"]
        lines.append("    %-12s %-44s %s" % (VERB[e["action"]], _subject(e) or "(whole file)", won))
    if not changes:
        lines.append("  none")

    clashes = conflicts(report.events)
    lines += ["", "Conflicts between packs (%d):" % len(clashes)]
    for e in clashes:
        lines.append("  %s  %s: %s wins over %s (%s)" % (e["file"], _subject(e) or "(whole file)", e["layer"],
                                                        e["previous"], VERB[e["action"]]))
    if not clashes:
        lines.append("  none")

    for sev, head in (("error", "Rejected"), ("warn", "Warnings")):
        group = [e for e in report.events if e["severity"] == sev]
        lines += ["", "%s (%d):" % (head, len(group))]
        for e in group:
            where = " ".join(b for b in (e["file"], _subject(e)) if b)
            lines.append("  %s%s: %s" % (e["layer"], "  " + where if where else "", e["reason"]))
        if not group:
            lines.append("  none")

    notes = [e for e in report.events if e["action"] == "note"]
    if notes:
        lines += ["", "Good to know (%d):" % len(notes)]
        for e in notes:
            lines.append("  %s: %s" % (e["layer"], e["reason"]))

    ignored = [e for e in report.events if e["action"] == "ignore"]
    if ignored:
        lines += ["", "Not data, never read (%d):" % len(ignored)]
        for e in ignored:
            lines.append("  %s  %s: %s" % (e["layer"], e["file"], e["reason"]))
    if lint_new is not None:
        lines += ["", "Lint of the merged data (datalint, findings the packs introduce: %d):" % len(lint_new)]
        for f in lint_new:
            lines.append("  %s %s %s: %s" % (f["severity"].upper(), f["rule"], f["file"], f["message"]))
        if not lint_new:
            lines.append("  none")
    if report.dropped:
        lines += ["", "(%d more events not shown: the report is capped at %d)" % (report.dropped, report.limit)]
    return "\n".join(lines)


def to_json(layers, report, lint_new=None, fingerprint="") -> dict:
    return {"schema": "realm-pack-report/1", "layers": layers, "fingerprint": fingerprint,
            "events": report.events, "dropped": report.dropped,
            "errors": report.count("error"), "warnings": report.count("warn"),
            "conflicts": len(conflicts(report.events)),
            "lint_new": lint_new if lint_new is not None else []}
